import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:clippo/core/theme/clippo_tokens.dart';

/// Código que chega por e-mail, um número por caixa. Use quando a pessoa copia um código curto
/// para o app. Por baixo é um campo de texto só: aceita colar, com ou sem espaços e texto em volta.
class ClippoCodeField extends StatefulWidget {
  const ClippoCodeField({
    super.key,
    required this.controller,
    required this.length,
    this.focusNode,
    this.autofocus = false,
    this.onChanged,
    this.onCompleted,
    this.errorText,
  });

  final TextEditingController controller;

  /// Quantos números o código tem.
  final int length;
  final FocusNode? focusNode;
  final bool autofocus;

  final ValueChanged<String>? onChanged;

  /// Chamado quando o último número entra (digitado ou colado).
  final ValueChanged<String>? onCompleted;

  /// Mensagem embaixo das caixas. Também liga a borda de erro.
  final String? errorText;

  @override
  State<ClippoCodeField> createState() => _ClippoCodeFieldState();
}

class _ClippoCodeFieldState extends State<ClippoCodeField> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  void _changed(String code) {
    widget.onChanged?.call(code);
    if (code.length == widget.length) widget.onCompleted?.call(code);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ClippoColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            ExcludeSemantics(
              child: ListenableBuilder(
                listenable: Listenable.merge([widget.controller, _focus]),
                builder: (context, _) => _boxes(context, colors),
              ),
            ),
            // O campo de verdade cobre as caixas, com o texto invisível: teclado, colar e leitor de
            // tela funcionam como em qualquer campo.
            Positioned.fill(
              child: TextSelectionTheme(
                data: const TextSelectionThemeData(
                  selectionColor: Colors.transparent,
                  selectionHandleColor: Colors.transparent,
                ),
                child: MergeSemantics(
                  child: Semantics(
                    label: 'Código de ${widget.length} números',
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      expands: true,
                      maxLines: null,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [CodeInputFormatter(widget.length)],
                      onChanged: _changed,
                      showCursor: false,
                      style: ClippoText.titleS.copyWith(color: Colors.transparent),
                      decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: ClippoSpace.spaceS),
            child: Semantics(
              liveRegion: true,
              child: Text(widget.errorText!, style: ClippoText.label.copyWith(color: colors.error)),
            ),
          ),
      ],
    );
  }

  Widget _boxes(BuildContext context, ClippoColors colors) {
    final code = widget.controller.text;
    final error = widget.errorText != null;
    final duration = ClippoMotion.reduced(context) ? Duration.zero : ClippoMotion.focus;
    return Row(
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) const SizedBox(width: ClippoSpace.spaceS),
          Expanded(
            child: AnimatedContainer(
              duration: duration,
              curve: ClippoMotion.standard,
              constraints: const BoxConstraints(minHeight: ClippoSize.buttonHeight),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(ClippoRadius.radiusField),
                border: Border.all(
                  color: error
                      ? colors.error
                      : _focus.hasFocus && i == code.length.clamp(0, widget.length - 1)
                          ? colors.accent
                          : colors.surface,
                  width: ClippoSize.border,
                ),
              ),
              child: Text(
                i < code.length ? code[i] : '',
                style: ClippoText.titleS.copyWith(color: colors.text, fontFeatures: ClippoText.tabular),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Fica só com os números, até [length]. Colar um código por cima do que já estava digitado troca
/// pelo colado; um número a mais digitado no fim é ignorado.
class CodeInputFormatter extends TextInputFormatter {
  const CodeInputFormatter(this.length);

  final int length;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > length) {
      final pasted = newValue.text.length - oldValue.text.length > 1;
      digits = pasted ? digits.substring(digits.length - length) : oldValue.text;
    }
    return TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: digits.length));
  }
}
