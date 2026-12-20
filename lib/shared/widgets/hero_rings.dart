import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// The website hero's 3D scene, recreated natively: two interlocking
/// rings (lavender + sage) floating and slowly turning in perspective
/// around a cream core, with a tan spark. Pure transform + painter —
/// no heavy 3D package, and it stops when animations are disabled.
class HeroRings extends StatefulWidget {
  const HeroRings({super.key, this.size = 220, this.labels = false});
  final double size;
  final bool labels;

  @override
  State<HeroRings> createState() => _HeroRingsState();
}

class _HeroRingsState extends State<HeroRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value * math.pi * 2;
          final floatY = math.sin(t) * widget.size * 0.035;
          return Transform.translate(
            offset: Offset(0, floatY),
            child: Stack(alignment: Alignment.center, children: [
              // Soft ground shadow that breathes with the float.
              Positioned(
                bottom: widget.size * 0.04,
                child: Container(
                  width: widget.size * (0.52 - math.sin(t) * 0.03),
                  height: widget.size * 0.07,
                  decoration: BoxDecoration(
                    color: Pal.purple.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              // Cream core.
              Container(
                width: widget.size * 0.20,
                height: widget.size * 0.20,
                decoration: const BoxDecoration(
                  color: Color(0xFFF6F3EE),
                  shape: BoxShape.circle,
                ),
              ),
              _ring(
                angle: t,
                tiltX: 0.55 + math.sin(t * 0.7) * 0.22,
                tiltZ: 0.58,
                color: const Color(0xFFA78BCA), // website lavender
              ),
              _ring(
                angle: -t * 0.82,
                tiltX: -0.45 + math.cos(t * 0.6) * 0.25,
                tiltZ: -0.62,
                color: const Color(0xFF86B06C), // website sage
              ),
              if (widget.labels) ...[
                _label('YOUR SKILLS', Offset(-widget.size * .34, -widget.size * .30 + math.sin(t * 1.1) * 5)),
                _label('YOUR PEOPLE', Offset(widget.size * .34, -widget.size * .12 + math.cos(t) * 5)),
                _label('YOUR NEXT CHAPTER', Offset(0, widget.size * .40 + math.sin(t * .9 + 1) * 5)),
              ],
              // Tan spark orbiting the rings.
              Transform.translate(
                offset: Offset(
                  math.cos(t * 1.3) * widget.size * 0.40,
                  math.sin(t * 1.3) * widget.size * 0.30,
                ),
                child: Container(
                  width: widget.size * 0.055,
                  height: widget.size * 0.055,
                  decoration: const BoxDecoration(
                    gradient: Pal.goldGradient,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }

  Widget _label(String text, Offset offset) => Transform.translate(
        offset: offset,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .88),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Pal.olive.withValues(alpha: .45)),
          ),
          child: Text(text,
              style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  color: Pal.tealDeep)),
        ),
      );

  Widget _ring({
    required double angle,
    required double tiltX,
    required double tiltZ,
    required Color color,
  }) {
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0016) // perspective
      ..rotateZ(tiltZ)
      ..rotateX(tiltX)
      ..rotateY(angle);
    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: Container(
        width: widget.size * 0.78,
        height: widget.size * 0.78,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: widget.size * 0.062),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .45),
              blurRadius: widget.size * 0.06,
              offset: Offset(0, widget.size * 0.03),
            ),
          ],
        ),
      ),
    );
  }
}
