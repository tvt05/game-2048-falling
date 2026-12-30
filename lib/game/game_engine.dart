import 'dart:math';

import 'game_constants.dart';
import 'game_models.dart';

class GameEngine {
  final Random _random;

  List<List<int>> board = _emptyBoard();
  ActiveTile? activeTile;
  int nextValue = 2;
  int minSpawnValue = 2;

  int score = 0;
  int bestScore = 0;
  int level = 1;
  int highestTile = 2;

  GamePhase phase = GamePhase.falling;
  PowerUpMode powerUpMode = PowerUpMode.none;
  CellPos? swapFirstSelection;

  bool hasWonOnce = false;
  bool keepGoing = false;
  bool holdUsedThisTurn = false;

  int hammerCount = 2;
  int swapCount = 2;
  int undoCount = 3;

  final Set<int> triggeredMilestones = <int>{};
  final List<GameSnapshot> _history = <GameSnapshot>[];

  // Visual feedback state consumed by the 2D renderer
  Set<CellPos> lastMergedCells = <CellPos>{};
  List<MergeBurst> lastMergeBursts = <MergeBurst>[];
  Set<CellPos> lastEliminatedCells = <CellPos>{};
  List<TileFall> lastTileFalls = <TileFall>[];
  List<FloatingPopup> lastPopups = <FloatingPopup>[];
  int lastMaxCombo = 0;
  int? lastEliminatedValue;
  int? lastEliminatedMilestone;

  GameEngine({Random? random, int initialBestScore = 0})
      : _random = random ?? Random(),
        bestScore = initialBestScore {
    newGame();
  }

  static List<List<int>> _emptyBoard() {
    return List<List<int>>.generate(
      kGridRows,
      (_) => List<int>.filled(kGridCols, 0),
    );
  }

  static List<List<int>> _cloneBoard(List<List<int>> src) {
    return List<List<int>>.generate(
      kGridRows,
      (r) => List<int>.from(src[r]),
    );
  }

  void newGame() {
    board = _emptyBoard();
    score = 0;
    level = 1;
    highestTile = 2;
    minSpawnValue = 2;
    hasWonOnce = false;
    keepGoing = false;
    holdUsedThisTurn = false;
    hammerCount = 2;
    swapCount = 2;
    undoCount = 3;
    powerUpMode = PowerUpMode.none;
    swapFirstSelection = null;
    triggeredMilestones.clear();
    _history.clear();
    _clearEffects();

    nextValue = _rollSpawnValue();
    _spawnNextActiveTile();
    phase = GamePhase.falling;
  }

  void _clearEffects() {
    lastMergedCells = <CellPos>{};
    lastMergeBursts = <MergeBurst>[];
    lastEliminatedCells = <CellPos>{};
    lastTileFalls = <TileFall>[];
    lastPopups = <FloatingPopup>[];
    lastMaxCombo = 0;
    lastEliminatedValue = null;
    lastEliminatedMilestone = null;
  }

  int _rollSpawnValue() {
    final candidates = <int>[
      minSpawnValue,
      minSpawnValue * 2,
      if (highestTile >= 64) minSpawnValue * 4,
      if (highestTile >= 512) minSpawnValue * 8,
    ];
    final roll = _random.nextDouble();
    if (candidates.length == 2) {
      return roll < 0.68 ? candidates[0] : candidates[1];
    }
    if (candidates.length == 3) {
      if (roll < 0.55) return candidates[0];
      if (roll < 0.88) return candidates[1];
      return candidates[2];
    }
    if (roll < 0.48) return candidates[0];
    if (roll < 0.80) return candidates[1];
    if (roll < 0.94) return candidates[2];
    return candidates[3];
  }

  void _pushSnapshot() {
    _history.add(
      GameSnapshot(
        board: _cloneBoard(board),
        score: score,
        level: level,
        highestTile: highestTile,
        minSpawnValue: minSpawnValue,
        nextValue: nextValue,
        activeTile: activeTile?.copy(),
        triggeredMilestones: Set<int>.from(triggeredMilestones),
        keepGoing: keepGoing,
        hasWonOnce: hasWonOnce,
        hammerCount: hammerCount,
        swapCount: swapCount,
        undoCount: undoCount,
      ),
    );
    if (_history.length > 25) {
      _history.removeAt(0);
    }
  }

  bool get canUndo => _history.isNotEmpty && undoCount > 0;

  bool undo() {
    if (!canUndo) return false;
    final snap = _history.removeLast();
    board = _cloneBoard(snap.board);
    score = snap.score;
    level = snap.level;
    highestTile = snap.highestTile;
    minSpawnValue = snap.minSpawnValue;
    nextValue = snap.nextValue;
    activeTile = snap.activeTile?.copy();
    triggeredMilestones
      ..clear()
      ..addAll(snap.triggeredMilestones);
    keepGoing = snap.keepGoing;
    hasWonOnce = snap.hasWonOnce;
    hammerCount = snap.hammerCount;
    swapCount = snap.swapCount;
    undoCount = snap.undoCount - 1;
    powerUpMode = PowerUpMode.none;
    swapFirstSelection = null;
    phase = GamePhase.falling;
    _clearEffects();
    return true;
  }

  void togglePause() {
    if (phase == GamePhase.falling) {
      phase = GamePhase.paused;
    } else if (phase == GamePhase.paused) {
      phase = GamePhase.falling;
    }
  }

  void continueAfterWin() {
    if (phase == GamePhase.won) {
      keepGoing = true;
      phase = GamePhase.falling;
    }
  }

  bool moveHorizontal(int deltaCol) {
    if (phase != GamePhase.falling || activeTile == null) return false;
    if (powerUpMode != PowerUpMode.none) return false;
    final targetCol = activeTile!.col + deltaCol;
    if (targetCol < 0 || targetCol >= kGridCols) return false;
    if (board[activeTile!.row][targetCol] != 0) return false;
    activeTile!.col = targetCol;
    return true;
  }

  bool moveToColumn(int targetCol) {
    if (phase != GamePhase.falling || activeTile == null) return false;
    if (powerUpMode != PowerUpMode.none) return false;
    if (targetCol < 0 || targetCol >= kGridCols) return false;
    if (targetCol == activeTile!.col) return false;

    final step = targetCol > activeTile!.col ? 1 : -1;
    var c = activeTile!.col;
    var moved = false;
    while (c != targetCol) {
      final nextCol = c + step;
      if (board[activeTile!.row][nextCol] != 0) break;
      c = nextCol;
      moved = true;
    }
    activeTile!.col = c;
    return moved;
  }

  int ghostRow() {
    final tile = activeTile;
    if (tile == null) return 0;
    var r = tile.row;
    while (r + 1 < kGridRows && board[r + 1][tile.col] == 0) {
      r++;
    }
    return r;
  }

  /// Advances gravity by 1 row. Returns true if the tile landed & resolved.
  bool tickGravity() {
    if (phase != GamePhase.falling || activeTile == null) return false;
    if (powerUpMode != PowerUpMode.none) return false;

    final tile = activeTile!;
    if (tile.row + 1 < kGridRows && board[tile.row + 1][tile.col] == 0) {
      tile.row++;
      return false;
    }
    _landAndResolve();
    return true;
  }

  void hardDrop() {
    if (phase != GamePhase.falling || activeTile == null) return;
    if (powerUpMode != PowerUpMode.none) return;
    activeTile!.row = ghostRow();
    _landAndResolve();
  }

  bool holdOrSwapNext() {
    if (phase != GamePhase.falling || activeTile == null || holdUsedThisTurn) {
      return false;
    }
    final temp = activeTile!.value;
    activeTile!.value = nextValue;
    nextValue = temp;
    holdUsedThisTurn = true;
    return true;
  }

  void activateHammerMode() {
    if (phase != GamePhase.falling && phase != GamePhase.paused) return;
    if (hammerCount <= 0) return;
    powerUpMode =
        powerUpMode == PowerUpMode.hammer ? PowerUpMode.none : PowerUpMode.hammer;
    swapFirstSelection = null;
  }

  void activateSwapMode() {
    if (phase != GamePhase.falling && phase != GamePhase.paused) return;
    if (swapCount <= 0) return;
    powerUpMode = powerUpMode == PowerUpMode.swapFirst ||
            powerUpMode == PowerUpMode.swapSecond
        ? PowerUpMode.none
        : PowerUpMode.swapFirst;
    swapFirstSelection = null;
  }

  void cancelPowerUp() {
    powerUpMode = PowerUpMode.none;
    swapFirstSelection = null;
  }

  /// Handles tapping a board cell during Hammer or Swap mode.
  bool handleCellTap(int row, int col) {
    if (row < 0 || row >= kGridRows || col < 0 || col >= kGridCols) {
      return false;
    }

    if (powerUpMode == PowerUpMode.hammer) {
      if (board[row][col] == 0 || hammerCount <= 0) return false;
      _pushSnapshot();
      _clearEffects();
      board[row][col] = 0;
      lastEliminatedCells.add(CellPos(row, col));
      hammerCount--;
      powerUpMode = PowerUpMode.none;
      _applyGravity();
      resolveBoardCascade();
      _updateProgression();
      return true;
    }

    if (powerUpMode == PowerUpMode.swapFirst) {
      if (board[row][col] == 0 || swapCount <= 0) return false;
      swapFirstSelection = CellPos(row, col);
      powerUpMode = PowerUpMode.swapSecond;
      return true;
    }

    if (powerUpMode == PowerUpMode.swapSecond) {
      final first = swapFirstSelection;
      if (first == null || board[row][col] == 0) return false;
      if (first.row == row && first.col == col) {
        swapFirstSelection = null;
        powerUpMode = PowerUpMode.swapFirst;
        return true;
      }
      _pushSnapshot();
      _clearEffects();
      final tmp = board[first.row][first.col];
      board[first.row][first.col] = board[row][col];
      board[row][col] = tmp;
      swapCount--;
      swapFirstSelection = null;
      powerUpMode = PowerUpMode.none;
      resolveBoardCascade(priorityCell: CellPos(row, col));
      _updateProgression();
      return true;
    }

    return false;
  }

  void _landAndResolve() {
    final tile = activeTile;
    if (tile == null) return;

    _pushSnapshot();
    _clearEffects();

    board[tile.row][tile.col] = tile.value;
    final landedPos = CellPos(tile.row, tile.col);
    activeTile = null;
    holdUsedThisTurn = false;

    resolveBoardCascade(priorityCell: landedPos);
    _updateProgression();

    if (!hasWonOnce && highestTile >= kWinTileValue && !keepGoing) {
      hasWonOnce = true;
      phase = GamePhase.won;
      _spawnNextActiveTile();
      return;
    }

    _spawnNextActiveTile();
  }

  /// Resolves all merges, milestone min-tile eliminations, and gravity cascades.
  void resolveBoardCascade({CellPos? priorityCell}) {
    var comboStep = 0;
    var currentPriority = priorityCell;

    while (true) {
      var changed = false;
      CellPos? mergeTarget;

      if (currentPriority != null) {
        mergeTarget = _tryMergeAt(currentPriority.row, currentPriority.col);
        currentPriority = null;
      }

      mergeTarget ??= _findFirstMergeableCell();
      if (mergeTarget != null) {
        comboStep++;
        final newValue = board[mergeTarget.row][mergeTarget.col];
        final gained = newValue * comboStep;
        score += gained;
        if (score > bestScore) bestScore = score;
        if (comboStep > lastMaxCombo) lastMaxCombo = comboStep;

        lastMergedCells.add(mergeTarget);
        lastPopups.add(
          FloatingPopup(
            row: mergeTarget.row,
            col: mergeTarget.col,
            text: comboStep >= 2 ? '+$gained  x$comboStep!' : '+$gained',
            isCombo: comboStep >= 2,
          ),
        );

        _checkMilestoneElimination(newValue);
        currentPriority = _applyGravity(trackCell: mergeTarget);
        changed = true;
      }

      if (!changed) break;
    }
  }

  CellPos? _findFirstMergeableCell() {
    for (var r = kGridRows - 1; r >= 0; r--) {
      for (var c = 0; c < kGridCols; c++) {
        if (board[r][c] == 0) continue;
        final merged = _tryMergeAt(r, c);
        if (merged != null) return merged;
      }
    }
    return null;
  }

  /// Checks connected orthogonal neighbors of (r, c).
  /// If any share the same value, absorbs them into (r, c) and scales value by 2^k.
  CellPos? _tryMergeAt(int r, int c) {
    final value = board[r][c];
    if (value == 0) return null;

    const dirs = <List<int>>[
      [1, 0], // Down
      [0, -1], // Left
      [0, 1], // Right
      [-1, 0], // Up
    ];

    final origin = CellPos(r, c);
    final queue = <CellPos>[origin];
    final visited = <CellPos>{origin};
    final matches = <CellPos>[];

    while (queue.isNotEmpty) {
      final curr = queue.removeAt(0);
      for (final d in dirs) {
        final nr = curr.row + d[0];
        final nc = curr.col + d[1];
        if (nr >= 0 && nr < kGridRows && nc >= 0 && nc < kGridCols) {
          final next = CellPos(nr, nc);
          if (!visited.contains(next) && board[nr][nc] == value) {
            visited.add(next);
            matches.add(next);
            queue.add(next);
          }
        }
      }
    }

    if (matches.isEmpty) return null;

    for (final m in matches) {
      board[m.row][m.col] = 0;
    }
    final newValue = value << matches.length;
    board[r][c] = newValue;
    lastMergeBursts.add(
      MergeBurst(
        target: CellPos(r, c),
        sources: matches,
        fromValue: value,
        toValue: newValue,
      ),
    );
    return CellPos(r, c);
  }

  void _checkMilestoneElimination(int createdValue) {
    final targetToEliminate = kMilestoneEliminations[createdValue];
    if (targetToEliminate == null) return;
    if (triggeredMilestones.contains(createdValue)) return;

    triggeredMilestones.add(createdValue);
    lastEliminatedValue = targetToEliminate;
    lastEliminatedMilestone = createdValue;

    for (var r = 0; r < kGridRows; r++) {
      for (var c = 0; c < kGridCols; c++) {
        if (board[r][c] > 0 && board[r][c] <= targetToEliminate) {
          board[r][c] = 0;
          lastEliminatedCells.add(CellPos(r, c));
        }
      }
    }

    final newMin = targetToEliminate * 2;
    if (newMin > minSpawnValue) {
      minSpawnValue = newMin;
    }
    if (nextValue < minSpawnValue) {
      nextValue = minSpawnValue;
    }
  }

  CellPos? _applyGravity({CellPos? trackCell}) {
    var tracked = trackCell;
    for (var c = 0; c < kGridCols; c++) {
      var writeRow = kGridRows - 1;
      for (var r = kGridRows - 1; r >= 0; r--) {
        if (board[r][c] != 0) {
          if (writeRow != r) {
            board[writeRow][c] = board[r][c];
            board[r][c] = 0;
            final existingIdx = lastTileFalls.indexWhere(
              (f) => f.col == c && f.toRow == r,
            );
            if (existingIdx != -1) {
              final prev = lastTileFalls[existingIdx];
              lastTileFalls[existingIdx] = TileFall(
                col: c,
                fromRow: prev.fromRow,
                toRow: writeRow,
              );
            } else {
              lastTileFalls.add(
                TileFall(col: c, fromRow: r, toRow: writeRow),
              );
            }
            if (trackCell != null && trackCell.row == r && trackCell.col == c) {
              tracked = CellPos(writeRow, c);
            }
          }
          writeRow--;
        }
      }
    }
    return tracked;
  }

  int get emptyCellCount {
    var count = 0;
    for (var r = 0; r < kGridRows; r++) {
      for (var c = 0; c < kGridCols; c++) {
        if (board[r][c] == 0) count++;
      }
    }
    return count;
  }

  int gravityIntervalMs({bool hardMode = false}) => gravityIntervalMsFor(
        level: level,
        highestTile: highestTile,
        hardMode: hardMode,
      );

  int get currentGravityIntervalMs => gravityIntervalMs();

  void _updateProgression() {
    var maxVal = 2;
    for (var r = 0; r < kGridRows; r++) {
      for (var c = 0; c < kGridCols; c++) {
        if (board[r][c] > maxVal) maxVal = board[r][c];
      }
    }
    highestTile = maxVal;
    level = 1 + (score ~/ 2000);
  }

  void _spawnNextActiveTile() {
    const spawnCol = kGridCols ~/ 2;
    final spawnVal = nextValue < minSpawnValue ? minSpawnValue : nextValue;
    nextValue = _rollSpawnValue();

    if (board[0][spawnCol] == 0) {
      activeTile = ActiveTile(row: 0, col: spawnCol, value: spawnVal);
      if (phase != GamePhase.won) {
        phase = GamePhase.falling;
      }
      return;
    }

    // Rescue rule: if top cell matches the incoming tile, merge immediately!
    if (board[0][spawnCol] == spawnVal) {
      board[0][spawnCol] = spawnVal * 2;
      score += board[0][spawnCol];
      if (score > bestScore) bestScore = score;
      resolveBoardCascade(priorityCell: const CellPos(0, spawnCol));
      _updateProgression();
      if (board[0][spawnCol] == 0) {
        activeTile = ActiveTile(row: 0, col: spawnCol, value: nextValue);
        nextValue = _rollSpawnValue();
        if (phase != GamePhase.won) {
          phase = GamePhase.falling;
        }
        return;
      }
    }

    activeTile = null;
    phase = GamePhase.gameOver;
  }
}
