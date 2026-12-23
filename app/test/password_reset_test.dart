import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/widgets/clippo_code_field.dart';
import 'package:clippo/core/widgets/clippo_primary_button.dart';
import 'package:clippo/features/onboarding/screens/forgot_password_screen.dart';
import 'package:clippo/features/onboarding/screens/new_password_screen.dart';
import 'package:clippo/features/onboarding/screens/reset_code_screen.dart';
import 'package:clippo/features/onboarding/screens/sign_in_screen.dart';

/// O AuthRepository de mentira: anota as chamadas e falha quando o teste pede.
class _FakeAuth implements AuthRepository {
  final calls = <String>[];
  final failures = <String, AuthFailure>{};
  bool sent = true;
  Duration resendIn = const Duration(seconds: 60);

  void _call(String method, String arguments) {
    calls.add('$method $arguments');
    final failure = failures.remove(method); // falha uma vez só
    if (failure != null) throw failure;
  }

  @override
  Future<({bool sent, Duration resendIn})> requestPasswordReset({required String email}) async {
    _call('request', email);
    return (sent: sent, resendIn: resendIn);
  }

  @override
  Future<String> verifyPasswordResetCode({required String email, required String code}) async {
    _call('verify', '$email $code');
    return 'oob';
  }

  @override
  Future<void> confirmPasswordReset({required String oobCode, required String newPassword}) async =>
      _call('confirm', '$oobCode $newPassword');

  @override
  Future<void> signIn({required String email, required String password}) async =>
      _call('signIn', '$email $password');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _email = 'rafa@email.com';

Future<void> _open(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: clippoTheme(Brightness.light),
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)),
        child: const Text('raiz'),
      ),
    ),
  ));
  await tester.tap(find.text('raiz'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Finder _in(Type screen) => find.descendant(of: find.byType(screen), matching: find.byType(TextField));

ClippoPrimaryButton _button(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(ClippoPrimaryButton, label));

void main() {
  late _FakeAuth auth;
  setUp(() => auth = _FakeAuth());

  Widget codeScreen([Duration resendIn = const Duration(seconds: 60)]) =>
      ResetCodeScreen(email: _email, resendIn: resendIn, repository: auth);

  testWidgets('"Esqueci a senha" abre a tela com o e-mail já digitado em Entrar', (tester) async {
    await _open(tester, const SignInScreen());
    await tester.enterText(_in(SignInScreen).first, ' $_email ');
    await _tap(tester, 'Esqueci a senha');
    expect(find.text('ESQUECEU\nA SENHA?'), findsOneWidget);
    expect(tester.widget<TextField>(_in(ForgotPasswordScreen)).controller!.text, _email);
  });

  testWidgets('do e-mail até entrar com a senha nova', (tester) async {
    await _open(tester, ForgotPasswordScreen(initialEmail: 'Rafa@Email.com', repository: auth));
    await _tap(tester, 'Enviar código');
    expect(find.text('CONFIRA\nSEU E-MAIL.'), findsOneWidget);
    expect(find.textContaining(_email), findsOneWidget); // diz para qual e-mail foi

    // Colar com espaço já confere, sem precisar tocar em "Continuar".
    await tester.enterText(_in(ResetCodeScreen), '004 217');
    await tester.pumpAndSettle();
    expect(find.text('SENHA\nNOVA.'), findsOneWidget);

    expect(_button(tester, 'Salvar senha').enabled, isFalse);
    await tester.enterText(_in(NewPasswordScreen).at(0), 'Nova12345');
    await tester.enterText(_in(NewPasswordScreen).at(1), 'Nova12345');
    await tester.pump();
    await _tap(tester, 'Salvar senha');

    expect(auth.calls, [
      'request $_email',
      'verify $_email 004217',
      'confirm oob Nova12345',
      'signIn $_email Nova12345',
    ]);
    expect(find.text('raiz'), findsOneWidget); // pilha fechada: o AuthGate assume
  });

  group('e-mail', () {
    testWidgets('inválido não sai do app, e o erro some ao corrigir', (tester) async {
      await _open(tester, ForgotPasswordScreen(repository: auth));
      await _tap(tester, 'Enviar código');
      expect(find.text('Informe seu e-mail.'), findsOneWidget);
      await tester.enterText(_in(ForgotPasswordScreen), 'rafa@g');
      await _tap(tester, 'Enviar código');
      expect(find.text('Esse e-mail não parece válido.'), findsOneWidget);
      await tester.enterText(_in(ForgotPasswordScreen), _email);
      await tester.pump();
      expect(find.text('Esse e-mail não parece válido.'), findsNothing);
      expect(auth.calls, isEmpty);
    });

    testWidgets('sem internet fica na tela, com a frase embaixo', (tester) async {
      const offline = 'Sem conexão. Confira a internet e tente de novo.';
      auth.failures['request'] = const AuthFailure(offline);
      await _open(tester, ForgotPasswordScreen(initialEmail: _email, repository: auth));
      await _tap(tester, 'Enviar código');
      expect(find.text(offline), findsOneWidget);
      expect(find.byType(ResetCodeScreen), findsNothing);
    });
  });

  group('código', () {
    testWidgets('errado mostra a frase e limpa as caixas; digitar de novo tira o erro', (tester) async {
      const wrong = 'Código errado. Confira o e-mail mais recente.';
      auth.failures['verify'] = const AuthFailure(wrong, field: 'code');
      await _open(tester, codeScreen());
      expect(_button(tester, 'Continuar').enabled, isFalse);
      await tester.enterText(_in(ResetCodeScreen), '111111');
      await tester.pumpAndSettle();
      expect(find.text(wrong), findsOneWidget);
      expect(tester.widget<TextField>(_in(ResetCodeScreen)).controller!.text, isEmpty);

      await tester.enterText(_in(ResetCodeScreen), '2');
      await tester.pump();
      expect(find.text(wrong), findsNothing);
    });

    testWidgets('sem internet mantém o código para tentar de novo', (tester) async {
      auth.failures['verify'] = const AuthFailure('Sem conexão. Confira a internet e tente de novo.');
      await _open(tester, codeScreen());
      await tester.enterText(_in(ResetCodeScreen), '123456');
      await tester.pumpAndSettle();
      expect(find.textContaining('Sem conexão.'), findsOneWidget);
      await _tap(tester, 'Continuar');
      expect(find.byType(NewPasswordScreen), findsOneWidget);
    });

    testWidgets('"Reenviar código" espera a contagem, reenvia e conta de novo', (tester) async {
      await _open(tester, codeScreen(const Duration(seconds: 3)));
      await tester.tap(find.textContaining('Reenviar código em'));
      expect(auth.calls, isEmpty);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.text('Reenviar código'));
      await tester.pump();
      await tester.pump();
      expect(auth.calls, ['request $_email']);
      expect(find.text('Reenviar código em 60s'), findsOneWidget);
      expect(find.text('Código novo enviado. O anterior não vale mais.'), findsOneWidget);
    });

    testWidgets('se o servidor ainda pede espera, não diz que enviou', (tester) async {
      auth
        ..sent = false
        ..resendIn = const Duration(seconds: 20);
      await _open(tester, codeScreen(Duration.zero));
      await tester.tap(find.text('Reenviar código'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Reenviar código em 20s'), findsOneWidget);
      expect(find.textContaining('Código novo enviado'), findsNothing);
    });

    testWidgets('"Corrigir" volta para o e-mail', (tester) async {
      await _open(tester, ForgotPasswordScreen(initialEmail: _email, repository: auth));
      await _tap(tester, 'Enviar código');
      await tester.tap(find.textContaining('Corrigir', findRichText: true));
      await tester.pumpAndSettle();
      expect(find.byType(ResetCodeScreen), findsNothing);
      expect(tester.widget<TextField>(_in(ForgotPasswordScreen)).controller!.text, _email);
      expect(_button(tester, 'Enviar código').loading, isFalse);
    });

    test('colar troca o que estava digitado; número a mais é ignorado', () {
      String type(String from, String to) => const CodeInputFormatter(6)
          .formatEditUpdate(TextEditingValue(text: from), TextEditingValue(text: to))
          .text;
      expect(type('', 'Seu código: 004 217'), '004217');
      expect(type('12', '12345678'), '345678');
      expect(type('123456', '1234567'), '123456');
      expect(type('12', '12a'), '12');
      expect(type('123456', '12345'), '12345');
    });
  });

  group('senha nova', () {
    Future<void> fill(WidgetTester tester, String password) async {
      await _open(tester, NewPasswordScreen(email: _email, oobCode: 'oob', repository: auth));
      await tester.enterText(_in(NewPasswordScreen).at(0), password);
      await tester.enterText(_in(NewPasswordScreen).at(1), password);
      await tester.pump();
    }

    testWidgets('fora da regra não salva', (tester) async {
      await fill(tester, 'nova12345');
      expect(find.text('falta maiúscula'), findsOneWidget);
      expect(_button(tester, 'Salvar senha').enabled, isFalse);
    });

    testWidgets('recusa do Firebase aparece embaixo da senha', (tester) async {
      const policy = 'Use letra maiúscula, minúscula e número na senha.';
      auth.failures['confirm'] = const AuthFailure(policy, field: 'password');
      await fill(tester, 'Nova12345');
      await _tap(tester, 'Salvar senha');
      expect(find.text(policy), findsOneWidget);
      expect(auth.calls, ['confirm oob Nova12345']); // sem trocar, não tenta entrar
    });

    testWidgets('trocou mas não entrou: tentar de novo só entra', (tester) async {
      auth.failures['signIn'] = const AuthFailure('Sem conexão. Confira a internet e tente de novo.');
      await fill(tester, 'Nova12345');
      await _tap(tester, 'Salvar senha');
      expect(find.textContaining('Senha trocada, mas não deu para entrar.'), findsOneWidget);
      auth.calls.clear();
      await _tap(tester, 'Entrar');
      expect(auth.calls, ['signIn $_email Nova12345']);
      expect(find.text('raiz'), findsOneWidget);
    });
  });
}
