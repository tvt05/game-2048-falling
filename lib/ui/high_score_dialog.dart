import 'package:flutter/material.dart';

import '../game/game_constants.dart';
import '../services/high_score_service.dart';

class HighScoreDialog extends StatelessWidget {
  final int bestScore;
  final int bestTile;
  final List<HighScoreEntry> entries;
  final VoidCallback onClear;

  const HighScoreDialog({
    super.key,
    required this.bestScore,
    required this.bestTile,
    required this.entries,
    required this.onClear,
  });

  String _formatDate(int timestampMs) {
    if (timestampMs <= 0) return '--';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year} $hh:$min';
  }

  Color _rankColor(int index) {
    switch (index) {
      case 0:
        return const Color(0xFFEDC22E);
      case 1:
        return const Color(0xFF9E9E9E);
      case 2:
        return const Color(0xFFD78C5E);
      default:
        return const Color(0xFFBBADA0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bestTileStyle = tileStyleForValue(bestTile);

    return Dialog(
      backgroundColor: kPageBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDC22E),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'BẢNG XẾP HẠNG',
                      style: TextStyle(
                        color: kDarkTextColor,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: kDarkTextColor),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: kBoardBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'ĐIỂM CAO NHẤT',
                            style: TextStyle(
                              color: Color(0xFFEEE4DA),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$bestScore',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: kBoardBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'KHỐI LỚN NHẤT',
                            style: TextStyle(
                              color: Color(0xFFEEE4DA),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: bestTileStyle.background,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              formatTileValue(bestTile),
                              style: TextStyle(
                                color: bestTileStyle.text,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.leaderboard_rounded,
                              size: 46,
                              color: kDarkTextColor.withValues(alpha: 0.35),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Chưa có kỷ lục nào được ghi lại.\nHãy hoàn thành một ván chơi!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: kDarkTextColor.withValues(alpha: 0.7),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final tileStyle =
                              tileStyleForValue(entry.highestTile);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2ECE1),
                              borderRadius: BorderRadius.circular(10),
                              border: index == 0
                                  ? Border.all(
                                      color: const Color(0xFFEDC22E),
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _rankColor(index),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${entry.score} điểm',
                                        style: const TextStyle(
                                          color: kDarkTextColor,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        'Lv ${entry.level}  •  ${_formatDate(entry.timestampMs)}',
                                        style: TextStyle(
                                          color: kDarkTextColor.withValues(
                                              alpha: 0.65),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  constraints: const BoxConstraints(minWidth: 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: tileStyle.background,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    formatTileValue(entry.highestTile),
                                    style: TextStyle(
                                      color: tileStyle.text,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              if (entries.isNotEmpty) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      onClear();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Color(0xFFE53935),
                    ),
                    label: const Text(
                      'Xóa lịch sử',
                      style: TextStyle(
                        color: Color(0xFFE53935),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
