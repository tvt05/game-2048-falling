import 'dart:math' as math;

import 'package:flutter/material.dart';

const int kGridCols = 6;
const int kGridRows = 10;
const int kWinTileValue = 2048;

/// Milestone thresholds: reaching [key] for the first time eliminates all
/// tiles of value [value] from the board and removes [value] from spawn pool.
const Map<int, int> kMilestoneEliminations = {
  512: 2,
  1024: 4,
  2048: 8,
  4096: 16,
  8192: 32,
};

const Color kPageBackground = Color(0xFFFAF8EF);
const Color kBoardBackground = Color(0xFFBBADA0);
const Color kEmptyCellColor = Color(0xFFCDC1B4);
const Color kDarkTextColor = Color(0xFF776E65);
const Color kLightTextColor = Color(0xFFF9F6F2);

class TileStyle {
  final Color background;
  final Color text;
  final double fontScale;

  const TileStyle({
    required this.background,
    required this.text,
    this.fontScale = 1.0,
  });
}

String formatTileValue(int value) {
  if (value >= 1048576) {
    return '${value ~/ 1048576}M';
  }
  if (value >= 1024) {
    return '${value ~/ 1024}K';
  }
  return '$value';
}

TileStyle tileStyleForValue(int value) {
  switch (value) {
    case 2:
      return const TileStyle(background: Color(0xFFF2EBE3), text: Color(0xFF5C534A));
    case 4:
      return const TileStyle(background: Color(0xFFB7E4C7), text: Color(0xFF1B4332));
    case 8:
      return const TileStyle(background: Color(0xFFF4A261), text: kLightTextColor);
    case 16:
      return const TileStyle(background: Color(0xFFE63946), text: kLightTextColor);
    case 32:
      return const TileStyle(background: Color(0xFF9B5DE5), text: kLightTextColor);
    case 64:
      return const TileStyle(background: Color(0xFF3A86FF), text: kLightTextColor);
    case 128:
      return const TileStyle(
        background: Color(0xFF00A896),
        text: kLightTextColor,
        fontScale: 0.84,
      );
    case 256:
      return const TileStyle(
        background: Color(0xFFFFBE0B),
        text: Color(0xFF3D2C00),
        fontScale: 0.84,
      );
    case 512:
      return const TileStyle(
        background: Color(0xFFFB5607),
        text: kLightTextColor,
        fontScale: 0.84,
      );
    case 1024:
      return const TileStyle(
        background: Color(0xFFF72585),
        text: kLightTextColor,
        fontScale: 1.0,
      );
    case 2048:
      return const TileStyle(
        background: Color(0xFF1D3557),
        text: Color(0xFFFFD166),
        fontScale: 1.0,
      );
    case 4096:
      return const TileStyle(
        background: Color(0xFF3C3A32),
        text: Color(0xFFFFD166),
        fontScale: 1.0,
      );
    case 8192:
      return const TileStyle(
        background: Color(0xFF6A040F),
        text: kLightTextColor,
        fontScale: 1.0,
      );
    default:
      return const TileStyle(
        background: Color(0xFF240046),
        text: Color(0xFFFFD166),
        fontScale: 0.84,
      );
  }
}

const int kBaseGravityIntervalMs = 1350;
const int kMinGravityIntervalMs = 360;
const int kHardBaseGravityIntervalMs = 1100;
const int kHardMinGravityIntervalMs = 180;

int tileSpeedTier(int highestTile) {
  if (highestTile <= 8) return 0;
  var tier = 0;
  var value = 16;
  while (value <= highestTile) {
    tier++;
    value *= 2;
  }
  return tier;
}

int gravityIntervalMsFor({
  required int level,
  required int highestTile,
  bool hardMode = false,
}) {
  final levelTier = (level - 1).clamp(0, 100);
  if (hardMode) {
    final effectiveTier = levelTier * 2 + tileSpeedTier(highestTile);
    if (effectiveTier <= 0) return kHardBaseGravityIntervalMs;

    final span = kHardBaseGravityIntervalMs - kHardMinGravityIntervalMs;
    final ms = kHardMinGravityIntervalMs +
        (span * math.pow(0.84, effectiveTier)).round();
    return ms.clamp(kHardMinGravityIntervalMs, kHardBaseGravityIntervalMs);
  }

  final effectiveTier = levelTier + tileSpeedTier(highestTile);
  if (effectiveTier <= 0) return kBaseGravityIntervalMs;

  final span = kBaseGravityIntervalMs - kMinGravityIntervalMs;
  final ms =
      kMinGravityIntervalMs + (span * math.pow(0.915, effectiveTier)).round();
  return ms.clamp(kMinGravityIntervalMs, kBaseGravityIntervalMs);
}
