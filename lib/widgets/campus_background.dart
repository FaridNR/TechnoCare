import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable background wrapper displaying Universitas Mulia campus silhouette.
/// Uses soft opacity (0.16) to satisfy WCAG AA contrast standards while keeping
/// the biophilic campus atmosphere consistent across all student and admin views.
class CampusBackground extends StatelessWidget {
  final Widget child;
  final double opacity;
  final Color? backgroundColor;

  const CampusBackground({
    super.key,
    required this.child,
    this.opacity = 0.16,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor ?? AppTheme.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: opacity,
              child: Image.asset(
                'assets/images/kampus-unversitas-mulia-scaled.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
