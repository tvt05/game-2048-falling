import 'package:shared_preferences/shared_preferences.dart';

class GameSettings {
  final bool vibrationEnabled;
  final bool bgmEnabled;
  final bool sfxEnabled;
  final bool speedScalingEnabled;
  final bool hardModeEnabled;

  const GameSettings({
    this.vibrationEnabled = true,
    this.bgmEnabled = true,
    this.sfxEnabled = true,
    this.speedScalingEnabled = true,
    this.hardModeEnabled = false,
  });

  GameSettings copyWith({
    bool? vibrationEnabled,
    bool? bgmEnabled,
    bool? sfxEnabled,
    bool? speedScalingEnabled,
    bool? hardModeEnabled,
  }) {
    return GameSettings(
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      bgmEnabled: bgmEnabled ?? this.bgmEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      speedScalingEnabled: speedScalingEnabled ?? this.speedScalingEnabled,
      hardModeEnabled: hardModeEnabled ?? this.hardModeEnabled,
    );
  }
}

class SettingsService {
  static const String _vibrationKey = 'falling_2048_vibration_enabled';
  static const String _bgmKey = 'falling_2048_bgm_enabled';
  static const String _sfxKey = 'falling_2048_sfx_enabled';
  static const String _speedScalingKey = 'falling_2048_speed_scaling_enabled';
  static const String _hardModeKey = 'falling_2048_hard_mode_enabled';

  Future<GameSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return GameSettings(
      vibrationEnabled: prefs.getBool(_vibrationKey) ?? true,
      bgmEnabled: prefs.getBool(_bgmKey) ?? true,
      sfxEnabled: prefs.getBool(_sfxKey) ?? true,
      speedScalingEnabled: prefs.getBool(_speedScalingKey) ?? true,
      hardModeEnabled: prefs.getBool(_hardModeKey) ?? false,
    );
  }

  Future<void> save(GameSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_vibrationKey, settings.vibrationEnabled);
    await prefs.setBool(_bgmKey, settings.bgmEnabled);
    await prefs.setBool(_sfxKey, settings.sfxEnabled);
    await prefs.setBool(_speedScalingKey, settings.speedScalingEnabled);
    await prefs.setBool(_hardModeKey, settings.hardModeEnabled);
  }
}
