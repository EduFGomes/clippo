import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/validation/input_validation.dart';
import 'package:clippo/core/widgets/clippo_back_button.dart';
import 'package:clippo/core/widgets/clippo_code_field.dart';
import 'package:clippo/core/widgets/clippo_link_line.dart';
import 'package:clippo/core/widgets/clippo_message.dart';
import 'package:clippo/core/widgets/clippo_primary_button.dart';
import 'package:clippo/core/widgets/clippo_screen_ground.dart';
import 'package:clippo/core/widgets/clippo_screen_title.dart';
import 'package:clippo/core/widgets/clippo_slide_route.dart';
import 'package:clippo/core/widgets/clippo_text_button.dart';
import 'package:clippo/features/onboarding/screens/new_password_screen.dart';

/// Entrada · Esqueci a senha, passo 2: o código que chegou no e-mail.
class ResetCodeScreen extends StatefulWidget {
  const ResetCodeScreen({super.key, required this.email, required this.resendIn, this.repository});

  final String email;

  /// Quanto falta para poder pedir outro código.
  final Duration resendIn;

  /// Nulo = `authRepository` (os testes trocam).
  final AuthRepository? repository;

  @override
  State<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

class _ResetCodeScreenState extends State<ResetCodeScreen> {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  bool _verifying = false;
  bool _resending = false;

  /// Erro embaixo das caixas (código errado, vencido…).
  String? _codeError;

  /// Erro que não é do código (ex.: sem internet).
  String? _error;

  Timer? _timer;
  int _secondsLeft = 0;

  AuthRepository get _repository => widget.repository ?? authRepository;

  @override
  void initState() {
    super.initState();
    _startCountdown(widget.resendIn);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  /// O timer para enquanto a pessoa está no app de e-mail; o relógio acerta a conta na volta.
  void _startCountdown(Duration wait) {
    _timer?.cancel();
    final until = DateTime.now().add(wait);
    _secondsLeft = wait.inSeconds;
    if (_secondsLeft <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final byClock = (until.difference(DateTime.now()).inMilliseconds / 1000).ceil();
      setState(() => _secondsLeft = max(0, min(_secondsLeft - 1, byClock)));
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  void _clearErrors() {
    if (_codeError == null && _error == null) return;
    setState(() {
      _codeError = null;
      _error = null;
    });
  }

  Future<void> _verify() async {
    if (_verifying || _resending) return;
    final codeError = validateResetCode(_code.text);
    setState(() {
      _codeError = codeError;
      _error = null;
    });
    if (codeError != null) return; // nada vai para o servidor sem passar na validação

    setState(() => _verifying = true);
    try {
      final oobCode = await _repository.verifyPasswordResetCode(email: widget.email, code: _code.text);
      if (!mounted) return;
      // Troca esta tela: o código já foi usado, voltar para cá não serviria para nada.
      Navigator.of(context).pushReplacement<void, void>(
        ClippoSlideRoute<void>(
          builder: (_) => NewPasswordScreen(
            email: widget.email,
            oobCode: oobCode,
            repository: widget.repository,
          ),
        ),
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field == 'code') {
          _codeError = e.message;
          _code.clear(); // pronto para digitar ou colar de novo
          _codeFocus.requestFocus();
        } else {
          _error = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _codeError = null;
      _error = null;
    });
    try {
      final request = await _repository.requestPasswordReset(email: widget.email);
      if (!mounted) return;
      setState(() => _startCountdown(request.resendIn));
      if (request.sent) {
        _code.clear();
        showClippoMessage(context, 'Código novo enviado. O anterior não vale mais.');
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  String get _resendLabel {
    if (_resending) return 'Enviando…';
    return _secondsLeft > 0 ? 'Reenviar código em ${_secondsLeft}s' : 'Reenviar código';
  }

  @override
  Widget build(BuildContext context) {
    final colors = ClippoColors.of(context);
    return ClippoScreenGround(
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListenableBuilder(
            listenable: _code,
            builder: (context, _) => ClippoPrimaryButton(
              label: 'Continuar',
              enabled: validateResetCode(_code.text) == null,
              loading: _verifying,
              onPressed: _verify,
            ),
          ),
          const SizedBox(height: ClippoSpace.spaceS),
          ClippoLinkLine(
            prefix: 'E-mail errado?',
            action: 'Corrigir',
            onPressed: () => Navigator.of(context).maybePop(),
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
          // "Se … tem conta": o servidor não conta quais e-mails têm conta, e a tela também não.
          ClippoScreenTitle(
            line1: 'Confira',
            line2: 'seu e-mail.',
            subtitle: 'Se ${widget.email} tem conta no Clippo, o código já foi. Ele vale por 10 minutos.',
          ),
          const SizedBox(height: ClippoSpace.section),
          ClippoCodeField(
            controller: _code,
            focusNode: _codeFocus,
            length: resetCodeLength,
            autofocus: true,
            errorText: _codeError,
            onChanged: (_) => _clearErrors(),
            onCompleted: (_) => _verify(),
          ),
          if (_error != null) ...[
            const SizedBox(height: ClippoSpace.spaceM),
            Semantics(
              liveRegion: true,
              child: Text(_error!, style: ClippoText.label.copyWith(color: colors.error)),
            ),
          ],
          const SizedBox(height: ClippoSpace.spaceL),
          Text(
            'Não chegou? Olhe também o spam.',
            textAlign: TextAlign.center,
            style: ClippoText.body.copyWith(color: colors.textMuted),
          ),
          ClippoTextButton(
            label: _resendLabel,
            onPressed: _secondsLeft > 0 || _resending || _verifying ? null : _resend,
          ),
        ],
      ),
    );
  }
}
