import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint, kReleaseMode;
import 'package:google_sign_in/google_sign_in.dart';

import 'package:clippo/core/data/user_profile.dart';
import 'package:clippo/core/firebase/firebase_setup.dart';
import 'package:clippo/core/validation/input_validation.dart';

/// Erro com uma mensagem pronta para mostrar na tela.
/// [field] diz qual campo do formulário marcar, quando houver
/// ([credentialsField] quando o erro vale para e-mail e senha juntos).
class AuthFailure implements Exception {
  static const String credentialsField = 'credentials';

  const AuthFailure(this.message, {this.field});

  final String message;
  final String? field;

  @override
  String toString() => message;
}

/// Tudo o que o app faz com conta e perfil passa por aqui.
///
/// As telas não falam direto com o Firebase: chamam estes métodos. Assim, quem mexe
/// numa tela não precisa saber como o Firebase funciona, e a regra fica num lugar só.
///
/// Todo método que envia dados valida antes (core/validation/input_validation.dart) e
/// lança [AuthFailure] sem chamar o Firebase se algo não passar. O servidor valida de novo.
class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
    GoogleSignIn? google,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instanceFor(region: functionsRegion),
        _storage = (() => storage ?? FirebaseStorage.instance),
        _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  /// O Storage só é aberto quando a foto sobe (os testes do login não precisam dele).
  final FirebaseStorage Function() _storage;
  final GoogleSignIn _google;

  /// Troca a foto do perfil: valida (tipo e tamanho, as regras do servidor), envia para
  /// `users/{uid}/avatar` no Storage e chama a Function setProfilePhoto, que grava o endereço no
  /// perfil e nas cópias. Devolve o endereço novo. [watchMyProfile] emite o perfil novo sozinho.
  Future<String?> setProfilePhoto(File file) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw const AuthFailure('Entre na sua conta para trocar a foto.');
    final contentType = profilePhotoContentType(file.path);
    _check('photo', validateProfilePhoto(await file.length(), contentType));
    try {
      await _storage()
          .ref('users/$uid/avatar')
          .putFile(file, SettableMetadata(contentType: contentType));
    } on FirebaseException catch (e) {
      throw AuthFailure(
        e.code == 'unauthorized'
            ? 'Não foi possível enviar a foto. Use JPEG ou PNG de até 2 MB.'
            : 'Não foi possível enviar a foto. Confira a internet e tente de novo.',
        field: 'photo',
      );
    }
    final data = await _callPhoto(const {});
    return data['photoUrl'] as String?;
  }

  /// Tira a foto do perfil (a Function apaga do Storage e volta para as iniciais).
  Future<void> removeProfilePhoto() => _callPhoto(const {'remove': true});

  Future<Map<String, dynamic>> _callPhoto(Map<String, dynamic> payload) async {
    try {
      final result = await _functions.httpsCallable('setProfilePhoto').call<Map<String, dynamic>>(payload);
      return Map<String, dynamic>.from(result.data);
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw const AuthFailure('Sem conexão. Confira a internet e tente de novo.', field: 'photo');
      }
      throw AuthFailure(e.message ?? 'Não foi possível trocar a foto.', field: 'photo');
    }
  }

  /// Emite o usuário logado (ou null) sempre que entra ou sai alguém.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({required String email, required String password}) async {
    _check('email', validateEmail(email));
    _check('password', validateExistingPassword(password));
    try {
      await _auth.signInWithEmailAndPassword(email: normalizeEmail(email), password: password);
    } on FirebaseAuthException catch (e) {
      throw _translateAuthError(e);
    }
  }

  Future<void> signUp({required String email, required String password}) async {
    _check('email', validateEmail(email));
    _check('password', validateNewPassword(password));
    try {
      await _auth.createUserWithEmailAndPassword(email: normalizeEmail(email), password: password);
    } on FirebaseAuthException catch (e) {
      throw _translateAuthError(e);
    }
  }

  /// "Continuar com Google": abre a escolha de conta do Android e entra no Firebase com ela. Vale
  /// para quem já tem conta e para quem é novo (o AuthGate decide a próxima tela).
  ///
  /// Devolve false se a pessoa fechou a escolha: não é erro, a tela não mostra nada.
  ///
  /// Mesmo e-mail de uma conta com senha: o Firebase mantém a conta (uid e dados) e troca o jeito de
  /// entrar para o Google; a senha antiga deixa de valer (docs/arquitetura.md › Entrar com Google).
  Future<bool> signInWithGoogle() async {
    final String? idToken;
    try {
      await _prepareGoogle();
      idToken = (await _google.authenticate()).authentication.idToken;
    } on GoogleSignInException catch (e) {
      _logGoogle(e);
      if (_closedByUser(e)) return false;
      throw _googleUnavailable;
    }
    if (idToken == null) throw _googleUnavailable;
    try {
      await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      return true;
    } on FirebaseAuthException catch (e) {
      throw _translateGoogleAuthError(e);
    }
  }

  /// Sem internet ou com o SHA-1 errado, o Android também manda o código `canceled`, depois de a
  /// pessoa escolher a conta ("[16] Account reauth failed."). Só o texto diz se ela fechou mesmo a
  /// escolha ("[16] Cancelled by user."). Na dúvida, a tela mostra a frase em vez de nada.
  static bool _closedByUser(GoogleSignInException e) =>
      e.code == GoogleSignInExceptionCode.canceled &&
      (e.description ?? '').toLowerCase().contains('cancel');

  static const _googleUnavailable =
      AuthFailure('Não deu para entrar com o Google. Confira a internet e tente de novo.');

  Future<void>? _googleReady;

  /// O plugin pede `initialize` uma vez só, antes de tudo. Se falhar, a próxima chamada tenta de novo.
  Future<void> _prepareGoogle() async {
    try {
      await (_googleReady ??= _google.initialize());
    } catch (_) {
      _googleReady = null;
      rethrow;
    }
  }

  /// A frase da tela é a mesma sem internet e com o SHA-1 ou o cliente errado: este log mostra o
  /// que o Google disse. Sem e-mail, e fora do app publicado.
  static void _logGoogle(GoogleSignInException e) {
    if (kReleaseMode) return;
    final description = (e.description ?? '').replaceAll(RegExp(r'\S+@\S+'), '<e-mail>');
    debugPrint('Entrar com Google: ${e.code.name} · $description '
        '(se havia internet e ninguém cancelou, confira o SHA-1 em docs/arquitetura.md › Entrar com Google)');
  }

  /// Sai também do Google, para dar para escolher outra conta depois. Com [revoke], desfaz a
  /// ligação da conta Google com o Clippo. Falhar aqui não impede de sair do Clippo.
  Future<void> _leaveGoogle({bool revoke = false}) async {
    try {
      await _prepareGoogle();
      if (revoke) {
        try {
          return await _google.disconnect(); // já inclui o signOut
        } catch (_) {
          // Sem internet, por exemplo: pelo menos sai neste celular.
        }
      }
      await _google.signOut();
    } catch (_) {
      // Celular sem os serviços do Google: não há de onde sair.
    }
  }

  /// "Esqueci a senha", passo 1: a Function requestPasswordReset manda um código para o e-mail.
  ///
  /// Não diz se existe conta com o e-mail (quem pergunta não deve descobrir quem tem conta).
  /// Pediu de novo antes da hora: nada é enviado (`sent` falso), o código que já foi continua
  /// valendo e `resendIn` diz quanto falta para poder pedir outro.
  Future<({bool sent, Duration resendIn})> requestPasswordReset({required String email}) async {
    _check('email', validateEmail(email));
    try {
      final result = await _functions
          .httpsCallable('requestPasswordReset')
          .call<Map<String, dynamic>>({'email': normalizeEmail(email)});
      return (sent: true, resendIn: _seconds(result.data['resendInSeconds']));
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      if (details is Map && details['reason'] == 'cooldown') {
        return (sent: false, resendIn: _seconds(details['retryAfterSeconds']));
      }
      throw _translateResetError(e);
    }
  }

  static Duration _seconds(Object? value) => Duration(seconds: (value as num? ?? 0).ceil());

  /// Passo 2: a Function verifyPasswordResetCode confere o código. Certo, devolve o `oobCode`, a
  /// autorização do Firebase Auth para trocar a senha uma vez.
  Future<String> verifyPasswordResetCode({required String email, required String code}) async {
    _check('email', validateEmail(email));
    _check('code', validateResetCode(code));
    try {
      final result = await _functions.httpsCallable('verifyPasswordResetCode').call<Map<String, dynamic>>({
        'email': normalizeEmail(email),
        'code': normalizeResetCode(code),
      });
      return result.data['oobCode'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw _translateResetError(e);
    }
  }

  /// Passo 3: troca a senha direto no Firebase Auth (a senha nunca passa por uma Function), que
  /// confere a PASSWORD_POLICY. Não entra na conta: chame [signIn] depois.
  Future<void> confirmPasswordReset({required String oobCode, required String newPassword}) async {
    _check('password', validateNewPassword(newPassword));
    try {
      await _auth.confirmPasswordReset(code: oobCode, newPassword: newPassword);
    } on FirebaseAuthException catch (e) {
      throw _translateAuthError(e);
    }
  }

  /// As frases das Functions de recuperação vêm com `details`. Sem ele, o erro não é nosso (sem
  /// internet, App Check, queda) e a mensagem é técnica: não vai para a tela.
  static AuthFailure _translateResetError(FirebaseFunctionsException e) {
    final details = e.details;
    if (details is Map && e.message != null) {
      return AuthFailure(e.message!, field: details['field'] as String?);
    }
    if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
      return const AuthFailure('Sem conexão. Confira a internet e tente de novo.');
    }
    return const AuthFailure('Algo deu errado. Tente de novo.');
  }

  /// Exclui a conta e os dados da pessoa (Function deleteMyAccount, LGPD) e sai do app.
  ///
  /// Nada digitado vai junto: o servidor exclui quem chamou. Lança [AuthFailure] com a frase
  /// da tela (ex.: sessão juntada que ainda trava a exclusão).
  Future<void> deleteMyAccount() async {
    try {
      await _functions.httpsCallable('deleteMyAccount').call<Map<String, dynamic>>(<String, dynamic>{});
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw const AuthFailure('Sem conexão. Confira a internet e tente de novo.');
      }
      throw AuthFailure(e.message ?? 'Não foi possível excluir a conta. Tente de novo.');
    }
    await _auth.signOut();
    await _leaveGoogle(revoke: true);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _leaveGoogle();
  }

  /// Quanto a abertura do app espera o servidor antes de usar o que está guardado no celular.
  static const Duration profileCheckTimeout = Duration(seconds: 6);

  /// O perfil existe? Se não, a pessoa criou a conta mas ainda não completou o perfil.
  ///
  /// Sem internet, não espera o Firestore desistir sozinho (a abertura ficava parada): depois de
  /// [profileCheckTimeout], usa o perfil guardado no celular. Sem nada guardado (primeira vez
  /// neste aparelho), lança [ProfileOfflineException] para a tela pedir internet.
  Future<bool> hasProfile(String uid) async {
    final ref = _firestore.doc('users/$uid');
    try {
      final snap = await ref.get().timeout(profileCheckTimeout);
      return snap.exists;
    } on Object catch (e) {
      if (e is! TimeoutException && !(e is FirebaseException && e.code == 'unavailable')) rethrow;
      try {
        final cached = await ref.get(const GetOptions(source: Source.cache));
        if (cached.exists) return true;
      } on FirebaseException {
        // Nada guardado: cai no aviso de sem internet.
      }
      throw const ProfileOfflineException();
    }
  }

  /// O @ já é de outra pessoa? Lê só `usernames/{@}` (um @ exato, como a busca de Amigos), para
  /// "Complete seu perfil" avisar ao sair do campo, antes de enviar. Quem decide de verdade é a
  /// Function, na transação: entre esta leitura e o envio, outra pessoa pode pegar o @.
  /// Sem internet ou erro na leitura: false (não trava a pessoa; o envio confere de novo).
  Future<bool> isUsernameTaken(String raw) async {
    _check('username', validateUsername(raw));
    try {
      final lock = await _firestore.doc('usernames/${normalizeUsername(raw)}').get();
      final owner = lock.data()?['uid'] as String?;
      return owner != null && owner != _auth.currentUser?.uid;
    } on FirebaseException {
      return false;
    }
  }

  /// O perfil público de quem está logado, atualizado sozinho quando mudar
  /// (a Início usa para a saudação e o avatar do topo).
  ///
  /// Emite null enquanto o perfil não existe — quem criou a conta e ainda não
  /// completou o perfil cai em "Complete seu perfil" pelo AuthGate.
  Stream<UserProfile?> watchMyProfile() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream<UserProfile?>.value(null);
    return _firestore.doc('users/$uid').snapshots().map(
          (snap) => snap.exists ? UserProfile.fromMap(snap.id, snap.data() ?? const {}) : null,
        );
  }

  /// Chama a Cloud Function completeProfile (backend/functions/src/users/completeProfile.ts).
  /// [birthDate] no formato AAAA-MM-DD.
  Future<void> completeProfile({
    required String name,
    required String username,
    required String birthDate,
  }) async {
    _check('name', validateName(name));
    _check('username', validateUsername(username));
    _check('birthDate', validateBirthDate(DateTime.tryParse(birthDate)));
    try {
      await _functions.httpsCallable('completeProfile').call<Map<String, dynamic>>({
        'name': normalizeName(name),
        'username': normalizeUsername(username),
        'birthDate': birthDate,
      });
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      final field = details is Map ? details['field'] as String? : null;
      throw AuthFailure(e.message ?? 'Não foi possível salvar seu perfil.', field: field);
    }
  }

  /// Chama a Cloud Function updateProfile (backend/functions/src/users/updateProfile.ts)
  /// para mudar o nome e/ou o @usuário na tela Perfil. Campo null = não mudar.
  ///
  /// Valida aqui antes (mesmas regras e mensagens do servidor). Não precisa atualizar a
  /// tela depois: [watchMyProfile] emite o perfil novo sozinho.
  Future<void> updateProfile({String? name, String? username}) async {
    if (name == null && username == null) {
      throw const AuthFailure('Informe o nome ou o nome de usuário.', field: 'name');
    }
    if (name != null) _check('name', validateName(name));
    if (username != null) _check('username', validateUsername(username));
    try {
      await _functions.httpsCallable('updateProfile').call<Map<String, dynamic>>({
        if (name != null) 'name': normalizeName(name),
        if (username != null) 'username': normalizeUsername(username),
      });
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      final field = details is Map ? details['field'] as String? : null;
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw AuthFailure('Sem conexão. Confira a internet e tente de novo.', field: field);
      }
      throw AuthFailure(e.message ?? 'Não foi possível salvar seu perfil.', field: field);
    }
  }

  /// Barra o envio quando a validação do app encontrou um erro.
  static void _check(String field, String? error) {
    if (error != null) throw AuthFailure(error, field: field);
  }

  /// Recusa da função de bloqueio validateNewAccount (backend), que hoje só confere o e-mail.
  static bool _isBlocked(FirebaseAuthException e) =>
      e.code.contains('blocking') || (e.message ?? '').contains('BLOCKING_FUNCTION');

  /// Sem campo para marcar: com o Google, ninguém digitou e-mail nem senha.
  static AuthFailure _translateGoogleAuthError(FirebaseAuthException e) {
    if (_isBlocked(e)) return const AuthFailure('Esse e-mail não parece válido.');
    return switch (e.code) {
      'network-request-failed' => const AuthFailure('Sem conexão. Confira a internet e tente de novo.'),
      'user-disabled' => const AuthFailure('Essa conta foi desativada.'),
      'too-many-requests' => const AuthFailure('Muitas tentativas. Espere um pouco e tente de novo.'),
      _ => const AuthFailure('Não deu para entrar com o Google. Tente de novo.'),
    };
  }

  AuthFailure _translateAuthError(FirebaseAuthException e) {
    if (_isBlocked(e)) {
      return const AuthFailure('Esse e-mail não parece válido.', field: 'email');
    }
    switch (e.code) {
      case 'invalid-email':
        return const AuthFailure('Esse e-mail não parece válido.', field: 'email');
      case 'email-already-in-use':
        return const AuthFailure('Já existe uma conta com esse e-mail. Tente entrar.', field: 'email');
      case 'weak-password':
        return const AuthFailure('Use uma senha com pelo menos 8 caracteres.', field: 'password');
      case 'password-does-not-meet-requirements':
        // Política de senha do Firebase Auth (PASSWORD_POLICY no backend).
        return const AuthFailure('Use letra maiúscula, minúscula e número na senha.', field: 'password');
      case 'expired-action-code':
      case 'invalid-action-code':
        // A autorização da recuperação de senha venceu ou já foi usada.
        return const AuthFailure('O tempo para trocar a senha acabou. Volte e peça outro código.');
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return const AuthFailure('E-mail ou senha incorretos.', field: AuthFailure.credentialsField);
      case 'too-many-requests':
        return const AuthFailure('Muitas tentativas. Espere um pouco e tente de novo.');
      case 'network-request-failed':
        return const AuthFailure('Sem conexão. Confira a internet e tente de novo.');
      default:
        return AuthFailure('Algo deu errado (${e.code}). Tente de novo.');
    }
  }
}

AuthRepository? _authRepository;

/// Instância única usada pelo app. Só acesse depois de setupFirebase() (main.dart).
/// Provisório até a área de front-end escolher o gerenciamento de estado.
AuthRepository get authRepository => _authRepository ??= AuthRepository();

/// Retorna `true` somente quando o Firebase está inicializado e há alguém logado.
/// Nos testes de widget ou no catálogo sem login, devolve `false` sem lançar erro.
/// Sem internet e sem o perfil guardado no celular: a abertura não tem como saber se a conta já
/// tem perfil. A tela pede para conectar (só acontece na primeira vez num aparelho).
class ProfileOfflineException implements Exception {
  const ProfileOfflineException();
}

bool get isUserSignedIn {
  try {
    return authRepository.currentUser != null;
  } catch (_) {
    return false;
  }
}
