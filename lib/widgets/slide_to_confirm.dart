import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A deliberate slide-to-confirm control with a recessed neumorphic track
/// that snaps back if released early, preventing accidental deletion.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.confirmedLabel = 'Deleting...',
    this.height = 56,
    this.confirmThreshold = 0.9,
  });

  final String label;
  final String confirmedLabel;
  final VoidCallback onConfirmed;
  final double height;
  final double confirmThreshold;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  Animation<double>? _resetAnimation;
  double _progress = 0.0;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_resetAnimation != null) {
          setState(() => _progress = _resetAnimation!.value);
        }
      });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _animateBackToZero() {
    _resetAnimation = Tween<double>(begin: _progress, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.easeOutCubic),
    );
    _resetController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final danger = theme.colorScheme.error;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final thumbSize = widget.height - 8;
        final maxTravel =
            (totalWidth - thumbSize - 8).clamp(1.0, double.infinity);
        final thumbOffset = 4 + (_progress * maxTravel);

        return Semantics(
          slider: true,
          label: widget.label,
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: const Color(0xFF0C0C10),
              borderRadius: BorderRadius.circular(widget.height / 2),
              border: Border.all(
                color: danger.withValues(alpha: 0.4),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.85),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(-2, -2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: (thumbOffset + thumbSize + 4).clamp(0, totalWidth),
                  child: Container(
                    decoration: BoxDecoration(
                      color: danger.withValues(alpha: 0.25 + (_progress * 0.55)),
                      borderRadius: BorderRadius.circular(widget.height / 2),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: thumbSize + 12),
                    child: Opacity(
                      opacity: _confirmed
                          ? 1.0
                          : (1.0 - (_progress * 1.4)).clamp(0.0, 1.0),
                      child: Text(
                        _confirmed ? widget.confirmedLabel : widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _confirmed ? Colors.white : danger,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: thumbOffset,
                  child: GestureDetector(
                    onHorizontalDragUpdate: _confirmed
                        ? null
                        : (details) {
                            _resetController.stop();
                            setState(() {
                              _progress =
                                  (_progress + details.delta.dx / maxTravel)
                                      .clamp(0.0, 1.0);
                            });
                          },
                    onHorizontalDragEnd: _confirmed
                        ? null
                        : (_) {
                            if (_progress >= widget.confirmThreshold) {
                              HapticFeedback.heavyImpact();
                              setState(() {
                                _progress = 1.0;
                                _confirmed = true;
                              });
                              widget.onConfirmed();
                            } else {
                              _animateBackToZero();
                            }
                          },
                    child: Container(
                      width: thumbSize,
                      height: thumbSize,
                      decoration: BoxDecoration(
                        color: danger,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: danger.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        _confirmed
                            ? Icons.check_rounded
                            : Icons.keyboard_double_arrow_right_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
