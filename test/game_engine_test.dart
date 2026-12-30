import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_2048/game/game_constants.dart';
import 'package:game_2048/game/game_engine.dart';
import 'package:game_2048/game/game_models.dart';

void main() {
  group('GameEngine - Falling 2048', () {
    test('hardDrop merges matching tile below and updates score', () {
      final engine = GameEngine(random: Random(42));
      engine.board[kGridRows - 1][2] = 4;
      engine.activeTile = ActiveTile(row: 0, col: 2, value: 4);

      engine.hardDrop();

      expect(engine.board[kGridRows - 1][2], 8);
      expect(engine.score, 8);
    });

    test('cascade combo merges multiple steps and multiplies combo score', () {
      final engine = GameEngine(random: Random(1));
      // Column 2 bottom has 8, above it is 4.
      // Drop 4 into col 1? No, drop 4 into col 2 -> merges with 4 -> 8 -> merges with 8 -> 16!
      engine.board[kGridRows - 1][2] = 8;
      engine.board[kGridRows - 2][2] = 4;
      engine.activeTile = ActiveTile(row: 0, col: 2, value: 4);

      engine.hardDrop();

      expect(engine.board[kGridRows - 1][2], 16);
      expect(engine.board[kGridRows - 2][2], 0);
      // Step 1: +8, Step 2: +16 * 2 = +32 => total 40
      expect(engine.score, 40);
      expect(engine.lastMaxCombo, 2);
    });

    test('milestone 512 eliminates all 2s and updates minSpawnValue to 4', () {
      final engine = GameEngine(random: Random(7));
      engine.board[kGridRows - 1][0] = 2;
      engine.board[kGridRows - 2][0] = 4;
      engine.board[kGridRows - 1][2] = 256;
      engine.nextValue = 2;
      engine.activeTile = ActiveTile(row: 0, col: 2, value: 256);

      engine.hardDrop();

      expect(engine.board[kGridRows - 1][2], 512);
      // The '2' at bottom of col 0 was eliminated, and '4' fell down to bottom!
      expect(engine.board[kGridRows - 1][0], 4);
      expect(engine.board[kGridRows - 2][0], 0);
      expect(engine.minSpawnValue, 4);
      expect(engine.triggeredMilestones.contains(512), isTrue);
      expect(engine.lastEliminatedMilestone, 512);
      expect(engine.lastEliminatedValue, 2);
      expect(engine.lastEliminatedCells, contains(const CellPos(kGridRows - 1, 0)));
    });

    test('cascade merges into the newest dropped tile column', () {
      final engine = GameEngine(random: Random(9));
      // Col 0 has 4 at bottom and 8 above it.
      // Player drops 4 in Col 1 -> merges with (7, 0)=4 into (7, 1)=8.
      // Gravity drops (6, 0)=8 to (7, 0).
      // Next cascade must merge (7, 0)=8 INTO (7, 1)=8, leaving 16 at Col 1!
      engine.board[kGridRows - 1][0] = 4;
      engine.board[kGridRows - 2][0] = 8;
      engine.activeTile = ActiveTile(row: 0, col: 1, value: 4);

      engine.hardDrop();

      expect(engine.board[kGridRows - 1][1], 16);
      expect(engine.board[kGridRows - 1][0], 0);
    });

    test('merges 3 blocks on line 2+ both directly and after cascade gravity', () {
      final engine = GameEngine(random: Random(10));
      // Line 1 (bottom): [16, 2, 16]
      // Line 2 (kGridRows - 2): [8, 4, 8]
      // Drop 4 into Col 1 -> merges with (line 2, col 1)=4 -> 8 -> falls to line 2
      // -> must merge ALL THREE 8s on line 2 into (line 2, col 1) = 32!
      engine.board[kGridRows - 1][0] = 16;
      engine.board[kGridRows - 1][1] = 2;
      engine.board[kGridRows - 1][2] = 16;
      engine.board[kGridRows - 2][0] = 8;
      engine.board[kGridRows - 2][1] = 4;
      engine.board[kGridRows - 2][2] = 8;
      engine.activeTile = ActiveTile(row: 0, col: 1, value: 4);

      engine.hardDrop();

      expect(engine.board[kGridRows - 2][1], 32);
      expect(engine.board[kGridRows - 2][0], 0);
      expect(engine.board[kGridRows - 2][2], 0);
      expect(engine.board[kGridRows - 3][1], 0);
    });

    test('hammer deletes tile and triggers gravity + cascade', () {
      final engine = GameEngine(random: Random(3));
      engine.board[kGridRows - 1][1] = 8;
      engine.board[kGridRows - 2][1] = 2;
      engine.board[kGridRows - 3][1] = 8;

      engine.activateHammerMode();
      final ok = engine.handleCellTap(kGridRows - 2, 1);

      expect(ok, isTrue);
      expect(engine.board[kGridRows - 1][1], 16);
      expect(engine.board[kGridRows - 2][1], 0);
      expect(engine.hammerCount, 1);
    });

    test('undo restores previous board and score', () {
      final engine = GameEngine(random: Random(5));
      engine.board[kGridRows - 1][2] = 2;
      engine.activeTile = ActiveTile(row: 0, col: 2, value: 2);

      engine.hardDrop();
      expect(engine.board[kGridRows - 1][2], 4);
      expect(engine.score, 4);

      final undone = engine.undo();
      expect(undone, isTrue);
      expect(engine.board[kGridRows - 1][2], 2);
      expect(engine.score, 0);
    });

    test('gravity starts gentle and speeds up on new max tile or level up', () {
      final engine = GameEngine(random: Random(11));
      expect(engine.currentGravityIntervalMs, kBaseGravityIntervalMs);
      expect(gravityIntervalMsFor(level: 1, highestTile: 8),
          kBaseGravityIntervalMs);

      final atTile16 = gravityIntervalMsFor(level: 1, highestTile: 16);
      final atTile64 = gravityIntervalMsFor(level: 1, highestTile: 64);
      final atLevel2 = gravityIntervalMsFor(level: 2, highestTile: 8);
      final atHighTier = gravityIntervalMsFor(level: 15, highestTile: 4096);

      expect(atTile16, lessThan(kBaseGravityIntervalMs));
      expect(atTile64, lessThan(atTile16));
      expect(atLevel2, lessThan(kBaseGravityIntervalMs));
      expect(atHighTier, greaterThanOrEqualTo(kMinGravityIntervalMs));
    });

    test('hard mode speeds up faster per level and formats large values', () {
      final normalLv3 = gravityIntervalMsFor(level: 3, highestTile: 64);
      final hardLv3 = gravityIntervalMsFor(
        level: 3,
        highestTile: 64,
        hardMode: true,
      );
      final hardLv5 = gravityIntervalMsFor(
        level: 5,
        highestTile: 64,
        hardMode: true,
      );

      expect(hardLv3, lessThan(normalLv3));
      expect(hardLv5, lessThan(hardLv3));
      expect(formatTileValue(512), '512');
      expect(formatTileValue(1024), '1K');
      expect(formatTileValue(2048), '2K');
      expect(formatTileValue(4096), '4K');
      expect(formatTileValue(1048576), '1M');
    });

    test('emptyCellCount detects when only 1 empty cell remains', () {
      final engine = GameEngine(random: Random(12));
      for (var r = 0; r < kGridRows; r++) {
        for (var c = 0; c < kGridCols; c++) {
          engine.board[r][c] = 2;
        }
      }
      engine.board[0][0] = 0;

      expect(engine.emptyCellCount, 1);
    });
  });
}
