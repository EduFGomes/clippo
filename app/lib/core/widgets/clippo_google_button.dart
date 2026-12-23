import 'package:flutter/material.dart';

import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/widgets/clippo_pressable.dart';

/// "Continuar com Google", abaixo do botão primário em Entrar e Criar conta.
///
/// As cores e o "G" são do Google e não seguem a paleta do Clippo: as regras de marca dele não
/// deixam mudar a cor nem esticar o logo (docs/design.md › Componentes).
class ClippoGoogleButton extends StatelessWidget {
  const ClippoGoogleButton({super.key, required this.onPressed, this.loading = false});

  static const String label = 'Continuar com Google';

  final VoidCallback? onPressed;

  /// Mostra que está trabalhando e ignora novos toques.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = ClippoGoogleColors.of(context);
    final onTap = loading ? null : onPressed;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: ClippoPressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: ClippoSize.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: ClippoSpace.spaceL, vertical: ClippoSpace.spaceM),
          decoration: BoxDecoration(
            color: colors.fill,
            borderRadius: BorderRadius.circular(ClippoRadius.radiusPill),
            border: Border.all(color: colors.border, width: ClippoSize.border),
          ),
          alignment: Alignment.center,
          child: loading
              ? SizedBox.square(
                  dimension: ClippoSize.spinner,
                  child: CircularProgressIndicator(strokeWidth: ClippoSize.border, color: colors.text),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/google-g.png',
                      width: ClippoSize.icon,
                      height: ClippoSize.icon,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                    const SizedBox(width: ClippoSpace.spaceM),
                    Flexible(
                      child: Text(label, style: ClippoText.button.copyWith(color: colors.text)),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
