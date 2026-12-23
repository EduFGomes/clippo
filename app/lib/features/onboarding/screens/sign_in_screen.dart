import 'package:flutter/material.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/validation/input_validation.dart';
import 'package:clippo/core/widgets/clippo_back_button.dart';
import 'package:clippo/core/widgets/clippo_google_button.dart';
import 'package:clippo/core/widgets/clippo_link_line.dart';
import 'package:clippo/core/widgets/clippo_primary_button.dart';
import 'package:clippo/core/widgets/clippo_screen_ground.dart';
import 'package:clippo/core/widgets/clippo_screen_title.dart';
import 'package:clippo/core/widgets/clippo_slide_route.dart';
import 'package:clippo/core/widgets/clippo_text_field.dart';
import 'package:clippo/features/onboarding/screens/forgot_password_screen.dart';
import 'package:clippo/features/onboarding/screens/sign_up_screen.dart';

/// Entrada · Entrar com e-mail e senha ou com a conta Google.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.repository});

  /// Nulo = `authRepository` (os testes trocam).
  final AuthRepository? repository;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;

  /// Um jeito de entrar por vez.
  bool get _busy => _loading || _googleLoading;

  AuthRepository get _repository => widget.repository ?? authRepository;

  /// Erro de cada campo (validação do app ou resposta do Firebase).
  final Map<String, String> _fieldErrors = {};

  /// Erro da linha do "Esqueci a senha" (credenciais erradas, sem internet…).
  String? _error;

  /// "E-mail ou senha incorretos.": os dois campos ficam marcados.
  bool _credentialsError = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clearError(String field) {
    if (_fieldErrors.containsKey(field) || _error != null) {
      setState(() {
        _fieldErrors.remove(field);
        _error = null;
        _credentialsError = false;
      });
    }
  }

  /// "Esqueci a senha": o e-mail já digitado vai junto, para não digitar de novo.
  void _forgotPassword() => Navigator.of(context).push(
        ClippoSlideRoute<void>(
          builder: (_) => ForgotPasswordScreen(
            initialEmail: _email.text,
            repository: widget.repository,
          ),
        ),
      );

  Future<void> _submit() async {
    if (_busy) return;
    final errors = <String, String?>{
      'email': validateEmail(_email.text),
      'password': validateExistingPassword(_password.text),
    }..removeWhere((_, error) => error == null);
    setState(() {
      _fieldErrors
        ..clear()
        ..addAll(errors.cast<String, String>());
      _error = null;
      _credentialsError = false;
    });
    if (errors.isNotEmpty) return; // nada vai para o Firebase sem passar na validação

    setState(() => _loading = true);
    try {
      await _repository.signIn(email: _email.text, password: _password.text);
      // A raiz do app (AuthGate) percebe o login e mostra a tela certa; aqui só fechamos a pilha.
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      setState(() {
        if (e.field == null || e.field == AuthFailure.credentialsField) {
          _error = e.message;
          _credentialsError = e.field == AuthFailure.credentialsField;
        } else {
          _fieldErrors[e.field!] = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_busy) return;
    setState(() {
      _fieldErrors.clear();
      _error = null;
      _credentialsError = false;
      _googleLoading = true;
    });
    try {
      final signedIn = await _repository.signInWithGoogle();
      if (signedIn && mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ClippoColors.of(context);
    return ClippoScreenGround(
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClippoPrimaryButton(label: 'Entrar', loading: _loading, onPressed: _submit),
          const SizedBox(height: ClippoSpace.spaceM),
          ClippoGoogleButton(loading: _googleLoading, onPressed: _continueWithGoogle),
          const SizedBox(height: ClippoSpace.spaceS),
          ClippoLinkLine(
            prefix: 'Ainda não tem conta?',
            action: 'Criar conta',
            onPressed: () => Navigator.of(context).pushReplacement(
              ClippoSlideRoute<void>(builder: (_) => SignUpScreen(repository: widget.repository)),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (Navigator.of(context).canPop()) ...[
            const ClippoBackButton(),
            const SizedBox(height: ClippoSpace.section),
          ],
          const ClippoScreenTitle(
            line1: 'De volta',
            line2: 'ao jogo.',
            subtitle: 'Seus highlights estão te esperando.',
          ),
          const SizedBox(height: ClippoSpace.section),
          ClippoTextField(
            label: 'E-mail',
            hint: 'voce@email.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            hasError: _credentialsError,
            errorText: _fieldErrors['email'],
            onChanged: (_) => _clearError('email'),
          ),
          const SizedBox(height: ClippoSpace.spaceM),
          ClippoTextField.password(
            label: 'Senha',
            hint: 'sua senha',
            controller: _password,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            hasError: _credentialsError,
            errorText: _fieldErrors['password'],
            onChanged: (_) => _clearError('password'),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: ClippoSpace.spaceM),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: _error != null
                      ? Text(_error!, style: ClippoText.errorInline.copyWith(color: colors.error))
                      : const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: ClippoSpace.spaceM),
              Semantics(
                button: true,
                label: 'Esqueci a senha',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _forgotPassword,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: ClippoSize.minTouchTarget),
                    child: Align(
                      alignment: AlignmentDirectional.topEnd,
                      widthFactor: 1,
                      child: Text(
                        'Esqueci a senha',
                        style: ClippoText.linkS.copyWith(color: colors.accent),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
