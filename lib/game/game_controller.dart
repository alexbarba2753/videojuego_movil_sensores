import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../services/sensor_service.dart';
import '../services/storage_service.dart';
import 'level_data.dart';
import 'physics_engine.dart';

/// Controla el estado de la partida, bucle de actualización, puntuación y sensores.
class GameController extends ChangeNotifier {
  GameController({
    required this.sensorService,
    required this.storageService,
    PhysicsEngine? physicsEngine,
  }) : _physics = physicsEngine ?? PhysicsEngine();

  final SensorService sensorService;
  final StorageService storageService;
  final PhysicsEngine _physics;

  late GameLevel _level;
  late PlayerBall _player;
  final List<Offset> _trail = [];
  final List<Particle> _particles = [];
  final math.Random _rng = math.Random();

  GameStatus _status = GameStatus.ready;
  int _score = 0;
  int _combo = 1;
  double _comboTimer = 0.0;
  double _timeRemaining = 0.0;
  double _elapsed = 0.0;
  int _endlessWave = 1;
  bool _isEndlessMode = false;
  double _joystickX = 0.0;
  double _joystickY = 0.0;

  GameLevel get level => _level;
  PlayerBall get player => _player;
  List<Offset> get trail => _trail;
  List<Particle> get particles => _particles;
  GameStatus get status => _status;
  int get score => _score;
  int get combo => _combo;
  double get timeRemaining => _timeRemaining;
  double get elapsed => _elapsed;
  bool get isEndlessMode => _isEndlessMode;
  int get endlessWave => _endlessWave;

  int get collectedCores => _level.collectibles
      .where((c) => c.type == CollectibleType.dataCore && c.collected)
      .length;

  int get totalCores => _level.collectibles
      .where((c) => c.type == CollectibleType.dataCore)
      .length;

  bool get portalOpen => collectedCores >= totalCores;

  void startCampaignLevel(int levelNumber, {int carryScore = 0}) {
    _isEndlessMode = false;
    _score = carryScore;
    _loadLevel(LevelData.getLevel(levelNumber));
  }

  void startEndlessMode() {
    _isEndlessMode = true;
    _endlessWave = 1;
    _score = 0;
    _loadLevel(LevelData.generateEndlessWave(_endlessWave));
  }

  void _loadLevel(GameLevel template) {
    _level = template.clone();
    _player = PlayerBall(position: _level.spawn);
    _trail.clear();
    _particles.clear();
    _joystickX = 0.0;
    _joystickY = 0.0;
    _combo = 1;
    _comboTimer = 0.0;
    _elapsed = 0.0;
    _timeRemaining = _level.timeLimit;
    _status = GameStatus.playing;

    sensorService.start(onPulse: activatePulseShield);
    notifyListeners();
  }

  void pause() {
    if (_status != GameStatus.playing) return;
    _joystickX = 0.0;
    _joystickY = 0.0;
    _status = GameStatus.paused;
    notifyListeners();
  }

  void resume() {
    if (_status != GameStatus.paused) return;
    _status = GameStatus.playing;
    notifyListeners();
  }

  void calibrateSensors() {
    sensorService.calibrate();
    HapticFeedback.selectionClick();
  }

  void activatePulseShield() {
    if (_status != GameStatus.playing) return;
    if (_physics.triggerPulseShield(_player, _level, _elapsed)) {
      HapticFeedback.heavyImpact();
      _spawnBurst(_player.position, const Color(0xFF00F0FF), count: 16);
      notifyListeners();
    }
  }

  void setJoystickInput(double dx, double dy) {
    _joystickX = dx.clamp(-1.0, 1.0);
    _joystickY = dy.clamp(-1.0, 1.0);
  }

  void update(double dt) {
    if (_status != GameStatus.playing) return;
    final double clampedDt = dt.clamp(0.0, 0.05);

    _elapsed += clampedDt;
    _timeRemaining = math.max(0.0, _timeRemaining - clampedDt);

    if (_comboTimer > 0) {
      _comboTimer -= clampedDt;
      if (_comboTimer <= 0) {
        _combo = 1;
      }
    }

    final bool usingJoystick = _joystickX != 0.0 || _joystickY != 0.0;
    final events = _physics.step(
      player: _player,
      level: _level,
      tiltX: usingJoystick ? _joystickX : sensorService.dx,
      tiltY: usingJoystick ? _joystickY : sensorService.dy,
      dt: clampedDt,
      elapsed: _elapsed,
      portalOpen: portalOpen,
    );

    // Actualizar estela luminosa
    _trail.add(_player.position);
    if (_trail.length > 14) {
      _trail.removeAt(0);
    }

    // Procesar eventos del frame
    if (events.collectedCore) {
      _score += 100 * _combo;
      _combo = math.min(5, _combo + 1);
      _comboTimer = 4.0;
      HapticFeedback.lightImpact();
    }
    if (events.collectedExtraLife) {
      _player.lives = math.min(5, _player.lives + 1);
      _score += 150;
      HapticFeedback.mediumImpact();
    }
    if (events.collectedTimeBoost) {
      _timeRemaining += 10.0;
      _score += 75;
      HapticFeedback.lightImpact();
    }
    if (events.tookDamage) {
      _combo = 1;
      HapticFeedback.heavyImpact();
    }
    for (final pos in events.burstPositions) {
      _spawnBurst(
        pos,
        events.tookDamage ? const Color(0xFFFF2E63) : const Color(0xFF00F5A0),
        count: 12,
      );
    }

    _updateParticles(clampedDt);

    // Condiciones de victoria o derrota
    if (_player.lives <= 0 || _timeRemaining <= 0) {
      _status = GameStatus.lost;
      storageService.saveHighScoreIfHigher(_score);
      sensorService.stop();
    } else if (events.reachedPortal) {
      final int timeBonus = (_timeRemaining * 15).round();
      _score += 250 + timeBonus;
      storageService.saveHighScoreIfHigher(_score);
      HapticFeedback.mediumImpact();

      if (_isEndlessMode) {
        _endlessWave++;
        final int currentLives = _player.lives;
        _loadLevel(LevelData.generateEndlessWave(_endlessWave));
        _player.lives = currentLives;
      } else {
        storageService.unlockLevel(_level.number + 1);
        _status = GameStatus.won;
        sensorService.stop();
      }
    }

    notifyListeners();
  }

  void _spawnBurst(Offset origin, Color color, {int count = 10}) {
    for (int i = 0; i < count; i++) {
      final double angle = _rng.nextDouble() * math.pi * 2;
      final double speed = 0.15 + _rng.nextDouble() * 0.45;
      _particles.add(
        Particle(
          position: origin,
          velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
          color: color,
          life: 0.45,
          maxLife: 0.45,
        ),
      );
    }
  }

  void _updateParticles(double dt) {
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.position += p.velocity * dt;
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
      }
    }
  }

  void stopGame() {
    sensorService.stop();
  }

  @override
  void dispose() {
    sensorService.dispose();
    super.dispose();
  }
}
