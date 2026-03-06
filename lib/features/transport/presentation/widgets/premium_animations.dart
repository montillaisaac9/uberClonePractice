import 'dart:math';
import 'package:flutter/material.dart';

/// A premium radar animation with rotating sweep and concentric rings.
class PremiumRadar extends StatefulWidget {
  final double size;
  final Color color;
  final Widget? centerChild;

  const PremiumRadar({
    super.key,
    this.size = 140,
    this.color = Colors.blue,
    this.centerChild,
  });

  @override
  State<PremiumRadar> createState() => _PremiumRadarState();
}

class _PremiumRadarState extends State<PremiumRadar>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Concentric circles with pulse
          ...List.generate(3, (index) {
            return AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final progress = (_pulseController.value + index / 3) % 1.0;
                return Container(
                  width: widget.size * progress,
                  height: widget.size * progress,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withAlpha((255 * (1 - progress) * 0.3).toInt()),
                      width: 1.5,
                    ),
                  ),
                );
              },
            );
          }),

          // Rotating sweep
          AnimatedBuilder(
            animation: _rotationController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _rotationController.value * 2 * pi,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      center: Alignment.center,
                      startAngle: 0.0,
                      endAngle: pi / 2,
                      colors: [
                        widget.color.withAlpha(0),
                        widget.color.withAlpha(100),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              );
            },
          ),

          // Glowing center
          if (widget.centerChild != null)
            Container(
              width: widget.size * 0.4,
              height: widget.size * 0.4,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withAlpha(150),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: widget.centerChild,
            ),
        ],
      ),
    );
  }
}

/// A sophisticated multi-layer pulse animation.
class PremiumPulse extends StatefulWidget {
  final double size;
  final Color color;
  final Widget child;

  const PremiumPulse({
    super.key,
    this.size = 80,
    this.color = Colors.blue,
    required this.child,
  });

  @override
  State<PremiumPulse> createState() => _PremiumPulseState();
}

class _PremiumPulseState extends State<PremiumPulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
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
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulse rings
          ...List.generate(2, (index) {
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final progress = (_controller.value + index / 2) % 1.0;
                return Container(
                  width: widget.size * (1 + progress),
                  height: widget.size * (1 + progress),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: 0.2 * (1 - progress)),
                  ),
                );
              },
            );
          }),
          // The actual child
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.color.withAlpha(100),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// A loading ring animation with rotating segmented lines.
class LoadingRings extends StatefulWidget {
  final double size;
  final Color color;

  const LoadingRings({
    super.key,
    this.size = 40,
    this.color = Colors.blue,
  });

  @override
  State<LoadingRings> createState() => _LoadingRingsState();
}

class _LoadingRingsState extends State<LoadingRings>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _RingPainter(color: widget.color),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Color color;

  _RingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw partial circles
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      pi * 1.5,
      false,
      paint,
    );
    
    paint.strokeWidth = 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 6),
      pi,
      pi / 2,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
