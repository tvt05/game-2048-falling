import 'package:flutter/material.dart';

import '../game/game_constants.dart';
import '../game/game_engine.dart';
import '../game/game_models.dart';

class BoardPainter extends CustomPainter {
  final GameEngine engine;
  final double popProgress; // 0.0 -> 1.0
  final double shakeOffset;
  final double? activeDisplayRow;
  final double? activeDisplayCol;

  BoardPainter({
    required this.engine,
    required this.popProgress,
    this.shakeOffset = 0.0,
    this.activeDisplayRow,
    this.activeDisplayCol,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (shakeOffset != 0.0) {
      canvas.translate(shakeOffset, shakeOffset * 0.5);
    }

    const padding = 10.0;
    const gap = 8.0;
    final cellWidth =
        (size.width - padding * 2 - gap * (kGridCols - 1)) / kGridCols;
    final cellHeight =
        (size.height - padding * 2 - gap * (kGridRows - 1)) / kGridRows;
    final cellSize = cellWidth < cellHeight ? cellWidth : cellHeight;

    final totalGridW = cellSize * kGridCols + gap * (kGridCols - 1);
    final totalGridH = cellSize * kGridRows + gap * (kGridRows - 1);
    final originX = (size.width - totalGridW) / 2;
    final originY = (size.height - totalGridH) / 2;

    // Layer 1: Board container & empty grid cells
    final boardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        originX - padding,
        originY - padding,
        totalGridW + padding * 2,
        totalGridH + padding * 2,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(boardRect, Paint()..color = kBoardBackground);

    final emptyPaint = Paint()..color = kEmptyCellColor;
    for (var r = 0; r < kGridRows; r++) {
      for (var c = 0; c < kGridCols; c++) {
        final rect = _cellRect(originX, originY, cellSize, gap, r, c);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          emptyPaint,
        );
      }
    }

    // Layer 2: Ghost piece (landing preview)
    final active = engine.activeTile;
    if (active != null && engine.phase == GamePhase.falling) {
      final gRow = engine.ghostRow();
      if (gRow >= active.row) {
        final ghostRect =
            _cellRect(originX, originY, cellSize, gap, gRow, active.col);
        final style = tileStyleForValue(active.value);
        canvas.drawRRect(
          RRect.fromRectAndRadius(ghostRect, const Radius.circular(8)),
          Paint()..color = style.background.withValues(alpha: 0.28),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(ghostRect, const Radius.circular(8)),
          Paint()
            ..color = style.background.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }

    // Layer 3: Settled tiles
    final fallT = popProgress < 0.55
        ? Curves.easeOutCubic.transform((popProgress / 0.55).clamp(0.0, 1.0))
        : 1.0;

    for (var r = 0; r < kGridRows; r++) {
      for (var c = 0; c < kGridCols; c++) {
        final val = engine.board[r][c];
        if (val == 0) continue;

        double drawRow = r.toDouble();
        if (fallT < 1.0 && engine.lastTileFalls.isNotEmpty) {
          for (final fall in engine.lastTileFalls) {
            if (fall.col == c && fall.toRow == r) {
              drawRow = fall.fromRow + (fall.toRow - fall.fromRow) * fallT;
              break;
            }
          }
        }

        final rect = _cellRect(originX, originY, cellSize, gap, drawRow, c);
        final pos = CellPos(r, c);
        final isMerged = engine.lastMergedCells.contains(pos);
        final isSwapSelected = engine.swapFirstSelection == pos;

        var scale = 1.0;
        if (isMerged && popProgress < 1.0) {
          // Smooth punchy pop: 1.0 -> 1.28 -> 1.0
          scale = popProgress < 0.45
              ? 1.0 + 0.28 * Curves.easeOutCubic.transform(popProgress / 0.45)
              : 1.28 -
                  0.28 *
                      Curves.easeInOutCubic
                          .transform((popProgress - 0.45) / 0.55);
        }

        _drawTile(
          canvas,
          rect,
          val,
          cellSize,
          scale: scale,
          highlightBorder: isSwapSelected
              ? const Color(0xFF2196F3)
              : (engine.powerUpMode == PowerUpMode.hammer
                  ? const Color(0xFFE53935)
                  : null),
        );
      }
    }

    // Layer 3.5: Merge converging ghosts, flash & shockwave ring
    if (popProgress < 1.0 && engine.lastMergeBursts.isNotEmpty) {
      for (final burst in engine.lastMergeBursts) {
        final targetRect = _cellRect(
          originX,
          originY,
          cellSize,
          gap,
          burst.target.row,
          burst.target.col,
        );

        // Slide source tiles into target during first 55% of animation
        if (popProgress < 0.55) {
          final t = Curves.easeInOutCubic.transform(
            (popProgress / 0.55).clamp(0.0, 1.0),
          );
          for (final src in burst.sources) {
            final srcRect =
                _cellRect(originX, originY, cellSize, gap, src.row, src.col);
            final lerped = Rect.lerp(srcRect, targetRect, t)!;
            _drawTile(
              canvas,
              lerped,
              burst.fromValue,
              cellSize,
              scale: 1.0 - 0.20 * t,
              opacity: 1.0 - t,
            );
          }
        }

        // Expanding glowing ring around merged tile
        final ringT = Curves.easeOutCubic.transform(popProgress.clamp(0.0, 1.0));
        final ringRadius = cellSize * (0.55 + 0.45 * ringT);
        final ringOpacity = (1.0 - ringT).clamp(0.0, 1.0);
        final ringColor = tileStyleForValue(burst.toValue).background;
        canvas.drawCircle(
          targetRect.center,
          ringRadius,
          Paint()
            ..color = ringColor.withValues(alpha: ringOpacity * 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.0 * (1.0 - ringT * 0.6),
        );
      }
    }

    // Layer 3.6: Eliminated lowest-value tiles fade-out animation
    if (popProgress < 1.0 &&
        engine.lastEliminatedValue != null &&
        engine.lastEliminatedCells.isNotEmpty) {
      final t = Curves.easeOutCubic.transform(popProgress.clamp(0.0, 1.0));
      final elimVal = engine.lastEliminatedValue!;
      for (final pos in engine.lastEliminatedCells) {
        final rect =
            _cellRect(originX, originY, cellSize, gap, pos.row, pos.col);
        _drawTile(
          canvas,
          rect,
          elimVal,
          cellSize,
          scale: 1.0 - 0.55 * t,
          opacity: (1.0 - t).clamp(0.0, 1.0),
        );
      }
    }

    // Layer 4: Active falling tile
    if (active != null && engine.phase != GamePhase.gameOver) {
      final drawRow = activeDisplayRow ?? active.row.toDouble();
      final drawCol = activeDisplayCol ?? active.col.toDouble();
      final rect =
          _cellRect(originX, originY, cellSize, gap, drawRow, drawCol);
      _drawTile(canvas, rect, active.value, cellSize);
    }

    // Layer 5: Floating score & combo popups
    if (popProgress < 1.0 && engine.lastPopups.isNotEmpty) {
      for (final popup in engine.lastPopups) {
        final rect =
            _cellRect(originX, originY, cellSize, gap, popup.row, popup.col);
        final dy = -26.0 * popProgress;
        final opacity = (1.0 - popProgress).clamp(0.0, 1.0);
        final tp = TextPainter(
          text: TextSpan(
            text: popup.text,
            style: TextStyle(
              color: (popup.isCombo
                      ? const Color(0xFFFF6F00)
                      : kDarkTextColor)
                  .withValues(alpha: opacity),
              fontSize: popup.isCombo ? 16 : 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            rect.center.dx - tp.width / 2,
            rect.top + dy - tp.height / 2,
          ),
        );
      }
    }

    canvas.restore();
  }

  Rect _cellRect(
    double originX,
    double originY,
    double cellSize,
    double gap,
    num row,
    num col,
  ) {
    final x = originX + col * (cellSize + gap);
    final y = originY + row * (cellSize + gap);
    return Rect.fromLTWH(x, y, cellSize, cellSize);
  }

  void _drawTile(
    Canvas canvas,
    Rect rect,
    int value,
    double cellSize, {
    double scale = 1.0,
    double opacity = 1.0,
    Color? highlightBorder,
  }) {
    final style = tileStyleForValue(value);

    canvas.save();
    if (scale != 1.0) {
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.scale(scale, scale);
      canvas.translate(-rect.center.dx, -rect.center.dy);
    }

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(
      rrect,
      Paint()..color = style.background.withValues(alpha: opacity),
    );

    if (highlightBorder != null) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = highlightBorder.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    final fontSize = cellSize * 0.42 * style.fontScale;
    final tp = TextPainter(
      text: TextSpan(
        text: formatTileValue(value),
        style: TextStyle(
          color: style.text.withValues(alpha: opacity),
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      Offset(
        rect.center.dx - tp.width / 2,
        rect.center.dy - tp.height / 2,
      ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
