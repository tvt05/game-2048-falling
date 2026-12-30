enum GamePhase {
  falling,
  resolving,
  paused,
  won,
  gameOver,
}

enum PowerUpMode {
  none,
  hammer,
  swapFirst,
  swapSecond,
}

class CellPos {
  final int row;
  final int col;

  const CellPos(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CellPos && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);
}

class ActiveTile {
  int row;
  int col;
  int value;

  ActiveTile({
    required this.row,
    required this.col,
    required this.value,
  });

  ActiveTile copy() => ActiveTile(row: row, col: col, value: value);
}

class FloatingPopup {
  final int row;
  final int col;
  final String text;
  final bool isCombo;

  const FloatingPopup({
    required this.row,
    required this.col,
    required this.text,
    this.isCombo = false,
  });
}

class MergeBurst {
  final CellPos target;
  final List<CellPos> sources;
  final int fromValue;
  final int toValue;

  const MergeBurst({
    required this.target,
    required this.sources,
    required this.fromValue,
    required this.toValue,
  });
}

class TileFall {
  final int col;
  final int fromRow;
  final int toRow;

  const TileFall({
    required this.col,
    required this.fromRow,
    required this.toRow,
  });
}

class GameSnapshot {
  final List<List<int>> board;
  final int score;
  final int level;
  final int highestTile;
  final int minSpawnValue;
  final int nextValue;
  final ActiveTile? activeTile;
  final Set<int> triggeredMilestones;
  final bool keepGoing;
  final bool hasWonOnce;
  final int hammerCount;
  final int swapCount;
  final int undoCount;

  GameSnapshot({
    required this.board,
    required this.score,
    required this.level,
    required this.highestTile,
    required this.minSpawnValue,
    required this.nextValue,
    required this.activeTile,
    required this.triggeredMilestones,
    required this.keepGoing,
    required this.hasWonOnce,
    required this.hammerCount,
    required this.swapCount,
    required this.undoCount,
  });
}
