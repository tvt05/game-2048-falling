import 'package:flutter/material.dart';

import '../game/game_constants.dart';
import '../game/game_engine.dart';
import '../game/game_models.dart';

class BoardPainter extends CustomPainter {
  final GameEngine engine;
  final double popProgress; // 0.0 -> 1.0
  final double shakeOffset;

  BoardPainter({
    required this.engine,
    required this.popProgress,
    this.shakeOffset = 0.0,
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
    for (var r = 0; r < kGridRows; r++) {
      for (var c = 0; c < kGridCols; c++) {
        final val = engine.board[r][c];
        if (val == 0) continue;
        final rect = _cellRect(originX, originY, cellSize, gap, r, c);
        final pos = CellPos(r, c);
        final isMerged = engine.lastMergedCells.contains(pos);
        final isSwapSelected = engine.swapFirstSelection == pos;

        var scale = 1.0;
        if (isMerged && popProgress < 1.0) {
          // 1.0 -> 1.18 -> 1.0
          scale = popProgress < 0.5
              ? 1.0 + 0.18 * (popProgress * 2)
              : 1.18 - 0.18 * ((popProgress - 0.5) * 2);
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

    // Layer 4: Active falling tile
    if (active != null && engine.phase != GamePhase.gameOver) {
      final rect =
          _cellRect(originX, originY, cellSize, gap, active.row, active.col);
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
    int row,
    int col,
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
    canvas.drawRRect(rrect, Paint()..color = style.background);

    if (highlightBorder != null) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = highlightBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    final fontSize = cellSize * 0.42 * style.fontScale;
    final tp = TextPainter(
      text: TextSpan(
        text: '$value',
        style: TextStyle(
          color: style.text,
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
