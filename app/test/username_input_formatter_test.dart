import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clippo/core/format/username_input_formatter.dart';

TextEditingValue _type(TextEditingValue before, TextEditingValue after) =>
    const UsernameInputFormatter().formatEditUpdate(before, after);

TextEditingValue _value(String text, {int? cursor, TextRange composing = TextRange.empty}) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
      composing: composing,
    );

void main() {
  test('o espaço digitado no fim não entra', () {
    expect(_type(_value('rafa'), _value('rafa ')), _value('rafa'));
  });

  test('o espaço digitado no meio não entra e o cursor fica onde estava', () {
    expect(_type(_value('rafacosta', cursor: 4), _value('rafa costa', cursor: 5)), _value('rafacosta', cursor: 4));
  });

  test('colar tira espaço, tab, quebra de linha e espaço especial', () {
    expect(_type(_value(''), _value(' rafa\u00A0costa\t10\n')).text, 'rafacosta10');
  });

  test('o espaço que o teclado põe ao completar a palavra não entra', () {
    final typing = _value('raf', composing: const TextRange(start: 0, end: 3));
    expect(_type(typing, _value('rafael ')), _value('rafael'));
  });

  test('sem espaço, não mexe em nada (nem nas maiúsculas, nem no que o teclado está compondo)', () {
    final typing = _value('Rafa', composing: const TextRange(start: 0, end: 4));
    expect(_type(_value('Raf'), typing), typing);
  });
}
