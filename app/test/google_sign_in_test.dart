import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:clippo/app.dart';
import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/features/onboarding/screens/complete_profile_screen.dart';
import 'package:clippo/features/onboarding/screens/sign_in_screen.dart';
import 'package:clippo/features/onboarding/screens/sign_up_screen.dart';

const _offline = 'Sem conexão. Confira a internet e tente de novo.';
const _googleFailed = 'Não deu para entrar com o Google. Confira a internet e tente de novo.';

/// O Google de mentira: devolve [idToken], ou falha com [failure].
class _FakeGoogle extends Fake implements GoogleSignIn {
  final calls = <String>[];
  String? idToken = 'token-do-google';
  GoogleSignInException? failure;
  Object? initializeFailure;
  bool offline = false;

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    calls.add('initialize');
    final error = initializeFailure;
    initializeFailure = null; // falha uma vez só
    if (error != null) throw error;
  }

  @override
  Future<GoogleSignInAccount> authenticate({List<String> scopeHint = const []}) async {
    calls.add('authenticate');
    if (failure case final failure?) throw failure;
    return _FakeAccount(idToken);
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    if (offline) throw Exception('sem internet');
  }

  @override
  Future<void> disconnect() async {
    calls.add('disconnect');
    if (offline) throw Exception('sem internet');
  }
}

// ignore: must_be_immutable
class _FakeAccount extends Fake implements GoogleSignInAccount {
  _FakeAccount(this._idToken);

  final String? _idToken;

  @override
  GoogleSignInAuthentication get authentication => GoogleSignInAuthentication(idToken: _idToken);
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  final credentials = <AuthCredential>[];
  FirebaseAuthException? failure;
  int signedOut = 0;

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    credentials.add(credential);
    if (failure case final failure?) throw failure;
    return _FakeUserCredential();
  }

  @override
  Future<void> signOut() async => signedOut++;
}

class _FakeUserCredential extends Fake implements UserCredential {}

class _FakeFirestore extends Fake implements FirebaseFirestore {}

class _FakeFunctions extends Fake implements FirebaseFunctions {
  FirebaseFunctionsException? failure;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) => _FakeCallable(failure);
}

class _FakeCallable extends Fake implements HttpsCallable {
  _FakeCallable(this._failure);

  final FirebaseFunctionsException? _failure;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    if (_failure case final failure?) throw failure;
    return _FakeResult<T>();
  }
}

class _FakeResult<T> extends Fake implements HttpsCallableResult<T> {}

/// O AuthRepository de mentira das telas.
class _FakeRepository extends Fake implements AuthRepository {
  int calls = 0;
  bool chosen = true;
  AuthFailure? failure;

  @override
  Future<bool> signInWithGoogle() async {
    calls++;
    if (failure case final failure?) throw failure;
    return chosen;
  }
}

Widget _app(Widget home) => MaterialApp(theme: clippoTheme(Brightness.light), home: home);

Future<void> _open(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(Builder(
    builder: (context) => TextButton(
      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)),
      child: const Text('raiz'),
    ),
  )));
  await tester.tap(find.text('raiz'));
  await tester.pumpAndSettle();
}

Future<void> _tapGoogle(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Continuar com Google'));
  await tester.tap(find.text('Continuar com Google'));
  await tester.pumpAndSettle();
}

void main() {
  group('AuthRepository', () {
    late _FakeGoogle google;
    late _FakeFirebaseAuth auth;
    late _FakeFunctions functions;
    late AuthRepository repository;

    setUp(() {
      google = _FakeGoogle();
      auth = _FakeFirebaseAuth();
      functions = _FakeFunctions();
      repository = AuthRepository(
        auth: auth,
        firestore: _FakeFirestore(),
        functions: functions,
        google: google,
      );
    });

    Matcher failsWith(String message) => throwsA(isA<AuthFailure>()
        .having((e) => e.message, 'message', message)
        .having((e) => e.field, 'field', isNull));

    test('entra no Firebase com o token da conta escolhida', () async {
      expect(await repository.signInWithGoogle(), isTrue);
      final credential = auth.credentials.single as OAuthCredential;
      expect(credential.providerId, 'google.com');
      expect(credential.idToken, 'token-do-google');
    });

    test('prepara o Google uma vez só, e de novo se a primeira falhar', () async {
      google.initializeFailure = const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      );
      await expectLater(repository.signInWithGoogle(), failsWith(_googleFailed));
      await repository.signInWithGoogle();
      await repository.signInWithGoogle();
      expect(google.calls, ['initialize', 'initialize', 'authenticate', 'authenticate']);
    });

    // Os textos que o Android manda quando a pessoa fecha a escolha de conta.
    for (final description in [
      '[16] Cancelled by user.',
      'activity is cancelled by the user.',
    ]) {
      test('cancelar não é erro e não chama o Firebase: $description', () async {
        google.failure = GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: description,
        );
        expect(await repository.signInWithGoogle(), isFalse);
        expect(auth.credentials, isEmpty);
      });
    }

    // Visto no celular sem internet (23/12/2026): a pessoa escolheu a conta, e o Android diz
    // "canceled" mesmo assim. SHA-1 errado chega igual.
    test('"canceled" sem ninguém cancelar mostra a frase e registra o motivo sem o e-mail', () async {
      final log = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => log.add(message ?? '');
      addTearDown(() => debugPrint = original);
      google.failure = const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
        description: '[16] Account reauth failed. rafa@email.com',
      );

      await expectLater(repository.signInWithGoogle(), failsWith(_googleFailed));
      expect(auth.credentials, isEmpty);
      expect(log.single, contains('canceled'));
      expect(log.single, contains('[16] Account reauth failed.'));
      expect(log.single, isNot(contains('rafa@email.com')));
    });

    test('falha do Google vira uma frase, sem texto técnico', () async {
      google.failure = const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'No credential available',
      );
      await expectLater(repository.signInWithGoogle(), failsWith(_googleFailed));
      expect(auth.credentials, isEmpty);
    });

    test('conta sem token não chega ao Firebase', () async {
      google.idToken = null;
      await expectLater(repository.signInWithGoogle(), failsWith(_googleFailed));
      expect(auth.credentials, isEmpty);
    });

    for (final (code, message) in [
      ('network-request-failed', _offline),
      // Não pode dizer "E-mail ou senha incorretos.": ninguém digitou senha.
      ('invalid-credential', 'Não deu para entrar com o Google. Tente de novo.'),
      ('user-disabled', 'Essa conta foi desativada.'),
      ('blocking-function-error', 'Esse e-mail não parece válido.'),
    ]) {
      test('recusa do Firebase: $code', () async {
        auth.failure = FirebaseAuthException(code: code);
        await expectLater(repository.signInWithGoogle(), failsWith(message));
      });
    }

    test('sair sai do Firebase e do Google, mesmo com o app recém-aberto', () async {
      await repository.signOut();
      expect(auth.signedOut, 1);
      expect(google.calls, ['initialize', 'signOut']);
    });

    test('sair funciona mesmo se o Google falhar', () async {
      google.offline = true;
      await repository.signOut();
      expect(auth.signedOut, 1);
    });

    test('excluir a conta também desfaz a ligação com o Google', () async {
      await repository.deleteMyAccount();
      expect(auth.signedOut, 1);
      expect(google.calls, ['initialize', 'disconnect']);
    });

    test('excluir sem conseguir falar com o Google ainda sai dele no celular', () async {
      google.offline = true;
      await repository.deleteMyAccount();
      expect(auth.signedOut, 1);
      expect(google.calls, ['initialize', 'disconnect', 'signOut']);
    });

    test('se a exclusão falhar, a pessoa continua logada', () async {
      functions.failure = FirebaseFunctionsException(code: 'unavailable', message: 'x');
      await expectLater(repository.deleteMyAccount(), failsWith(_offline));
      expect(auth.signedOut, 0);
      expect(google.calls, isEmpty);
    });
  });

  for (final (name, build) in <(String, Widget Function(AuthRepository))>[
    ('Entrar', (repository) => SignInScreen(repository: repository)),
    ('Criar conta', (repository) => SignUpScreen(repository: repository)),
  ]) {
    group('$name com Google', () {
      late _FakeRepository repository;
      setUp(() => repository = _FakeRepository());

      testWidgets('entrou: fecha a pilha para o AuthGate assumir', (tester) async {
        await _open(tester, build(repository));
        await _tapGoogle(tester);
        expect(repository.calls, 1);
        expect(find.text('raiz'), findsOneWidget);
      });

      testWidgets('cancelou: fica na tela, sem erro, e dá para tentar de novo', (tester) async {
        repository.chosen = false;
        await _open(tester, build(repository));
        final before = tester.widgetList(find.byType(Text)).length;
        await _tapGoogle(tester);
        expect(tester.widgetList(find.byType(Text)).length, before); // nenhuma frase nova
        await _tapGoogle(tester);
        expect(repository.calls, 2);
      });

      testWidgets('sem internet: mostra a frase, e ela some na nova tentativa', (tester) async {
        repository.failure = const AuthFailure(_offline);
        await _open(tester, build(repository));
        await _tapGoogle(tester);
        expect(find.text(_offline), findsOneWidget);

        repository
          ..failure = null
          ..chosen = false;
        await _tapGoogle(tester);
        expect(find.text(_offline), findsNothing);
      });

      testWidgets('não exige e-mail e senha preenchidos', (tester) async {
        await _open(tester, build(repository));
        await _tapGoogle(tester);
        expect(find.text('Informe seu e-mail.'), findsNothing);
      });
    });
  }

  group('depois de entrar', () {
    testWidgets('conta nova: "Complete seu perfil" com o nome do Google, editável', (tester) async {
      await tester.pumpWidget(_app(ProfileGate(
        uid: 'novo',
        suggestedName: 'Rafa Costa',
        hasProfile: (_) async => false,
      )));
      await tester.pumpAndSettle();
      expect(find.byType(CompleteProfileScreen), findsOneWidget);
      expect(find.text('Rafa Costa'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Rafinha');
      await tester.pump();
      expect(find.text('Rafinha'), findsOneWidget);
    });

    testWidgets('conta por e-mail: o nome começa vazio', (tester) async {
      await tester.pumpWidget(_app(ProfileGate(uid: 'novo', hasProfile: (_) async => false)));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, isEmpty);
    });

    testWidgets('quem já tem perfil entra direto', (tester) async {
      await tester.pumpWidget(_app(ProfileGate(
        uid: 'rafa',
        suggestedName: 'Rafa Costa',
        hasProfile: (_) async => true,
        app: const Text('Início'),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Início'), findsOneWidget);
      expect(find.byType(CompleteProfileScreen), findsNothing);
    });
  });
}
