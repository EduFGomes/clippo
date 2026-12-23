import 'package:flutter/material.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/validation/input_validation.dart';
import 'package:clippo/core/widgets/clippo_back_button.dart';
import 'package:clippo/core/widgets/clippo_password_meter.dart';
import 'package:clippo/core/widgets/clippo_primary_button.dart';
import 'package:clippo/core/widgets/clippo_screen_ground.dart';
import 'package:clippo/core/widgets/clippo_screen_title.dart';
import 'package:clippo/core/widgets/clippo_text_field.dart';

/// Entrada · Esqueci a senha, passo 3: a senha nova, com as regras de Criar conta. Ao salvar, a
/// pessoa já entra, e o AuthGate mostra a tela certa.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key, required this.email, required this.oobCode, this.repository});

  final String email;

  /// A autorização do Firebase Auth que o código certo liberou. Vale uma troca de senha.
  final String oobCode;

  /// Nulo = `authRepository` (os testes trocam).
  final AuthRepository? repository;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  /// A senha que já foi trocada. A autorização só vale uma vez: se só o "entrar" falhou, tentar
  /// de novo apenas entra.
  String? _savedPassword;

  final Map<String, String> _fieldErrors = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(_refresh);
    _confirm.addListener(_refresh);
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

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
    final repository = widget.repository ?? authRepository;
    var saved = _savedPassword;
    if (saved == null) {
      final errors = <String, String?>{
        'password': validateNewPassword(_password.text),
        'confirm': validatePasswordConfirmation(_password.text, _confirm.text),
      }..removeWhere((_, error) => error == null);
      setState(() {
        _fieldErrors
          ..clear()
          ..addAll(errors.cast<String, String>());
      });
      if (errors.isNotEmpty) return; // nada vai para o Firebase sem passar na validação
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (saved == null) {
        final password = _password.text;
        await repository.confirmPasswordReset(oobCode: widget.oobCode, newPassword: password);
        saved = _savedPassword = password;
      }
      await repository.signIn(email: widget.email, password: saved);
      // A raiz do app (AuthGate) percebe o login e mostra a tela certa; aqui só fechamos a pilha.
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        if (_savedPassword != null) {
          _error = 'Senha trocada, mas não deu para entrar. ${e.message}';
        } else if (e.field == 'password') {
          _fieldErrors['password'] = e.message;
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
    final saved = _savedPassword != null;
    return ClippoScreenGround(
      footer: ClippoPrimaryButton(
        label: saved ? 'Entrar' : 'Salvar senha',
        enabled: saved || _valid,
        loading: _loading,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (Navigator.of(context).canPop()) ...[
            const ClippoBackButton(),
            const SizedBox(height: ClippoSpace.section),
          ],
          const ClippoScreenTitle(
            line1: 'Senha',
            line2: 'nova.',
            subtitle: 'Salvou, você já entra no Clippo.',
          ),
          const SizedBox(height: ClippoSpace.section),
          ClippoTextField.password(
            label: 'Senha nova',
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
              if (_valid && !_loading) _submit();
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
