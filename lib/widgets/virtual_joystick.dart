import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Joystick virtual semi-transparente para control táctil o en navegador.
class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({
    super.key,
    required this.onChanged,
    this.size = 110,
  });

  final void Function(double dx, double dy) onChanged;
  final double size;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  Offset _knobOffset = Offset.zero;

  double get _maxRadius => (widget.size / 2) - 18;

  void _updatePosition(Offset localPosition) {
    final center = Offset(widget.size / 2, widget.size / 2);
    Offset delta = localPosition - center;
    final double dist = delta.distance;
    if (dist > _maxRadius) {
      delta = (delta / dist) * _maxRadius;
    }
    setState(() => _knobOffset = delta);
    widget.onChanged(
      (delta.dx / _maxRadius).clamp(-1.0, 1.0),
      (delta.dy / _maxRadius).clamp(-1.0, 1.0),
    );
  }

  void _resetPosition() {
    setState(() => _knobOffset = Offset.zero);
    widget.onChanged(0.0, 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) => _updatePosition(details.localPosition),
      onPanUpdate: (details) => _updatePosition(details.localPosition),
      onPanEnd: (_) => _resetPosition(),
      onPanCancel: _resetPosition,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _JoystickPainter(
            knobOffset: _knobOffset,
            knobRadius: math.max(14, widget.size * 0.18),
          ),
        ),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  const _JoystickPainter({
    required this.knobOffset,
    required this.knobRadius,
  });

  final Offset knobOffset;
  final double knobRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 2;

    // Base semi-transparente
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()..color = const Color(0xFF0D1324).withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = const Color(0xFF00F0FF).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Perilla móvil
    final knobCenter = center + knobOffset;
    canvas.drawCircle(
      knobCenter,
      knobRadius,
      Paint()..color = const Color(0xFF00F0FF).withValues(alpha: 0.75),
    );
    canvas.drawCircle(
      knobCenter,
      knobRadius * 0.5,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _JoystickPainter oldDelegate) =>
      oldDelegate.knobOffset != knobOffset;
}
