import 'dart:ui';

import 'package:desarrollo_videojuego_sensores/game/physics_engine.dart';
import 'package:desarrollo_videojuego_sensores/models/game_models.dart';
import 'package:desarrollo_videojuego_sensores/services/sensor_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TiltProcessor', () {
    test('aplica zona muerta y normaliza inclinación', () {
      final processor = TiltProcessor(alpha: 1.0, deadzone: 0.3, maxTilt: 6.3);

      // Dentro de zona muerta
      final idle = processor.process(0.1, -0.2);
      expect(idle.dx, 0.0);
      expect(idle.dy, 0.0);

      // Inclinación a la derecha (rawX negativo -> dx positivo)
      final right = processor.process(-6.3, 0.0);
      expect(right.dx, closeTo(1.0, 0.001));
      expect(right.dy, 0.0);
    });

    test('calibrate fija la postura actual como punto neutro', () {
      final processor = TiltProcessor(alpha: 1.0, deadzone: 0.25, maxTilt: 6.5);
      processor.process(1.5, 4.0);
      processor.calibrate();

      final neutral = processor.process(1.5, 4.0);
      expect(neutral.dx, 0.0);
      expect(neutral.dy, 0.0);
    });
  });

  group('PhysicsEngine', () {
    late PhysicsEngine engine;
    late GameLevel emptyLevel;

    setUp(() {
      engine = PhysicsEngine();
      emptyLevel = GameLevel(
        number: 1,
        name: 'Test',
        subtitle: 'Test',
        spawn: const Offset(0.5, 0.7),
        portalPosition: const Offset(0.5, 0.2),
        timeLimit: 30,
        walls: [],
        lasers: [],
        hazards: [],
        gravityZones: [],
        collectibles: [],
      );
    });

    test('mueve el jugador según inclinación y rebota en los bordes', () {
      final player = PlayerBall(position: const Offset(0.04, 0.5));
      for (int i = 0; i < 10; i++) {
        engine.step(
          player: player,
          level: emptyLevel,
          tiltX: -1.0,
          tiltY: 0.0,
          dt: 0.016,
          elapsed: i * 0.016,
          portalOpen: false,
        );
      }
      expect(player.position.dx, greaterThanOrEqualTo(player.radius));
    });

    test('detecta colisión con muro y recolección de Data Core', () {
      final level = GameLevel(
        number: 1,
        name: 'Test',
        subtitle: 'Test',
        spawn: const Offset(0.5, 0.7),
        portalPosition: const Offset(0.5, 0.15),
        timeLimit: 30,
        walls: [
          WallObstacle(baseRect: const Rect.fromLTWH(0.4, 0.5, 0.2, 0.05)),
        ],
        lasers: [],
        hazards: [],
        gravityZones: [],
        collectibles: [
          Collectible(position: const Offset(0.5, 0.7)),
        ],
      );

      final player = PlayerBall(position: const Offset(0.5, 0.7));
      final events = engine.step(
        player: player,
        level: level,
        tiltX: 0.0,
        tiltY: 0.0,
        dt: 0.016,
        elapsed: 0.016,
        portalOpen: false,
      );

      expect(events.collectedCore, isTrue);
      expect(level.collectibles.first.collected, isTrue);
    });

    test('Pulso EMP desactiva láseres y aturde enemigos cercanos', () {
      final level = GameLevel(
        number: 1,
        name: 'EMP',
        subtitle: 'EMP',
        spawn: const Offset(0.5, 0.5),
        portalPosition: const Offset(0.5, 0.15),
        timeLimit: 30,
        walls: [],
        lasers: [
          LaserObstacle(
            start: const Offset(0.45, 0.6),
            end: const Offset(0.55, 0.6),
          ),
        ],
        hazards: [
          HazardOrb(origin: const Offset(0.55, 0.5)),
        ],
        gravityZones: [],
        collectibles: [],
      );

      final player = PlayerBall(position: const Offset(0.5, 0.5));
      final activated = engine.triggerPulseShield(player, level, 0.0);

      expect(activated, isTrue);
      expect(player.canPulse, isFalse);
      expect(level.lasers.first.isActive(0.0), isFalse);
      expect(level.hazards.first.isStunned, isTrue);
    });
  });
}
