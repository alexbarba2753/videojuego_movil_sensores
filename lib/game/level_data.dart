import 'dart:math' as math;
import 'dart:ui';

import '../models/game_models.dart';

/// Define los 5 niveles progresivos y el generador del Modo Infinito.
class LevelData {
  static int get totalCampaignLevels => 5;

  static GameLevel getLevel(int levelNumber) {
    switch (levelNumber) {
      case 1:
        return _level1();
      case 2:
        return _level2();
      case 3:
        return _level3();
      case 4:
        return _level4();
      case 5:
        return _level5();
      default:
        return generateEndlessWave(1);
    }
  }

  static GameLevel _level1() {
    return GameLevel(
      number: 1,
      name: 'Iniciación',
      subtitle: 'Inclina para recoger los 3 Data Cores y entra al portal',
      spawn: const Offset(0.5, 1.24),
      portalPosition: const Offset(0.5, 0.14),
      timeLimit: 45,
      walls: [
        WallObstacle(baseRect: const Rect.fromLTWH(0.0, 0.92, 0.62, 0.045)),
        WallObstacle(baseRect: const Rect.fromLTWH(0.38, 0.62, 0.62, 0.045)),
        WallObstacle(baseRect: const Rect.fromLTWH(0.0, 0.34, 0.62, 0.045)),
      ],
      lasers: [],
      hazards: [],
      gravityZones: [],
      collectibles: [
        Collectible(position: const Offset(0.2, 1.1)),
        Collectible(position: const Offset(0.8, 0.78)),
        Collectible(position: const Offset(0.2, 0.48)),
      ],
    );
  }

  static GameLevel _level2() {
    return GameLevel(
      number: 2,
      name: 'Barreras Activas',
      subtitle: 'Esquiva los láseres intermitentes y muros móviles',
      spawn: const Offset(0.18, 1.25),
      portalPosition: const Offset(0.82, 0.14),
      timeLimit: 55,
      walls: [
        WallObstacle(
          baseRect: const Rect.fromLTWH(0.25, 0.96, 0.35, 0.045),
          moveRange: const Offset(0.22, 0.0),
          moveSpeed: 1.4,
        ),
        WallObstacle(baseRect: const Rect.fromLTWH(0.0, 0.66, 0.45, 0.045)),
        WallObstacle(
          baseRect: const Rect.fromLTWH(0.45, 0.38, 0.32, 0.045),
          moveRange: const Offset(-0.22, 0.0),
          moveSpeed: 1.6,
          phase: 1.5,
        ),
      ],
      lasers: [
        LaserObstacle(
          start: const Offset(0.45, 0.68),
          end: const Offset(1.0, 0.68),
          cycleDuration: 3.2,
          activeRatio: 0.5,
        ),
      ],
      hazards: [
        HazardOrb(
          origin: const Offset(0.5, 0.52),
          patrolOffset: const Offset(0.32, 0.0),
          speed: 1.6,
        ),
      ],
      gravityZones: [],
      collectibles: [
        Collectible(position: const Offset(0.82, 1.12)),
        Collectible(position: const Offset(0.18, 0.80)),
        Collectible(position: const Offset(0.82, 0.50)),
        Collectible(position: const Offset(0.20, 0.20)),
        Collectible(
          position: const Offset(0.50, 0.22),
          type: CollectibleType.timeBoost,
        ),
      ],
    );
  }

  static GameLevel _level3() {
    return GameLevel(
      number: 3,
      name: 'Campo Gravitatorio',
      subtitle: 'Cuidado con los pozos de gravedad que alteran tu trayectoria',
      spawn: const Offset(0.5, 1.26),
      portalPosition: const Offset(0.5, 0.14),
      timeLimit: 60,
      walls: [
        WallObstacle(baseRect: const Rect.fromLTWH(0.28, 1.02, 0.44, 0.04)),
        WallObstacle(baseRect: const Rect.fromLTWH(0.28, 0.34, 0.44, 0.04)),
      ],
      lasers: [
        LaserObstacle(
          start: const Offset(0.0, 0.70),
          end: const Offset(0.36, 0.70),
          cycleDuration: 2.8,
          activeRatio: 0.55,
        ),
        LaserObstacle(
          start: const Offset(0.64, 0.70),
          end: const Offset(1.0, 0.70),
          cycleDuration: 2.8,
          activeRatio: 0.55,
          phaseOffset: 1.4,
        ),
      ],
      hazards: [
        HazardOrb(
          origin: const Offset(0.5, 0.84),
          patrolOffset: const Offset(0.35, 0.0),
          speed: 2.0,
        ),
        HazardOrb(
          origin: const Offset(0.5, 0.54),
          patrolOffset: const Offset(-0.35, 0.0),
          speed: 2.2,
          phase: 1.0,
        ),
      ],
      gravityZones: [
        const GravityZone(
          center: Offset(0.5, 0.69),
          radius: 0.24,
          strength: 1.85,
        ),
        const GravityZone(
          center: Offset(0.18, 0.46),
          radius: 0.18,
          strength: -1.4,
        ),
      ],
      collectibles: [
        Collectible(position: const Offset(0.14, 1.14)),
        Collectible(position: const Offset(0.86, 1.14)),
        Collectible(position: const Offset(0.84, 0.46)),
        Collectible(position: const Offset(0.50, 0.69)),
        Collectible(
          position: const Offset(0.16, 0.22),
          type: CollectibleType.extraLife,
        ),
      ],
    );
  }

  static GameLevel _level4() {
    return GameLevel(
      number: 4,
      name: 'Sincronización EMP',
      subtitle: 'Gira rápido la muñeca para lanzar un Pulso EMP y cruzar',
      spawn: const Offset(0.16, 1.24),
      portalPosition: const Offset(0.84, 0.14),
      timeLimit: 65,
      walls: [
        WallObstacle(baseRect: const Rect.fromLTWH(0.34, 0.94, 0.045, 0.46)),
        WallObstacle(baseRect: const Rect.fromLTWH(0.66, 0.0, 0.045, 0.46)),
        WallObstacle(
          baseRect: const Rect.fromLTWH(0.30, 0.66, 0.40, 0.045),
          moveRange: const Offset(0.0, 0.14),
          moveSpeed: 1.8,
        ),
      ],
      lasers: [
        LaserObstacle(
          start: const Offset(0.0, 0.88),
          end: const Offset(0.34, 0.88),
          cycleDuration: 2.5,
          activeRatio: 0.6,
        ),
        LaserObstacle(
          start: const Offset(0.385, 0.48),
          end: const Offset(1.0, 0.48),
          cycleDuration: 2.6,
          activeRatio: 0.6,
          phaseOffset: 1.1,
        ),
      ],
      hazards: [
        HazardOrb(
          origin: const Offset(0.55, 1.12),
          patrolOffset: const Offset(0.0, 0.18),
          speed: 2.1,
        ),
        HazardOrb(
          origin: const Offset(0.50, 0.28),
          patrolOffset: const Offset(0.0, 0.14),
          speed: 2.4,
        ),
        HazardOrb(
          origin: const Offset(0.20, 0.28),
          patrolOffset: const Offset(0.12, 0.12),
          speed: 2.0,
        ),
      ],
      gravityZones: [
        const GravityZone(
          center: Offset(0.82, 0.92),
          radius: 0.20,
          strength: 1.7,
        ),
      ],
      collectibles: [
        Collectible(position: const Offset(0.16, 0.68)),
        Collectible(position: const Offset(0.84, 1.18)),
        Collectible(position: const Offset(0.84, 0.68)),
        Collectible(position: const Offset(0.18, 0.18)),
        Collectible(
          position: const Offset(0.50, 0.88),
          type: CollectibleType.timeBoost,
        ),
      ],
    );
  }

  static GameLevel _level5() {
    return GameLevel(
      number: 5,
      name: 'Núcleo Central',
      subtitle: 'Desafío final: domina la gravedad y el pulso EMP',
      spawn: const Offset(0.5, 1.26),
      portalPosition: const Offset(0.5, 0.14),
      timeLimit: 75,
      walls: [
        WallObstacle(
          baseRect: const Rect.fromLTWH(0.12, 1.00, 0.30, 0.04),
          moveRange: const Offset(0.12, 0.0),
          moveSpeed: 1.8,
        ),
        WallObstacle(
          baseRect: const Rect.fromLTWH(0.58, 1.00, 0.30, 0.04),
          moveRange: const Offset(-0.12, 0.0),
          moveSpeed: 1.8,
        ),
        WallObstacle(baseRect: const Rect.fromLTWH(0.34, 0.50, 0.32, 0.04)),
        WallObstacle(
          baseRect: const Rect.fromLTWH(0.15, 0.28, 0.24, 0.04),
          moveRange: const Offset(0.20, 0.0),
          moveSpeed: 2.2,
          phase: 1.2,
        ),
      ],
      lasers: [
        LaserObstacle(
          start: const Offset(0.0, 0.78),
          end: const Offset(0.42, 0.78),
          cycleDuration: 2.4,
          activeRatio: 0.6,
        ),
        LaserObstacle(
          start: const Offset(0.58, 0.78),
          end: const Offset(1.0, 0.78),
          cycleDuration: 2.4,
          activeRatio: 0.6,
          phaseOffset: 1.2,
        ),
        LaserObstacle(
          start: const Offset(0.20, 0.38),
          end: const Offset(0.80, 0.38),
          cycleDuration: 3.0,
          activeRatio: 0.55,
        ),
      ],
      hazards: [
        HazardOrb(
          origin: const Offset(0.22, 0.88),
          patrolOffset: const Offset(0.14, 0.0),
          speed: 2.4,
        ),
        HazardOrb(
          origin: const Offset(0.78, 0.88),
          patrolOffset: const Offset(-0.14, 0.0),
          speed: 2.4,
        ),
        HazardOrb(
          origin: const Offset(0.50, 0.64),
          patrolOffset: const Offset(0.36, 0.0),
          speed: 2.6,
        ),
        HazardOrb(
          origin: const Offset(0.50, 0.22),
          patrolOffset: const Offset(0.30, 0.0),
          speed: 2.8,
        ),
      ],
      gravityZones: [
        const GravityZone(
          center: Offset(0.50, 0.78),
          radius: 0.22,
          strength: 2.0,
        ),
      ],
      collectibles: [
        Collectible(position: const Offset(0.14, 1.18)),
        Collectible(position: const Offset(0.86, 1.18)),
        Collectible(position: const Offset(0.14, 0.64)),
        Collectible(position: const Offset(0.86, 0.64)),
        Collectible(position: const Offset(0.50, 0.44)),
        Collectible(
          position: const Offset(0.50, 0.90),
          type: CollectibleType.extraLife,
        ),
      ],
    );
  }

  /// Genera oleadas procedurales crecientes para el Modo Infinito.
  static GameLevel generateEndlessWave(int wave) {
    final rng = math.Random(wave * 7919);
    final int coreCount = math.min(3 + (wave ~/ 2), 6);
    final int hazardCount = math.min(1 + wave, 6);
    final int laserCount = math.min(wave ~/ 2, 3);

    final walls = <WallObstacle>[
      for (int i = 0; i < 3; i++)
        WallObstacle(
          baseRect: Rect.fromLTWH(
            0.12 + rng.nextDouble() * 0.48,
            0.34 + i * 0.26,
            0.26 + rng.nextDouble() * 0.14,
            0.04,
          ),
          moveRange: wave >= 2 && i.isOdd
              ? Offset(0.14 * (rng.nextBool() ? 1 : -1), 0)
              : Offset.zero,
          moveSpeed: 1.3 + wave * 0.15,
        ),
    ];

    final hazards = <HazardOrb>[
      for (int i = 0; i < hazardCount; i++)
        HazardOrb(
          origin: Offset(
            0.2 + rng.nextDouble() * 0.6,
            0.28 + (i / math.max(1, hazardCount)) * 0.75,
          ),
          patrolOffset: Offset(0.16 + rng.nextDouble() * 0.15, 0),
          speed: 1.6 + wave * 0.18,
          phase: rng.nextDouble() * math.pi * 2,
        ),
    ];

    final lasers = <LaserObstacle>[
      for (int i = 0; i < laserCount; i++)
        LaserObstacle(
          start: Offset(i.isEven ? 0.0 : 0.45, 0.42 + i * 0.24),
          end: Offset(i.isEven ? 0.55 : 1.0, 0.42 + i * 0.24),
          cycleDuration: math.max(1.8, 3.0 - wave * 0.1),
          activeRatio: 0.52,
          phaseOffset: i * 0.9,
        ),
    ];

    final collectibles = <Collectible>[
      for (int i = 0; i < coreCount; i++)
        Collectible(
          position: Offset(
            0.14 + rng.nextDouble() * 0.72,
            0.24 + (i / coreCount) * 0.85,
          ),
        ),
    ];

    if (wave % 2 == 0) {
      collectibles.add(
        Collectible(
          position: Offset(0.2 + rng.nextDouble() * 0.6, 0.55),
          type: CollectibleType.timeBoost,
        ),
      );
    }

    return GameLevel(
      number: wave,
      name: 'Oleada $wave',
      subtitle: 'Modo Infinito — Sobrevive y supera tu récord',
      spawn: const Offset(0.5, 1.26),
      portalPosition: const Offset(0.5, 0.13),
      timeLimit: math.max(30, 55 - wave * 2).toDouble(),
      walls: walls,
      lasers: lasers,
      hazards: hazards,
      gravityZones: wave >= 3
          ? [
              GravityZone(
                center: Offset(0.5, 0.70),
                radius: 0.20,
                strength: wave.isOdd ? 1.6 : -1.4,
              ),
            ]
          : [],
      collectibles: collectibles,
      isEndless: true,
    );
  }
}
