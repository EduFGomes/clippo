import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clippo/core/theme/clippo_tokens.dart';
import 'package:clippo/core/widgets/clippo_back_button.dart';
import 'package:clippo/core/widgets/clippo_pressable.dart';
import 'package:clippo/features/onboarding/screens/how_it_works_screen.dart';
import 'package:clippo/features/onboarding/screens/sign_in_screen.dart';
import 'package:clippo/features/onboarding/screens/sign_up_screen.dart';
import 'package:clippo/features/onboarding/screens/welcome_screen.dart';

// A troca entre as telas de entrada: a nova desliza da direita e a atual recua um pouco para a
// esquerda (docs/design.md › 3.5 Movimento). As telas abrem sem Firebase.
const double _width = 412;

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(_width, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: clippoTheme(Brightness.light), home: home));
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pump(); // primeiro quadro da troca
}

/// O círculo do voltar (o ClippoBackButton ocupa a linha inteira; só o círculo é tocável).
final Finder _back = find.descendant(of: find.byType(ClippoBackButton), matching: find.byType(ClippoPressable));

double _left(WidgetTester tester, Type screen) => tester.getTopLeft(find.byType(screen)).dx;

void main() {
  final paths = <({Widget from, String tap, Type to})>[
    (from: const WelcomeScreen(), tap: 'Começar', to: HowItWorksScreen),
    (from: const WelcomeScreen(), tap: 'Já tenho conta', to: SignInScreen),
    (from: const HowItWorksScreen(), tap: 'Criar conta', to: SignUpScreen),
    (from: const HowItWorksScreen(), tap: 'Já tenho conta', to: SignInScreen),
    (from: const SignInScreen(), tap: 'Ainda não tem conta? Criar conta', to: SignUpScreen),
    (from: const SignUpScreen(), tap: 'Já tem conta? Entrar', to: SignInScreen),
  ];

  for (final path in paths) {
    testWidgets('${path.from.runtimeType} › "${path.tap}" desliza a tela nova da direita', (tester) async {
      await _open(tester, path.from);
      await _tap(tester, path.tap);
      // O Flutter não mostra o primeiro quadro de uma rota nova; o segundo já conta.
      await tester.pump(const Duration(milliseconds: 1));
      expect(_left(tester, path.to), greaterThan(_width * 0.9)); // começa fora, à direita

      await tester.pump(const Duration(milliseconds: 60));
      expect(_left(tester, path.to), inExclusiveRange(0, _width));
      final leaving = _left(tester, path.from.runtimeType);
      expect(leaving, inExclusiveRange(-_width / 2, 0)); // a atual recua menos do que a nova anda

      await tester.pumpAndSettle();
      expect(_left(tester, path.to), 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('voltar desliza a tela para a direita e traz a anterior de volta', (tester) async {
    await _open(tester, const WelcomeScreen());
    await _tap(tester, 'Começar');
    await tester.pumpAndSettle();

    await tester.tap(_back);
    await tester.pump(); // o maybePop é assíncrono: a volta começa no quadro seguinte
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_left(tester, HowItWorksScreen), inExclusiveRange(0, _width));
    expect(_left(tester, WelcomeScreen), inExclusiveRange(-_width / 2, 0));

    await tester.pumpAndSettle();
    expect(find.byType(HowItWorksScreen), findsNothing);
    expect(_left(tester, WelcomeScreen), 0);
  });

  testWidgets('com "reduzir movimento", a tela troca direto', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester, const WelcomeScreen());
    await _tap(tester, 'Começar');
    expect(_left(tester, HowItWorksScreen), 0);

    await tester.pumpAndSettle();
    await tester.tap(_back);
    for (var i = 0; i < 3; i++) {
      await tester.pump(); // só quadros, sem passar tempo
    }
    expect(find.byType(HowItWorksScreen), findsNothing);
  });
}
