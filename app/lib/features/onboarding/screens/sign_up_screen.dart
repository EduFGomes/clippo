import 'package:flutter/material.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/validation/input_validation.dart';
import 'package:clippo/core/widgets/clippo_back_button.dart';
import 'package:clippo/core/widgets/clippo_google_button.dart';
import 'package:clippo/core/widgets/clippo_link_line.dart';
import 'package:clippo/core/widgets/clippo_password_meter.dart';
import 'package:clippo/core/widgets/clippo_primary_button.dart';
import 'package:clippo/core/widgets/clippo_screen_ground.dart';
import 'package:clippo/core/widgets/clippo_screen_title.dart';
import 'package:clippo/core/widgets/clippo_slide_route.dart';
import 'package:clippo/core/widgets/clippo_text_field.dart';
import 'package:clippo/features/onboarding/screens/sign_in_screen.dart';

/// Entrada · Criar conta com e-mail e senha ou com a conta Google.
/// Depois que a conta nasce no Firebase Auth, o AuthGate leva para "Complete seu perfil".
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.repository});

  /// Nulo = `authRepository` (os testes trocam).
  final AuthRepository? repository;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _emailFocus = FocusNode();
  bool _loading = false;
  bool _googleLoading = false;

  /// Um jeito de entrar por vez.
  bool get _busy => _loading || _googleLoading;

  AuthRepository get _repository => widget.repository ?? authRepository;

  /// Erro de cada campo (validação do app ou resposta do Firebase).
  final Map<String, String> _fieldErrors = {};

  /// Erro que não é de um campo (ex.: sem internet).
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(_refresh);
    _confirm.addListener(_refresh);
    _emailFocus.addListener(_onEmailFocus);
  }

  /// Saiu do campo do e-mail: confere o formato na hora, não só no "Criar conta". Se o e-mail
  /// já tem conta, só o envio diz (o Firebase não conta quais e-mails existem, de propósito).
  void _onEmailFocus() {
    if (_emailFocus.hasFocus || _email.text.trim().isEmpty) return;
    final error = validateEmail(_email.text);
    if (error != null) setState(() => _fieldErrors['email'] = error);
  }

  @override
  void dispose() {
    _email.dispose();
    _emailFocus.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  /// Habilita o botão; o e-mail é conferido ao tocar (o erro aparece embaixo do campo).
  bool get _valid =>
      validateNewPassword(_password.text) == null &&
      validatePasswordConfirmation(_password.text, _confirm.text) == null;

  void _clearError(String field) {
    if (_fieldErrors.containsKey(field) || _error != null) {
      setState(() {
        _fieldErrors.remove(field);
        _error = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final errors = <String, String?>{
      'email': validateEmail(_email.text),
      'password': validateNewPassword(_password.text),
      'confirm': validatePasswordConfirmation(_password.text, _confirm.text),
    }..removeWhere((_, error) => error == null);
    setState(() {
      _fieldErrors
        ..clear()
        ..addAll(errors.cast<String, String>());
      _error = null;
    });
    if (errors.isNotEmpty) return; // nada vai para o Firebase sem passar na validação

    setState(() => _loading = true);
    try {
      await _repository.signUp(email: _email.text, password: _password.text);
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      setState(() {
        if (e.field == null) {
          _error = e.message;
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
          ClippoPrimaryButton(
            label: 'Criar conta',
            enabled: _valid,
            loading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: ClippoSpace.spaceM),
          ClippoGoogleButton(loading: _googleLoading, onPressed: _continueWithGoogle),
          const SizedBox(height: ClippoSpace.spaceS),
          ClippoLinkLine(
            prefix: 'Já tem conta?',
            action: 'Entrar',
            onPressed: () => Navigator.of(context).pushReplacement(
              ClippoSlideRoute<void>(builder: (_) => SignInScreen(repository: widget.repository)),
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
            line1: 'Criar',
            line2: 'conta.',
            subtitle: 'Seus lances ficam guardados na sua conta.',
          ),
          const SizedBox(height: ClippoSpace.section),
          ClippoTextField(
            label: 'E-mail',
            hint: 'voce@email.com',
            controller: _email,
            focusNode: _emailFocus,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            errorText: _fieldErrors['email'],
            onChanged: (_) => _clearError('email'),
          ),
          const SizedBox(height: ClippoSpace.spaceM),
          ClippoTextField.password(
            label: 'Senha',
            hint: 'mínimo de 8 caracteres',
            controller: _password,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            errorText: _fieldErrors['password'],
            onChanged: (_) => _clearError('password'),
          ),
          ClippoPasswordMeter(password: _password.text),
          const SizedBox(height: ClippoSpace.spaceM),
          ClippoTextField.confirmation(
            label: 'Confirme a senha',
            hint: 'repita a senha',
            controller: _confirm,
            password: _password,
            textInputAction: TextInputAction.done,
            errorText: _fieldErrors['confirm'],
            onChanged: (_) => _clearError('confirm'),
            onSubmitted: (_) {
              if (_valid) _submit();
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: ClippoSpace.spaceM),
            Text(_error!, style: ClippoText.label.copyWith(color: colors.error)),
          ],
        ],
      ),
    );
  }
}
