import 'dart:ui';

import 'package:flutter/material.dart';

import '../state/tpay_controller.dart';
import '../widgets/surface_styles.dart';
import 'dashboard_screen.dart';
import 'pay_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final TPayController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (widget.controller.isLoading) {
          return const Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                _AmbientGlassBackdrop(),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TPayBrandMark(size: 54),
                      SizedBox(height: 18),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (widget.controller.errorMessage != null) {
          return Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                const _AmbientGlassBackdrop(),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlassSurface(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const TPayBrandMark(size: 48),
                          const SizedBox(height: 18),
                          Icon(
                            Icons.error_outline_rounded,
                            size: 40,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Could not open local storage',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.controller.errorMessage!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: widget.controller.initialize,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          extendBody: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const _AmbientGlassBackdrop(),
              IndexedStack(
                index: _currentIndex,
                children: [
                  PayScreen(controller: widget.controller),
                  DashboardScreen(controller: widget.controller),
                ],
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(-2, -2),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.8),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.16),
                            Colors.white.withValues(alpha: 0.05),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                          width: 1.2,
                        ),
                      ),
                      child: NavigationBar(
                        height: 66,
                        selectedIndex: _currentIndex,
                        onDestinationSelected: (index) {
                          setState(() => _currentIndex = index);
                        },
                        destinations: const [
                          NavigationDestination(
                            icon: Icon(Icons.bolt_outlined),
                            selectedIcon: Icon(Icons.bolt_rounded),
                            label: 'Pay',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.pie_chart_outline_rounded),
                            selectedIcon: Icon(Icons.pie_chart_rounded),
                            label: 'Dashboard',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Blurred ambient Plasma/Viridis light orbs behind frosted glass bubbles
// so transparency, blur, and depth show clearly on the dark canvas.
class _AmbientGlassBackdrop extends StatelessWidget {
  const _AmbientGlassBackdrop();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: const Color(0xFF050508)),
          Positioned(
            top: -90,
            right: -70,
            child: _GlowOrb(
              size: 310,
              color: const Color(0xFF9C179E).withValues(alpha: 0.26),
            ),
          ),
          Positioned(
            top: 190,
            left: -110,
            child: _GlowOrb(
              size: 290,
              color: const Color(0xFF21918C).withValues(alpha: 0.24),
            ),
          ),
          Positioned(
            bottom: 90,
            right: -80,
            child: _GlowOrb(
              size: 270,
              color: const Color(0xFFF89540).withValues(alpha: 0.16),
            ),
          ),
          Positioned(
            bottom: -90,
            left: 30,
            child: _GlowOrb(
              size: 250,
              color: const Color(0xFF5EC962).withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}
