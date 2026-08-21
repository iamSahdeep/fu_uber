import 'package:flutter/material.dart';

class AppAnimations {
  static const Duration fast   = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow   = Duration(milliseconds: 500);
  static const Duration xslow  = Duration(milliseconds: 800);

  static const Curve entrance = Curves.easeOutCubic;
  static const Curve exit     = Curves.easeInCubic;
  static const Curve spring   = Curves.elasticOut;
  static const Curve bounce   = Curves.bounceOut;
  static const Curve smooth   = Curves.easeInOutCubic;

  static Route<T> slideUp<T>(Widget page) => PageRouteBuilder<T>(
    pageBuilder: (_, a, __) => page,
    transitionsBuilder: (_, a, __, child) => SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(parent: a, curve: entrance)),
      child: child,
    ),
    transitionDuration: normal,
  );

  static Route<T> slideLeft<T>(Widget page) => PageRouteBuilder<T>(
    pageBuilder: (_, a, __) => page,
    transitionsBuilder: (_, a, __, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero)
          .animate(CurvedAnimation(parent: a, curve: entrance)),
      child: child,
    ),
    transitionDuration: normal,
  );

  static Route<T> fade<T>(Widget page) => PageRouteBuilder<T>(
    pageBuilder: (_, a, __) => page,
    transitionsBuilder: (_, a, __, child) =>
        FadeTransition(opacity: a, child: child),
    transitionDuration: normal,
  );

  static Route<T> scaleUp<T>(Widget page) => PageRouteBuilder<T>(
    pageBuilder: (_, a, __) => page,
    transitionsBuilder: (_, a, __, child) => ScaleTransition(
      scale: Tween(begin: 0.92, end: 1.0)
          .animate(CurvedAnimation(parent: a, curve: entrance)),
      child: FadeTransition(opacity: a, child: child),
    ),
    transitionDuration: normal,
  );
}
