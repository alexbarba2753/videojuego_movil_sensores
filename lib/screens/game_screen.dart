import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/game_controller.dart';
import '../game/level_data.dart';
import '../game/physics_engine.dart';
import '../models/game_models.dart';
import '../services/sensor_service.dart';
import '../services/storage_service.dart';
import '../widgets/game_canvas.dart';
import '../widgets/virtual_joystick.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.sensorService,
    required this.storageService,
    this.initialLevel = 1,
    this.endlessMode = false,
  });

  final SensorService sensorService;
  final StorageService storageService;
  final int initialLevel;
  final bool endlessMode;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final GameController _controller;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _controller = GameController(
      sensorService: widget.sensorService,
      storageService: widget.storageService,
    );
    if (widget.endlessMode) {
      _controller.startEndlessMode();
    } else {
      _controller.startCampaignLevel(widget.initialLevel);
    }

    _ticker = createTicker((elapsed) {
      if (_lastTick == Duration.zero) {
        _lastTick = elapsed;
        return;
      }
      final double dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
      _lastTick = elapsed;
      _controller.update(dt);
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060913),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return Stack(
              children: [
                Column(
                  children: [
                    _buildHud(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        _controller.level.subtitle,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: GameCanvas(controller: _controller),
                        ),
                      ),
                    ),
                    _buildBottomBar(),
                  ],
                ),
                if (_controller.status == GameStatus.playing) ...[
                  Positioned(
                    left: 18,
                    bottom: 88,
                    child: _EmpButton(
                      canPulse: _controller.player.canPulse,
                      cooldown: _controller.player.pulseCooldown,
                      onPressed: _controller.activatePulseShield,
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 78,
                    child: VirtualJoystick(
                      onChanged: _controller.setJoystickInput,
                    ),
                  ),
                ],
                if (_controller.status == GameStatus.paused)
                  _buildOverlay(
                    title: 'PAUSA',
                    subtitle: 'Tómate un respiro o recalibra tu posición',
                    color: const Color(0xFF00F0FF),
                    actions: [
                      _ActionBtn(
                        label: 'Continuar',
                        icon: Icons.play_arrow,
                        color: const Color(0xFF00F5A0),
                        onPressed: _controller.resume,
                      ),
                      _ActionBtn(
                        label: 'Reiniciar Nivel',
                        icon: Icons.refresh,
                        color: const Color(0xFF3A86FF),
                        onPressed: _restart,
                      ),
                      _ActionBtn(
                        label: 'Menú Principal',
                        icon: Icons.home,
                        color: Colors.white24,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                if (_controller.status == GameStatus.won)
                  _buildOverlay(
                    title: '¡NIVEL COMPLETADO!',
                    subtitle:
                        'Puntuación total: ${_controller.score} pts',
                    color: const Color(0xFF00F5A0),
                    actions: [
                      if (_controller.level.number <
                          LevelData.totalCampaignLevels)
                        _ActionBtn(
                          label: 'Siguiente Nivel',
                          icon: Icons.arrow_forward,
                          color: const Color(0xFF00F5A0),
                          onPressed: () {
                            _controller.startCampaignLevel(
                              _controller.level.number + 1,
                              carryScore: _controller.score,
                            );
                          },
                        ),
                      _ActionBtn(
                        label: 'Repetir',
                        icon: Icons.refresh,
                        color: const Color(0xFF3A86FF),
                        onPressed: _restart,
                      ),
                      _ActionBtn(
                        label: 'Menú Principal',
                        icon: Icons.home,
                        color: Colors.white24,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                if (_controller.status == GameStatus.lost)
                  _buildOverlay(
                    title: 'SISTEMA CAÍDO',
                    subtitle: _controller.timeRemaining <= 0
                        ? 'Se agotó el tiempo • Puntos: ${_controller.score}'
                        : 'Sin vidas restantes • Puntos: ${_controller.score}',
                    color: const Color(0xFFFF2E63),
                    actions: [
                      _ActionBtn(
                        label: 'Reintentar',
                        icon: Icons.refresh,
                        color: const Color(0xFFFF2E63),
                        onPressed: _restart,
                      ),
                      _ActionBtn(
                        label: 'Menú Principal',
                        icon: Icons.home,
                        color: Colors.white24,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _restart() {
    if (_controller.isEndlessMode) {
      _controller.startEndlessMode();
    } else {
      _controller.startCampaignLevel(_controller.level.number);
    }
  }

  Widget _buildHud() {
    final p = _controller.player;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          // Vidas
          Row(
            children: List.generate(
              3,
              (i) => Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Icon(
                  i < p.lives ? Icons.favorite : Icons.favorite_border,
                  color: const Color(0xFFFF4D6D),
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Nivel y Cores
          Expanded(
            child: Column(
              children: [
                Text(
                  _controller.isEndlessMode
                      ? 'OLEADA ${_controller.endlessWave}'
                      : 'NV ${_controller.level.number}: ${_controller.level.name.toUpperCase()}',
                  style: const TextStyle(
                    color: Color(0xFF00F0FF),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Cores: ${_controller.collectedCores}/${_controller.totalCores}  •  ${_controller.score} pts'
                  '${_controller.combo > 1 ? ' (x${_controller.combo})' : ''}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // Tiempo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _controller.timeRemaining < 10
                  ? const Color(0xFFFF2E63).withValues(alpha: 0.25)
                  : Colors.white10,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${_controller.timeRemaining.ceil()}s',
              style: TextStyle(
                color: _controller.timeRemaining < 10
                    ? const Color(0xFFFF2E63)
                    : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final p = _controller.player;
    final double cd = p.pulseCooldown;
    final double readyPct =
        1.0 - (cd / PhysicsEngine.pulseCooldownSeconds).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Row(
        children: [
          // Calibrar inclinación
          OutlinedButton.icon(
            onPressed: () {
              _controller.calibrateSensors();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Punto neutro calibrado'),
                    duration: Duration(milliseconds: 900),
                  ),
                );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF00F0FF),
              side: const BorderSide(color: Color(0xFF00F0FF)),
            ),
            icon: const Icon(Icons.my_location, size: 18),
            label: const Text('Calibrar'),
          ),
          const SizedBox(width: 10),
          // Indicador de Pulso EMP (Giroscopio)
          Expanded(
            child: GestureDetector(
              onTap: _controller.activatePulseShield,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.canPulse
                      ? const Color(0xFF00F0FF).withValues(alpha: 0.18)
                      : Colors.white10,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: p.canPulse
                        ? const Color(0xFF00F0FF)
                        : Colors.white24,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      p.canPulse
                          ? 'EMP LISTO (Gira muñeca)'
                          : 'Recargando EMP (${cd.toStringAsFixed(1)}s)',
                      style: TextStyle(
                        color: p.canPulse
                            ? const Color(0xFF00F0FF)
                            : Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: readyPct,
                      minHeight: 4,
                      backgroundColor: Colors.white12,
                      color: const Color(0xFF00F0FF),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Pausa
          IconButton(
            onPressed: _controller.pause,
            icon: const Icon(Icons.pause_circle_outline, size: 30),
            color: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildOverlay({
    required String title,
    required String subtitle,
    required Color color,
    required List<Widget> actions,
  }) {
    return Container(
      color: Colors.black.withValues(alpha: 0.78),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1324),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ...actions.map(
                (btn) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SizedBox(width: double.infinity, child: btn),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmpButton extends StatelessWidget {
  const _EmpButton({
    required this.canPulse,
    required this.cooldown,
    required this.onPressed,
  });

  final bool canPulse;
  final double cooldown;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: canPulse ? onPressed : null,
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: canPulse
              ? const Color(0xFF00F0FF).withValues(alpha: 0.25)
              : const Color(0xFF0D1324).withValues(alpha: 0.65),
          border: Border.all(
            color: canPulse ? const Color(0xFF00F0FF) : Colors.white24,
            width: 2.5,
          ),
          boxShadow: canPulse
              ? [
                  BoxShadow(
                    color: const Color(0xFF00F0FF).withValues(alpha: 0.35),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bolt,
              color: canPulse ? const Color(0xFF00F0FF) : Colors.white38,
              size: 26,
            ),
            Text(
              canPulse ? 'EMP' : '${cooldown.toStringAsFixed(1)}s',
              style: TextStyle(
                color: canPulse ? Colors.white : Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor:
            color == Colors.white24 ? Colors.white : const Color(0xFF060913),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
