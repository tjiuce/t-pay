import 'dart:ui';

import 'package:flutter/material.dart';

class AppGradients {
  AppGradients._();

  static const LinearGradient plasma = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xD99C179E),
      Color(0xD9CC4778),
      Color(0xD9F89540),
    ],
  );

  static const LinearGradient viridis = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xD921918C),
      Color(0xD935B779),
      Color(0xD95EC962),
    ],
  );

  static const LinearGradient viridisBar = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [
      Color(0xFF21918C),
      Color(0xFF5EC962),
      Color(0xFFFDE725),
    ],
  );
}

// High-depth frosted glass bubble using heavy BackdropFilter blur,
// translucent layered fills, top specular reflection, and soft outer shadow.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 28,
    this.blurSigma = 28,
    this.tintOpacity = 0.14,
    this.borderColor,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final double tintOpacity;
  final Color? borderColor;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.07),
            blurRadius: 14,
            spreadRadius: -2,
            offset: const Offset(-4, -4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.72),
            blurRadius: 30,
            spreadRadius: 2,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Material(
            color: Colors.transparent,
            child: Stack(
              children: [
                Container(
                  padding: padding,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: gradient ??
                        LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: tintOpacity),
                            Colors.white.withValues(alpha: tintOpacity * 0.38),
                            Colors.white.withValues(alpha: tintOpacity * 0.65),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                    border: Border.all(
                      color: borderColor ?? Colors.white.withValues(alpha: 0.24),
                      width: 1.25,
                    ),
                  ),
                  child: child,
                ),
                // Glossy top-edge bubble highlight
                Positioned(
                  top: 1,
                  left: borderRadius * 0.6,
                  right: borderRadius * 0.6,
                  child: IgnorePointer(
                    child: Container(
                      height: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.42),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Translucent neumorphic glass bubble for buttons, chips, and pills.
class NeoSurface extends StatelessWidget {
  const NeoSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    this.borderRadius = 24,
    this.blurSigma = 20,
    this.selected = false,
    this.gradient,
    this.borderColor,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final bool selected;
  final Gradient? gradient;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final hasGradient = gradient != null;

    final surfaceDecoration = BoxDecoration(
      borderRadius: radius,
      gradient: gradient ??
          (selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.96),
                    Colors.white.withValues(alpha: 0.84),
                  ],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.16),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                )),
      border: Border.all(
        color: borderColor ??
            (selected
                ? Colors.white.withValues(alpha: 0.95)
                : hasGradient
                    ? Colors.white.withValues(alpha: 0.36)
                    : Colors.white.withValues(alpha: 0.22)),
        width: 1.2,
      ),
    );

    final shadows = selected || hasGradient
        ? [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(-3, -3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.72),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ]
        : [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(-4, -4),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.82),
              blurRadius: 18,
              offset: const Offset(4, 8),
            ),
          ];

    final inner = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: Ink(
            decoration: surfaceDecoration,
            child: onTap == null && onLongPress == null
                ? Padding(padding: padding, child: child)
                : InkWell(
                    borderRadius: radius,
                    onTap: onTap,
                    onLongPress: onLongPress,
                    child: Padding(padding: padding, child: child),
                  ),
          ),
        ),
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows,
      ),
      child: inner,
    );
  }
}

class TPayBrandMark extends StatelessWidget {
  const TPayBrandMark({
    super.key,
    this.size = 34,
    this.showSubtitle = false,
  });

  final double size;
  final bool showSubtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.34),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(-2, -2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.7),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              't-pay',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            if (showSubtitle)
              Text(
                'Track before you pay',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
