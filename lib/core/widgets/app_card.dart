// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.elevation = 0,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 16,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double elevation;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderSide = BorderSide(
      color: borderColor ?? AppTheme.borderColor,
      width: 1,
    );

    return Container(
      margin: margin ?? EdgeInsets.zero,
      child: Card(
        elevation: elevation,
        margin: EdgeInsets.zero,
        color: backgroundColor ?? Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: borderSide,
        ),
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                splashColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                highlightColor: theme.colorScheme.primary.withValues(alpha: 0.03),
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );
  }
}
