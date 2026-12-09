import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Procesa lecturas crudas de acelerómetro con filtro pasa-bajos, calibración y zona muerta.
class TiltProcessor {
  TiltProcessor({
    this.alpha = 0.25,
    this.deadzone = 0.25,
    this.maxTilt = 6.5,
  });

  final double alpha;
  final double deadzone;
  final double maxTilt;

  double _filteredX = 0.0;
  double _filteredY = 0.0;
  double _offsetX = 0.0;
  double _offsetY = 0.0;
  bool _initialized = false;

  double get offsetX => _offsetX;
  double get offsetY => _offsetY;

  /// Actualiza el filtro pasa-bajos con una nueva muestra y devuelve (dx, dy) en [-1, 1].
  ({double dx, double dy}) process(
    double rawX,
    double rawY, {
    double sensitivity = 1.0,
  }) {
    if (!_initialized) {
      _filteredX = rawX;
      _filteredY = rawY;
      _initialized = true;
    } else {
      _filteredX = alpha * rawX + (1.0 - alpha) * _filteredX;
      _filteredY = alpha * rawY + (1.0 - alpha) * _filteredY;
    }

    // En modo portrait: inclinar a la derecha produce rawX negativo -> invertimos X.
    final double relX = -(_filteredX - _offsetX);
    final double relY = _filteredY - _offsetY;

    return (
      dx: _applyDeadzoneAndNormalize(relX, sensitivity),
      dy: _applyDeadzoneAndNormalize(relY, sensitivity),
    );
  }

  double _applyDeadzoneAndNormalize(double value, double sensitivity) {
    if (value.abs() < deadzone) return 0.0;
    final double effective = value - (value.sign * deadzone);
    final double normalized = (effective / (maxTilt - deadzone)) * sensitivity;
    return normalized.clamp(-1.0, 1.0);
  }

  /// Establece la inclinación actual filtrada como el nuevo punto neutro (0, 0).
  void calibrate() {
    _offsetX = _filteredX;
    _offsetY = _filteredY;
  }

  void resetCalibration() {
    _offsetX = 0.0;
    _offsetY = 0.0;
  }
}

/// Servicio que gestiona acelerómetro (movimiento) y giroscopio (pulso EMP).
class SensorService {
  SensorService({
    TiltProcessor? tiltProcessor,
    this.gyroThreshold = 4.2,
    this.shakeThreshold = 18.0,
  }) : _tiltProcessor = tiltProcessor ?? TiltProcessor();

  final TiltProcessor _tiltProcessor;
  final double gyroThreshold;
  final double shakeThreshold;

  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  double _sensitivity = 1.0;
  double _dx = 0.0;
  double _dy = 0.0;
  DateTime _lastGestureTime = DateTime.fromMillisecondsSinceEpoch(0);

  VoidCallback? onPulseGesture;

  double get dx => _dx;
  double get dy => _dy;
  double get sensitivity => _sensitivity;

  set sensitivity(double value) {
    _sensitivity = value.clamp(0.5, 1.8);
  }

  void start({VoidCallback? onPulse}) {
    onPulseGesture = onPulse;
    stop();

    _accelSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (event) {
        final result = _tiltProcessor.process(
          event.x,
          event.y,
          sensitivity: _sensitivity,
        );
        _dx = result.dx;
        _dy = result.dy;

        // Fallback por sacudida brusca en acelerómetro
        final double magnitude = math.sqrt(
          event.x * event.x + event.y * event.y + event.z * event.z,
        );
        if (magnitude > shakeThreshold) {
          _triggerGesture();
        }
      },
      onError: (Object error) {
        debugPrint('Accelerometer stream error: $error');
      },
    );

    _gyroSub = gyroscopeEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (event) {
        final double angularSpeed = math.sqrt(
          event.x * event.x + event.y * event.y + event.z * event.z,
        );
        if (angularSpeed >= gyroThreshold) {
          _triggerGesture();
        }
      },
      onError: (Object error) {
        debugPrint('Gyroscope stream error: $error');
      },
    );
  }

  void _triggerGesture() {
    final now = DateTime.now();
    if (now.difference(_lastGestureTime).inMilliseconds < 600) return;
    _lastGestureTime = now;
    onPulseGesture?.call();
  }

  void calibrate() {
    _tiltProcessor.calibrate();
    _dx = 0.0;
    _dy = 0.0;
  }

  void resetCalibration() {
    _tiltProcessor.resetCalibration();
  }

  void stop() {
    _accelSub?.cancel();
    _accelSub = null;
    _gyroSub?.cancel();
    _gyroSub = null;
  }

  void dispose() {
    stop();
  }
}
