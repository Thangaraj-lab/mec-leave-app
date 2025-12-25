import 'package:flutter/material.dart';

import '../styles/app_theme.dart';

class AppPanel extends StatelessWidget {
  const AppPanel({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scale = width < 380
        ? 0.7
        : width < 520
            ? 0.85
            : width < 720
                ? 0.95
                : 1.0;
    final effectivePadding = padding * scale;
    return Container(
      decoration: AppTheme.panelDecoration(),
      padding: effectivePadding,
      child: child,
    );
  }
}
