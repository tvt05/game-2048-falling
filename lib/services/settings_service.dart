import 'package:shared_preferences/shared_preferences.dart';

class GameSettings {
  final bool vibrationEnabled;
  final bool bgmEnabled;
  final bool sfxEnabled;

  const GameSettings({
    this.vibrationEnabled = true,
    this.bgmEnabled = true,
    this.sfxEnabled = true,
  });

  GameSettings copyWith({
    bool? vibrationEnabled,
    bool? bgmEnabled,
    bool? sfxEnabled,
  }) {
    return GameSettings(
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      bgmEnabled: bgmEnabled ?? this.bgmEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
    );
  }
}

class SettingsService {
  static const String _vibrationKey = 'falling_2048_vibration_enabled';
  static const String _bgmKey = 'falling_2048_bgm_enabled';
  static const String _sfxKey = 'falling_2048_sfx_enabled';

  Future<GameSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return GameSettings(
      vibrationEnabled: prefs.getBool(_vibrationKey) ?? true,
      bgmEnabled: prefs.getBool(_bgmKey) ?? true,
      sfxEnabled: prefs.getBool(_sfxKey) ?? true,
    );
  }

  Future<void> save(GameSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_vibrationKey, settings.vibrationEnabled);
    await prefs.setBool(_bgmKey, settings.bgmEnabled);
    await prefs.setBool(_sfxKey, settings.sfxEnabled);
  }
}
