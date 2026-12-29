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

TileStyle tileStyleForValue(int value) {
  switch (value) {
    case 2:
      return const TileStyle(background: Color(0xFFEEE4DA), text: kDarkTextColor);
    case 4:
      return const TileStyle(background: Color(0xFFEDE0C8), text: kDarkTextColor);
    case 8:
      return const TileStyle(background: Color(0xFFF2B179), text: kLightTextColor);
    case 16:
      return const TileStyle(background: Color(0xFFF59563), text: kLightTextColor);
    case 32:
      return const TileStyle(background: Color(0xFFF67C5F), text: kLightTextColor);
    case 64:
      return const TileStyle(background: Color(0xFFF65E3B), text: kLightTextColor);
    case 128:
      return const TileStyle(
        background: Color(0xFFEDCF72),
        text: kLightTextColor,
        fontScale: 0.82,
      );
    case 256:
      return const TileStyle(
        background: Color(0xFFEDCC61),
        text: kLightTextColor,
        fontScale: 0.82,
      );
    case 512:
      return const TileStyle(
        background: Color(0xFFEDC850),
        text: kLightTextColor,
        fontScale: 0.82,
      );
    case 1024:
      return const TileStyle(
        background: Color(0xFFEDC53F),
        text: kLightTextColor,
        fontScale: 0.68,
      );
    case 2048:
      return const TileStyle(
        background: Color(0xFFEDC22E),
        text: kLightTextColor,
        fontScale: 0.68,
      );
    default:
      return const TileStyle(
        background: Color(0xFF3C3A32),
        text: kLightTextColor,
        fontScale: 0.60,
      );
  }
}

const int kBaseGravityIntervalMs = 1350;
const int kMinGravityIntervalMs = 360;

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
}) {
  final levelTier = (level - 1).clamp(0, 100);
  final effectiveTier = levelTier + tileSpeedTier(highestTile);
  if (effectiveTier <= 0) return kBaseGravityIntervalMs;

  final span = kBaseGravityIntervalMs - kMinGravityIntervalMs;
  final ms =
      kMinGravityIntervalMs + (span * math.pow(0.915, effectiveTier)).round();
  return ms.clamp(kMinGravityIntervalMs, kBaseGravityIntervalMs);
}
