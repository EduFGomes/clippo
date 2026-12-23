import 'package:flutter/services.dart';

/// Não deixa espaço entrar no campo onde a pessoa escolhe o @: nem digitado, nem colado, nem o
/// que o teclado põe sozinho ao completar uma palavra. O cursor fica onde estava.
///
/// Só evita o erro na digitação; quem recusa espaço de verdade é `validateUsername` (e o servidor).
/// Não usar na busca de Amigos: lá também se procura por nome de pessoa.
class UsernameInputFormatter extends TextInputFormatter {
  const UsernameInputFormatter();

  static final _noSpaces = FilteringTextInputFormatter.deny(RegExp(r'\s'));

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      _noSpaces.formatEditUpdate(oldValue, newValue);
}
