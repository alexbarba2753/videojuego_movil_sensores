import 'package:flutter/material.dart';

import '../game/level_data.dart';
import '../services/sensor_service.dart';
import '../services/storage_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SensorService _sensorService = SensorService();
  final StorageService _storageService = StorageService();

  int _highScore = 0;
  int _unlockedLevel = 1;
  double _sensitivity = 1.0;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final high = await _storageService.getHighScore();
    final unlocked = await _storageService.getUnlockedLevel();
    final sens = await _storageService.getSensitivity();
    if (!mounted) return;
    setState(() {
      _highScore = high;
      _unlockedLevel = unlocked;
      _sensitivity = sens;
      _sensorService.sensitivity = sens;
    });
  }

  Future<void> _openGame({int level = 1, bool endless = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          sensorService: _sensorService,
          storageService: _storageService,
          initialLevel: level,
          endlessMode: endless,
        ),
      ),
    );
    await _loadProgress();
  }

  @override
  void dispose() {
    _sensorService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060913),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              _buildHeader(),
              const SizedBox(height: 22),
              _buildScoreCard(),
              const SizedBox(height: 22),
              const Text(
                'CAMPAÑA DE NIVELES',
                style: TextStyle(
                  color: Color(0xFF00F0FF),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.4,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              _buildLevelGrid(),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => _openGame(endless: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9D4EDD),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.all_inclusive, size: 22),
                label: const Text(
                  'MODO INFINITO (ENDLESS)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildSensitivityCard(),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _showHowToPlay,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.sensors, color: Color(0xFF00F5A0)),
                label: const Text('Cómo Jugar y Sensores'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF00F0FF).withValues(alpha: 0.14),
            border: Border.all(color: const Color(0xFF00F0FF), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00F0FF).withValues(alpha: 0.3),
                blurRadius: 20,
              ),
            ],
          ),
          child: const Icon(
            Icons.blur_circular,
            color: Color(0xFF00F0FF),
            size: 40,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'NEON TILT',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: 3.0,
          ),
        ),
        const Text(
          'CYBER CORE',
          style: TextStyle(
            color: Color(0xFF00F5A0),
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 4.0,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1324),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2A44)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.emoji_events, color: Color(0xFFFFD166), size: 28),
              SizedBox(width: 10),
              Text(
                'Récord Máximo',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Text(
            '$_highScore pts',
            style: const TextStyle(
              color: Color(0xFFFFD166),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.02,
      ),
      itemCount: LevelData.totalCampaignLevels,
      itemBuilder: (context, index) {
        final levelNum = index + 1;
        final level = LevelData.getLevel(levelNum);
        final unlocked = levelNum <= _unlockedLevel;

        return InkWell(
          onTap: unlocked ? () => _openGame(level: levelNum) : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: unlocked
                  ? const Color(0xFF111C33)
                  : const Color(0xFF0B101D),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: unlocked
                    ? const Color(0xFF00F0FF).withValues(alpha: 0.65)
                    : Colors.white12,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  unlocked ? Icons.play_circle_fill : Icons.lock_outline,
                  color: unlocked ? const Color(0xFF00F0FF) : Colors.white30,
                  size: 26,
                ),
                const SizedBox(height: 6),
                Text(
                  'Nivel $levelNum',
                  style: TextStyle(
                    color: unlocked ? Colors.white : Colors.white38,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  level.name,
                  style: TextStyle(
                    color: unlocked ? Colors.white60 : Colors.white24,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSensitivityCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1324),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1F2A44)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sensibilidad del Acelerómetro',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Text(
                '${(_sensitivity * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFF00F0FF),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Slider(
            value: _sensitivity,
            min: 0.6,
            max: 1.6,
            divisions: 10,
            activeColor: const Color(0xFF00F0FF),
            onChanged: (val) {
              setState(() {
                _sensitivity = val;
                _sensorService.sensitivity = val;
              });
              _storageService.saveSensitivity(val);
            },
          ),
        ],
      ),
    );
  }

  void _showHowToPlay() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0D1324),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF00F0FF)),
        ),
        title: const Text(
          'Cómo Jugar',
          style: TextStyle(color: Color(0xFF00F0FF)),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1. Acelerómetro (Movimiento):',
              style: TextStyle(
                color: Color(0xFF00F5A0),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Inclina tu teléfono para mover el núcleo de energía. Usa el botón "Calibrar" en cualquier momento para fijar tu postura actual como punto neutro.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            SizedBox(height: 12),
            Text(
              '2. Giroscopio (Pulso EMP):',
              style: TextStyle(
                color: Color(0xFF00F0FF),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Haz un giro rápido de muñeca para lanzar un Pulso EMP que desactiva láseres, aturde enemigos cercanos y te da escudo temporal.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            SizedBox(height: 12),
            Text(
              '3. Objetivo:',
              style: TextStyle(
                color: Color(0xFFFFD166),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Recoge todos los Data Cores verdes para abrir el portal y cruzarlo antes de quedarte sin vidas o tiempo.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('¡Entendido!'),
          ),
        ],
      ),
    );
  }
}
