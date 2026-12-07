import 'package:flutter/material.dart';

import '../../presentation/auth/auth_page.dart';

class AppPageBackground extends StatelessWidget {
  const AppPageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: CustomPaint(painter: SmoothAuthBackgroundPainter()),
        ),
        child,
      ],
    );
  }
}
