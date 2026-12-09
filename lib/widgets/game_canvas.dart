import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import '../game/physics_engine.dart';
import '../models/game_models.dart';

/// Renderiza toda la arena de juego en 60 FPS usando coordenadas normalizadas.
class GameCanvas extends StatelessWidget {
  const GameCanvas({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: kArenaWidth / kArenaHeight,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A0E1A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF00F0FF).withValues(alpha: 0.45),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00F0FF).withValues(alpha: 0.14),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CustomPaint(
            painter: _ArenaPainter(controller: controller),
          ),
        ),
      ),
    );
  }
}

class _ArenaPainter extends CustomPainter {
  _ArenaPainter({required this.controller}) : super(repaint: controller);

  final GameController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / kArenaWidth;
    final double scaleY = size.height / kArenaHeight;
    final double elapsed = controller.elapsed;

    Offset toPx(Offset norm) => Offset(norm.dx * scaleX, norm.dy * scaleY);
    Rect rectToPx(Rect norm) => Rect.fromLTRB(
          norm.left * scaleX,
          norm.top * scaleY,
          norm.right * scaleX,
          norm.bottom * scaleY,
        );

    // 1. Grilla de fondo
    _drawGrid(canvas, size);

    // 2. Zonas de gravedad
    for (final zone in controller.level.gravityZones) {
      final center = toPx(zone.center);
      final radius = zone.radius * scaleX;
      final isAttractor = zone.strength > 0;
      final color = isAttractor
          ? const Color(0xFF9D4EDD)
          : const Color(0xFFFF9F1C);

      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.34),
            color.withValues(alpha: 0.03),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);

      final ringPaint = Paint()
        ..color = color.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      final double pulse = (elapsed * 0.6) % 1.0;
      final double ringR = isAttractor
          ? radius * (1.0 - pulse)
          : radius * pulse;
      canvas.drawCircle(center, ringR, ringPaint);
    }

    // 3. Portal de salida
    _drawPortal(
      canvas,
      toPx(controller.level.portalPosition),
      0.044 * scaleX,
      controller.portalOpen,
      elapsed,
    );

    // 4. Muros
    for (final wall in controller.level.walls) {
      final rect = rectToPx(wall.currentRect(elapsed));
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      final isMoving = wall.moveRange != Offset.zero;
      final wallColor = isMoving
          ? const Color(0xFF3A86FF)
          : const Color(0xFF1F2A44);
      final borderColor = isMoving
          ? const Color(0xFF64DFDF)
          : const Color(0xFF4CC9F0);

      canvas.drawRRect(rrect, Paint()..color = wallColor);
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // 5. Láseres
    for (final laser in controller.level.lasers) {
      final p1 = toPx(laser.start);
      final p2 = toPx(laser.end);
      final active = laser.isActive(elapsed);
      final disabled = laser.disabledTimer > 0;

      if (disabled) {
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: 0.25)
            ..strokeWidth = 2,
        );
      } else if (active) {
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = const Color(0xFFFF2E63).withValues(alpha: 0.35)
            ..strokeWidth = 10
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = const Color(0xFFFF2E63)
            ..strokeWidth = 3.2,
        );
      } else {
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = const Color(0xFFFF2E63).withValues(alpha: 0.22)
            ..strokeWidth = 1.5,
        );
      }
      canvas.drawCircle(p1, 4, Paint()..color = Colors.white70);
      canvas.drawCircle(p2, 4, Paint()..color = Colors.white70);
    }

    // 6. Coleccionables
    for (final item in controller.level.collectibles) {
      if (item.collected) continue;
      final pos = toPx(item.position);
      final r = item.radius * scaleX;
      final bob = math.sin(elapsed * 4 + item.position.dx * 10) * 2.5;
      final drawPos = pos.translate(0, bob);

      final Color color;
      switch (item.type) {
        case CollectibleType.dataCore:
          color = const Color(0xFF00F5A0);
        case CollectibleType.extraLife:
          color = const Color(0xFFFF4D6D);
        case CollectibleType.timeBoost:
          color = const Color(0xFFFFD166);
      }

      canvas.drawCircle(
        drawPos,
        r * 1.4,
        Paint()..color = color.withValues(alpha: 0.22),
      );
      canvas.drawCircle(drawPos, r, Paint()..color = color);
      canvas.drawCircle(drawPos, r * 0.45, Paint()..color = Colors.white);
    }

    // 7. Enemigos patrullando
    for (final hazard in controller.level.hazards) {
      final pos = toPx(hazard.currentPosition(elapsed));
      final r = hazard.radius * scaleX;
      final color = hazard.isStunned
          ? const Color(0xFF00F0FF).withValues(alpha: 0.45)
          : const Color(0xFFFF5400);

      canvas.drawCircle(
        pos,
        r * 1.35,
        Paint()..color = color.withValues(alpha: 0.25),
      );
      canvas.drawCircle(pos, r, Paint()..color = color);
      canvas.drawCircle(
        pos,
        r * 0.45,
        Paint()..color = hazard.isStunned ? Colors.cyanAccent : Colors.black,
      );
    }

    // 8. Partículas
    for (final p in controller.particles) {
      canvas.drawCircle(
        toPx(p.position),
        3.2,
        Paint()..color = p.color.withValues(alpha: p.opacity),
      );
    }

    // 9. Estela del jugador
    final trail = controller.trail;
    for (int i = 0; i < trail.length; i++) {
      final double factor = (i + 1) / trail.length;
      canvas.drawCircle(
        toPx(trail[i]),
        controller.player.radius * scaleX * 0.7 * factor,
        Paint()..color = const Color(0xFF00F0FF).withValues(alpha: factor * 0.28),
      );
    }

    // 10. Onda expansiva EMP (cuando está activa)
    final player = controller.player;
    final playerPx = toPx(player.position);
    if (player.isPulseAnimating) {
      final progress = 1.0 - (player.pulseActiveTimer / 0.55);
      final ringRadius = PhysicsEngine.pulseRadius * scaleX * progress;
      canvas.drawCircle(
        playerPx,
        ringRadius,
        Paint()
          ..color = const Color(0xFF00F0FF).withValues(alpha: 1.0 - progress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0,
      );
    }

    // 11. Jugador (Núcleo de energía)
    final double pr = player.radius * scaleX;
    final bool blink = player.isInvulnerable && ((elapsed * 14).floor().isEven);
    final Color coreColor =
        blink ? Colors.white : const Color(0xFF00F0FF);

    if (player.isInvulnerable) {
      canvas.drawCircle(
        playerPx,
        pr * 1.55,
        Paint()
          ..color = const Color(0xFF00F0FF).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    canvas.drawCircle(
      playerPx,
      pr * 1.35,
      Paint()..color = coreColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(playerPx, pr, Paint()..color = coreColor);
    canvas.drawCircle(playerPx, pr * 0.45, Paint()..color = Colors.white);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF14213D).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    const int cols = 8;
    const int rows = 11;
    for (int i = 1; i < cols; i++) {
      final x = (size.width / cols) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (int j = 1; j < rows; j++) {
      final y = (size.height / rows) * j;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _drawPortal(
    Canvas canvas,
    Offset center,
    double radius,
    bool open,
    double elapsed,
  ) {
    final color = open ? const Color(0xFF00F5A0) : const Color(0xFF4A5568);
    canvas.drawCircle(
      center,
      radius * 1.3,
      Paint()..color = color.withValues(alpha: open ? 0.25 : 0.12),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = open ? 3.5 : 2.0,
    );
    if (open) {
      final innerR = radius * (0.45 + 0.2 * math.sin(elapsed * 5));
      canvas.drawCircle(center, innerR, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _ArenaPainter oldDelegate) => true;
}
