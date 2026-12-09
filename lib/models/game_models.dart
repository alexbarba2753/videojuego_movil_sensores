import 'dart:math' as math;
import 'dart:ui';

const double kArenaWidth = 1.0;
const double kArenaHeight = 1.4;

enum GameStatus { ready, playing, paused, won, lost }

enum CollectibleType { dataCore, extraLife, timeBoost }

class PlayerBall {
  PlayerBall({
    required this.position,
    this.velocity = Offset.zero,
    this.radius = 0.032,
    this.lives = 3,
    this.invulnerableTimer = 0.0,
    this.pulseCooldown = 0.0,
    this.pulseActiveTimer = 0.0,
  });

  Offset position;
  Offset velocity;
  final double radius;
  int lives;
  double invulnerableTimer;
  double pulseCooldown;
  double pulseActiveTimer;

  bool get isInvulnerable => invulnerableTimer > 0;
  bool get canPulse => pulseCooldown <= 0;
  bool get isPulseAnimating => pulseActiveTimer > 0;
}

class WallObstacle {
  WallObstacle({
    required this.baseRect,
    this.moveRange = Offset.zero,
    this.moveSpeed = 1.2,
    this.phase = 0.0,
  });

  final Rect baseRect;
  final Offset moveRange;
  final double moveSpeed;
  final double phase;

  Rect currentRect(double elapsed) {
    if (moveRange == Offset.zero) return baseRect;
    final double factor = math.sin(elapsed * moveSpeed + phase);
    return baseRect.shift(moveRange * factor);
  }
}

class LaserObstacle {
  LaserObstacle({
    required this.start,
    required this.end,
    this.cycleDuration = 3.0,
    this.activeRatio = 0.55,
    this.phaseOffset = 0.0,
    this.disabledTimer = 0.0,
  });

  final Offset start;
  final Offset end;
  final double cycleDuration;
  final double activeRatio;
  final double phaseOffset;
  double disabledTimer;

  bool isActive(double elapsed) {
    if (disabledTimer > 0) return false;
    final double t = ((elapsed + phaseOffset) % cycleDuration) / cycleDuration;
    return t < activeRatio;
  }

  LaserObstacle copy() => LaserObstacle(
        start: start,
        end: end,
        cycleDuration: cycleDuration,
        activeRatio: activeRatio,
        phaseOffset: phaseOffset,
        disabledTimer: disabledTimer,
      );
}

class HazardOrb {
  HazardOrb({
    required this.origin,
    this.patrolOffset = Offset.zero,
    this.speed = 1.8,
    this.phase = 0.0,
    this.radius = 0.026,
    this.stunnedTimer = 0.0,
  });

  final Offset origin;
  final Offset patrolOffset;
  final double speed;
  final double phase;
  final double radius;
  double stunnedTimer;

  bool get isStunned => stunnedTimer > 0;

  Offset currentPosition(double elapsed) {
    if (patrolOffset == Offset.zero) return origin;
    return origin + patrolOffset * math.sin(elapsed * speed + phase);
  }

  HazardOrb copy() => HazardOrb(
        origin: origin,
        patrolOffset: patrolOffset,
        speed: speed,
        phase: phase,
        radius: radius,
        stunnedTimer: stunnedTimer,
      );
}

class GravityZone {
  const GravityZone({
    required this.center,
    required this.radius,
    required this.strength,
  });

  final Offset center;
  final double radius;

  /// Positivo = atrae hacia el centro; negativo = repele.
  final double strength;
}

class Collectible {
  Collectible({
    required this.position,
    this.type = CollectibleType.dataCore,
    this.radius = 0.024,
    this.collected = false,
  });

  final Offset position;
  final CollectibleType type;
  final double radius;
  bool collected;

  Collectible copy() => Collectible(
        position: position,
        type: type,
        radius: radius,
        collected: collected,
      );
}

class Particle {
  Particle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.life,
    this.maxLife = 0.5,
  });

  Offset position;
  Offset velocity;
  final Color color;
  double life;
  final double maxLife;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class GameLevel {
  GameLevel({
    required this.number,
    required this.name,
    required this.subtitle,
    required this.spawn,
    required this.portalPosition,
    required this.timeLimit,
    required this.walls,
    required this.lasers,
    required this.hazards,
    required this.gravityZones,
    required this.collectibles,
    this.isEndless = false,
  });

  final int number;
  final String name;
  final String subtitle;
  final Offset spawn;
  final Offset portalPosition;
  final double timeLimit;
  final List<WallObstacle> walls;
  final List<LaserObstacle> lasers;
  final List<HazardOrb> hazards;
  final List<GravityZone> gravityZones;
  final List<Collectible> collectibles;
  final bool isEndless;

  GameLevel clone() => GameLevel(
        number: number,
        name: name,
        subtitle: subtitle,
        spawn: spawn,
        portalPosition: portalPosition,
        timeLimit: timeLimit,
        walls: walls,
        lasers: lasers.map((l) => l.copy()).toList(),
        hazards: hazards.map((h) => h.copy()).toList(),
        gravityZones: gravityZones,
        collectibles: collectibles.map((c) => c.copy()).toList(),
        isEndless: isEndless,
      );
}
