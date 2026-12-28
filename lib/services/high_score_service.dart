import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class HighScoreEntry {
  final String runId;
  final int score;
  final int highestTile;
  final int level;
  final int timestampMs;

  const HighScoreEntry({
    required this.runId,
    required this.score,
    required this.highestTile,
    required this.level,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'runId': runId,
        'score': score,
        'highestTile': highestTile,
        'level': level,
        'timestampMs': timestampMs,
      };

  factory HighScoreEntry.fromJson(Map<String, dynamic> json) {
    return HighScoreEntry(
      runId: json['runId'] as String? ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      highestTile: (json['highestTile'] as num?)?.toInt() ?? 2,
      level: (json['level'] as num?)?.toInt() ?? 1,
      timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class HighScoreService {
  static const String _bestScoreKey = 'falling_2048_best_score';
  static const String _highScoresKey = 'falling_2048_high_scores';
  static const String _bestTileKey = 'falling_2048_best_tile';
  static const int maxEntries = 10;

  Future<int> loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_bestScoreKey) ?? 0;
  }

  Future<void> saveBestScore(int bestScore) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bestScoreKey, bestScore);
  }

  Future<int> loadBestTile() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_bestTileKey) ?? 2;
  }

  Future<List<HighScoreEntry>> loadHighScores() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_highScoresKey) ?? const <String>[];
    final entries = <HighScoreEntry>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        entries.add(HighScoreEntry.fromJson(decoded));
      } catch (_) {
        // Ignore malformed legacy entries
      }
    }
    entries.sort((a, b) => b.score.compareTo(a.score));
    return entries;
  }

  Future<List<HighScoreEntry>> recordScore({
    required String runId,
    required int score,
    required int highestTile,
    required int level,
  }) async {
    if (score <= 0) return loadHighScores();

    final prefs = await SharedPreferences.getInstance();
    final entries = await loadHighScores();

    final existingIdx = entries.indexWhere((e) => e.runId == runId);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final entry = HighScoreEntry(
      runId: runId,
      score: score,
      highestTile: highestTile,
      level: level,
      timestampMs: nowMs,
    );

    if (existingIdx >= 0) {
      if (score >= entries[existingIdx].score) {
        entries[existingIdx] = entry;
      }
    } else {
      entries.add(entry);
    }

    entries.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.highestTile.compareTo(a.highestTile);
    });

    final trimmed = entries.take(maxEntries).toList();
    await prefs.setStringList(
      _highScoresKey,
      trimmed.map((e) => jsonEncode(e.toJson())).toList(),
    );

    final prevBestTile = prefs.getInt(_bestTileKey) ?? 2;
    if (highestTile > prevBestTile) {
      await prefs.setInt(_bestTileKey, highestTile);
    }
    final prevBestScore = prefs.getInt(_bestScoreKey) ?? 0;
    if (score > prevBestScore) {
      await prefs.setInt(_bestScoreKey, score);
    }

    return trimmed;
  }

  Future<void> clearHighScores() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_highScoresKey);
    await prefs.setInt(_bestScoreKey, 0);
    await prefs.setInt(_bestTileKey, 2);
  }
}
