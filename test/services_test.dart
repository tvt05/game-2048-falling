import 'package:flutter_test/flutter_test.dart';
import 'package:game_2048/services/high_score_service.dart';
import 'package:game_2048/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('HighScoreService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('records and sorts top scores, updating existing runId', () async {
      final service = HighScoreService();

      await service.recordScore(
        runId: 'run1',
        score: 500,
        highestTile: 64,
        level: 1,
      );
      await service.recordScore(
        runId: 'run2',
        score: 1200,
        highestTile: 128,
        level: 2,
      );
      // Update run1 with higher score
      final list = await service.recordScore(
        runId: 'run1',
        score: 2400,
        highestTile: 256,
        level: 2,
      );

      expect(list.length, 2);
      expect(list[0].runId, 'run1');
      expect(list[0].score, 2400);
      expect(list[1].runId, 'run2');
      expect(await service.loadBestScore(), 2400);
      expect(await service.loadBestTile(), 256);
    });

    test('clearHighScores resets all stored records', () async {
      final service = HighScoreService();
      await service.recordScore(
        runId: 'run1',
        score: 900,
        highestTile: 128,
        level: 1,
      );

      await service.clearHighScores();

      expect(await service.loadHighScores(), isEmpty);
      expect(await service.loadBestScore(), 0);
      expect(await service.loadBestTile(), 2);
    });
  });

  group('SettingsService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('loads defaults and persists updated settings', () async {
      final service = SettingsService();
      final defaults = await service.load();

      expect(defaults.vibrationEnabled, isTrue);
      expect(defaults.bgmEnabled, isTrue);
      expect(defaults.sfxEnabled, isTrue);
      expect(defaults.speedScalingEnabled, isTrue);
      expect(defaults.hardModeEnabled, isFalse);

      await service.save(
        defaults.copyWith(
          vibrationEnabled: false,
          bgmEnabled: false,
          speedScalingEnabled: false,
          hardModeEnabled: true,
        ),
      );
      final reloaded = await service.load();

      expect(reloaded.vibrationEnabled, isFalse);
      expect(reloaded.bgmEnabled, isFalse);
      expect(reloaded.sfxEnabled, isTrue);
      expect(reloaded.speedScalingEnabled, isFalse);
      expect(reloaded.hardModeEnabled, isTrue);
    });
  });
}
