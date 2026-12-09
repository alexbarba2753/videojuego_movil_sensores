import 'package:shared_preferences/shared_preferences.dart';

/// Persistencia local de puntuaciones máximas, niveles desbloqueados y sensibilidad.
class StorageService {
  static const String _highScoreKey = 'neon_tilt_high_score';
  static const String _unlockedLevelKey = 'neon_tilt_unlocked_level';
  static const String _sensitivityKey = 'neon_tilt_sensitivity';

  Future<int> getHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_highScoreKey) ?? 0;
  }

  Future<void> saveHighScoreIfHigher(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_highScoreKey) ?? 0;
    if (score > current) {
      await prefs.setInt(_highScoreKey, score);
    }
  }

  Future<int> getUnlockedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_unlockedLevelKey) ?? 1;
  }

  Future<void> unlockLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_unlockedLevelKey) ?? 1;
    if (level > current) {
      await prefs.setInt(_unlockedLevelKey, level);
    }
  }

  Future<double> getSensitivity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_sensitivityKey) ?? 1.0;
  }

  Future<void> saveSensitivity(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_sensitivityKey, value.clamp(0.5, 1.8));
  }
}
