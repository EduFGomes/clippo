import 'package:flutter/material.dart';

import 'package:clippo/core/theme/clippo_tokens.dart';

/// Troca de tela deslizando para o lado: a nova entra pela direita e a atual recua um pouco para
/// a esquerda; voltar faz o inverso (docs/design.md › 3.5 Movimento). Usada na entrada.
///
/// `Navigator.of(context).push(ClippoSlideRoute<void>(builder: (_) => const SignInScreen()))`
class ClippoSlideRoute<T> extends PageRoute<T> {
  ClippoSlideRoute({required this.builder, super.settings});

  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  /// Com "reduzir movimento", troca direto.
  @override
  Duration get transitionDuration {
    final context = navigator?.context;
    return context != null && ClippoMotion.reduced(context) ? Duration.zero : ClippoMotion.pageSlide;
  }

  /// A curva vale para as duas telas: a de baixo recebe esta mesma animação como secundária.
  /// Na volta ela é espelhada, para também sair rápido e assentar devagar.
  @override
  Animation<double> createAnimation() => CurvedAnimation(
        parent: super.createAnimation(),
        curve: ClippoMotion.standard,
        reverseCurve: ClippoMotion.standard.flipped,
      );

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return Semantics(scopesRoute: true, explicitChildNodes: true, child: builder(context));
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _recede(
      secondaryAnimation,
      SlideTransition(
        position: animation.drive(Tween(begin: const Offset(1, 0), end: Offset.zero)),
        child: child,
      ),
    );
  }

  /// O recuo da tela de baixo quando ela é de outro tipo de rota (a Boas-vindas é a `home` do app).
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _recedeBelow;

  static Widget? _recedeBelow(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) =>
      child == null ? null : _recede(secondaryAnimation, child);

  static Widget _recede(Animation<double> secondaryAnimation, Widget child) => SlideTransition(
        position: secondaryAnimation.drive(
          Tween(begin: Offset.zero, end: const Offset(-ClippoMotion.pageSlideRecede, 0)),
        ),
        child: child,
      );
}
