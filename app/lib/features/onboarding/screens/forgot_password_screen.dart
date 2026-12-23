import 'package:flutter/material.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/validation/input_validation.dart';
import 'package:clippo/core/widgets/clippo_back_button.dart';
import 'package:clippo/core/widgets/clippo_primary_button.dart';
import 'package:clippo/core/widgets/clippo_screen_ground.dart';
import 'package:clippo/core/widgets/clippo_screen_title.dart';
import 'package:clippo/core/widgets/clippo_slide_route.dart';
import 'package:clippo/core/widgets/clippo_text_field.dart';
import 'package:clippo/features/onboarding/screens/reset_code_screen.dart';

/// Entrada · Esqueci a senha, passo 1: o e-mail que vai receber o código.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = '', this.repository});

  /// O que já estava digitado em Entrar.
  final String initialEmail;

  /// Nulo = `authRepository` (os testes trocam).
  final AuthRepository? repository;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail.trim());
  bool _loading = false;

  /// Erro embaixo do campo (validação do app ou do servidor).
  String? _emailError;

  /// Erro que não é do campo (ex.: sem internet).
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _clearErrors() {
    if (_emailError == null && _error == null) return;
    setState(() {
      _emailError = null;
      _error = null;
    });
  }

  Future<void> _submit() async {
    final emailError = validateEmail(_email.text);
    setState(() {
      _emailError = emailError;
      _error = null;
    });
    if (emailError != null) return; // nada vai para o servidor sem passar na validação

    final email = normalizeEmail(_email.text);
    setState(() => _loading = true);
    try {
      final request = await (widget.repository ?? authRepository).requestPasswordReset(email: email);
      if (!mounted) return;
      // Voltou daqui e pediu de novo durante a espera: o código que já foi continua valendo.
      Navigator.of(context).push(
        ClippoSlideRoute<void>(
          builder: (_) => ResetCodeScreen(
            email: email,
            resendIn: request.resendIn,
            repository: widget.repository,
          ),
        ),
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field == 'email') {
          _emailError = e.message;
        } else {
          _error = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ClippoColors.of(context);
    return ClippoScreenGround(
      footer: ClippoPrimaryButton(label: 'Enviar código', loading: _loading, onPressed: _submit),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (Navigator.of(context).canPop()) ...[
            const ClippoBackButton(),
            const SizedBox(height: ClippoSpace.section),
          ],
          const ClippoScreenTitle(
            line1: 'Esqueceu',
            line2: 'a senha?',
            subtitle: 'Mandamos um código para o seu e-mail.',
          ),
          const SizedBox(height: ClippoSpace.section),
          ClippoTextField(
            label: 'E-mail',
            hint: 'voce@email.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            errorText: _emailError,
            onChanged: (_) => _clearErrors(),
            onSubmitted: (_) {
              if (!_loading) _submit();
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: ClippoSpace.spaceM),
            Semantics(
              liveRegion: true,
              child: Text(_error!, style: ClippoText.label.copyWith(color: colors.error)),
            ),
          ],
        ],
      ),
    );
  }
}
