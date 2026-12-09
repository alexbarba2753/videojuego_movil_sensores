import 'dart:math' as math;
import 'dart:ui';

import '../models/game_models.dart';

class StepEvents {
  bool collectedCore = false;
  bool collectedExtraLife = false;
  bool collectedTimeBoost = false;
  bool tookDamage = false;
  bool bouncedWall = false;
  bool reachedPortal = false;
  final List<Offset> burstPositions = [];
}

/// Motor de física 2D independiente de la UI para movimiento por inclinación,
/// colisiones, zonas de gravedad y onda expansiva EMP.
class PhysicsEngine {
  static const double accelFactor = 2.6;
  static const double damping = 2.8;
  static const double maxSpeed = 1.05;
  static const double wallRestitution = 0.45;
  static const double pulseRadius = 0.28;
  static const double pulseCooldownSeconds = 6.0;

  StepEvents step({
    required PlayerBall player,
    required GameLevel level,
    required double tiltX,
    required double tiltY,
    required double dt,
    required double elapsed,
    required bool portalOpen,
  }) {
    final events = StepEvents();
    final double clampedDt = dt.clamp(0.0, 0.05);

    // Actualizar temporizadores del jugador
    if (player.invulnerableTimer > 0) {
      player.invulnerableTimer = math.max(0, player.invulnerableTimer - clampedDt);
    }
    if (player.pulseCooldown > 0) {
      player.pulseCooldown = math.max(0, player.pulseCooldown - clampedDt);
    }
    if (player.pulseActiveTimer > 0) {
      player.pulseActiveTimer = math.max(0, player.pulseActiveTimer - clampedDt);
    }

    // Actualizar temporizadores de peligros
    for (final laser in level.lasers) {
      if (laser.disabledTimer > 0) {
        laser.disabledTimer = math.max(0, laser.disabledTimer - clampedDt);
      }
    }
    for (final hazard in level.hazards) {
      if (hazard.stunnedTimer > 0) {
        hazard.stunnedTimer = math.max(0, hazard.stunnedTimer - clampedDt);
      }
    }

    // 1. Aceleración por inclinación del sensor
    Offset accel = Offset(tiltX * accelFactor, tiltY * accelFactor);

    // 2. Zonas de gravedad (atracción/repulsión)
    for (final zone in level.gravityZones) {
      final Offset delta = zone.center - player.position;
      final double dist = delta.distance;
      if (dist > 0.005 && dist < zone.radius) {
        final double falloff = 1.0 - (dist / zone.radius);
        final Offset dir = delta / dist;
        accel += dir * (zone.strength * falloff);
      }
    }

    // 3. Integración de velocidad con amortiguamiento y límite de velocidad
    player.velocity += accel * clampedDt;
    final double frictionFactor = math.exp(-damping * clampedDt);
    player.velocity = player.velocity * frictionFactor;

    final double speed = player.velocity.distance;
    if (speed > maxSpeed) {
      player.velocity = (player.velocity / speed) * maxSpeed;
    }

    player.position += player.velocity * clampedDt;

    // 4. Colisión con bordes de la arena
    _resolveArenaBounds(player, events);

    // 5. Colisión círculo-rectángulo con muros
    for (final wall in level.walls) {
      final Rect rect = wall.currentRect(elapsed);
      if (_resolveCircleRect(player, rect)) {
        events.bouncedWall = true;
      }
    }

    // 6. Recolección de ítems
    for (final item in level.collectibles) {
      if (item.collected) continue;
      final double dist = (player.position - item.position).distance;
      if (dist <= player.radius + item.radius) {
        item.collected = true;
        events.burstPositions.add(item.position);
        switch (item.type) {
          case CollectibleType.dataCore:
            events.collectedCore = true;
          case CollectibleType.extraLife:
            events.collectedExtraLife = true;
          case CollectibleType.timeBoost:
            events.collectedTimeBoost = true;
        }
      }
    }

    // 7. Daño por láseres y enemigos (si no es invulnerable)
    if (!player.isInvulnerable) {
      bool hit = false;
      for (final laser in level.lasers) {
        if (!laser.isActive(elapsed)) continue;
        if (_distancePointToSegment(player.position, laser.start, laser.end) <=
            player.radius + 0.008) {
          hit = true;
          break;
        }
      }

      if (!hit) {
        for (final hazard in level.hazards) {
          if (hazard.isStunned) continue;
          final Offset hPos = hazard.currentPosition(elapsed);
          if ((player.position - hPos).distance <=
              player.radius + hazard.radius) {
            hit = true;
            break;
          }
        }
      }

      if (hit) {
        player.lives = math.max(0, player.lives - 1);
        player.invulnerableTimer = 1.6;
        player.velocity = -player.velocity * 0.6;
        events.tookDamage = true;
        events.burstPositions.add(player.position);
      }
    }

    // 8. Portal de salida
    if (portalOpen) {
      final double portalDist = (player.position - level.portalPosition).distance;
      if (portalDist <= player.radius + 0.042) {
        events.reachedPortal = true;
      }
    }

    return events;
  }

  /// Activa la onda expansiva EMP (por giroscopio) si no está en cooldown.
  bool triggerPulseShield(PlayerBall player, GameLevel level, double elapsed) {
    if (!player.canPulse) return false;
    player.pulseCooldown = pulseCooldownSeconds;
    player.pulseActiveTimer = 0.55;
    player.invulnerableTimer = math.max(player.invulnerableTimer, 1.8);

    // Aturde enemigos cercanos y desactiva láseres dentro del radio
    for (final hazard in level.hazards) {
      final Offset hPos = hazard.currentPosition(elapsed);
      if ((hPos - player.position).distance <= pulseRadius) {
        hazard.stunnedTimer = 3.2;
      }
    }
    for (final laser in level.lasers) {
      if (_distancePointToSegment(player.position, laser.start, laser.end) <=
          pulseRadius) {
        laser.disabledTimer = 2.8;
      }
    }
    return true;
  }

  void _resolveArenaBounds(PlayerBall player, StepEvents events) {
    final double r = player.radius;
    double x = player.position.dx;
    double y = player.position.dy;
    double vx = player.velocity.dx;
    double vy = player.velocity.dy;

    if (x < r) {
      x = r;
      if (vx < 0) {
        vx = -vx * wallRestitution;
        events.bouncedWall = true;
      }
    } else if (x > kArenaWidth - r) {
      x = kArenaWidth - r;
      if (vx > 0) {
        vx = -vx * wallRestitution;
        events.bouncedWall = true;
      }
    }

    if (y < r) {
      y = r;
      if (vy < 0) {
        vy = -vy * wallRestitution;
        events.bouncedWall = true;
      }
    } else if (y > kArenaHeight - r) {
      y = kArenaHeight - r;
      if (vy > 0) {
        vy = -vy * wallRestitution;
        events.bouncedWall = true;
      }
    }

    player.position = Offset(x, y);
    player.velocity = Offset(vx, vy);
  }

  bool _resolveCircleRect(PlayerBall player, Rect rect) {
    final double closestX = player.position.dx.clamp(rect.left, rect.right);
    final double closestY = player.position.dy.clamp(rect.top, rect.bottom);
    final Offset closest = Offset(closestX, closestY);
    final Offset delta = player.position - closest;
    final double dist = delta.distance;

    if (dist >= player.radius) return false;

    Offset normal;
    if (dist > 0.0001) {
      normal = delta / dist;
    } else {
      normal = const Offset(0, -1);
    }

    final double penetration = player.radius - dist;
    player.position += normal * penetration;

    final double velAlongNormal =
        player.velocity.dx * normal.dx + player.velocity.dy * normal.dy;
    if (velAlongNormal < 0) {
      player.velocity -= normal * ((1 + wallRestitution) * velAlongNormal);
    }
    return true;
  }

  double _distancePointToSegment(Offset p, Offset a, Offset b) {
    final Offset ab = b - a;
    final double lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq == 0) return (p - a).distance;
    final double t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
        .clamp(0.0, 1.0);
    final Offset projection = a + ab * t;
    return (p - projection).distance;
  }
}
