import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class Carte extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? fond;
  final Color? bordure;
  final VoidCallback? onTap;

  const Carte({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.fond,
    this.bordure,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final contenu = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: fond ?? AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bordure ?? AppColors.border),
      ),
      child: child,
    );

    if (onTap == null) return contenu;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: contenu,
    );
  }
}
