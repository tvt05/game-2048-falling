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
  });
}
