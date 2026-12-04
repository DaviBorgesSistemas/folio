import 'package:flutter/material.dart';

const _transitionDuration = Duration(milliseconds: 220);
const _slideDistance = 14.0;

Widget _fadeAndSlideIn(Animation<double> animation, Widget child) {
  final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
  return AnimatedBuilder(
    animation: curved,
    child: child,
    builder: (_, child) => Opacity(
      opacity: curved.value,
      child: Transform.translate(
        offset: Offset(_slideDistance * (1 - curved.value), 0),
        child: child,
      ),
    ),
  );
}

class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute(Widget page, {String? name})
    : super(
        settings: RouteSettings(name: name),
        transitionDuration: _transitionDuration,
        reverseTransitionDuration: _transitionDuration,
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) =>
            _fadeAndSlideIn(animation, child),
      );
}

class FadePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _fadeAndSlideIn(animation, child);
}

const fadePageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: FadePageTransitionsBuilder(),
    TargetPlatform.iOS: FadePageTransitionsBuilder(),
    TargetPlatform.windows: FadePageTransitionsBuilder(),
    TargetPlatform.macOS: FadePageTransitionsBuilder(),
    TargetPlatform.linux: FadePageTransitionsBuilder(),
  },
);
