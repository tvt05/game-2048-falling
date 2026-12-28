import 'dart:math' as math;

import 'package:flutter/material.dart';

enum PowerUpIconType {
  undo,
  swap,
  hammer,
  drop,
  pause,
  play,
}

class PowerUpIcon extends StatelessWidget {
  final PowerUpIconType type;
  final double size;
  final Color color;
  final Color accentColor;

  const PowerUpIcon({
    super.key,
    required this.type,
    this.size = 24,
    this.color = Colors.white,
    this.accentColor = const Color(0xFFEDC22E),
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PowerUpIconPainter(
        type: type,
        color: color,
        accentColor: accentColor,
      ),
    );
  }
}

class _PowerUpIconPainter extends CustomPainter {
  final PowerUpIconType type;
  final Color color;
  final Color accentColor;

  const _PowerUpIconPainter({
    required this.type,
    required this.color,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case PowerUpIconType.undo:
        _paintUndo(canvas, size);
      case PowerUpIconType.swap:
        _paintSwap(canvas, size);
      case PowerUpIconType.hammer:
        _paintHammer(canvas, size);
      case PowerUpIconType.drop:
        _paintDrop(canvas, size);
      case PowerUpIconType.pause:
        _paintPause(canvas, size);
      case PowerUpIconType.play:
        _paintPlay(canvas, size);
    }
  }

  void _paintUndo(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final arcRect = Rect.fromLTWH(w * 0.22, h * 0.26, w * 0.58, h * 0.54);
    final path = Path()
      ..moveTo(w * 0.26, h * 0.36)
      ..lineTo(w * 0.52, h * 0.26)
      ..arcTo(arcRect, -math.pi * 0.48, math.pi * 1.18, false);
    canvas.drawPath(path, stroke);

    // Arrowhead pointing left-up
    final arrow = Path()
      ..moveTo(w * 0.16, h * 0.38)
      ..lineTo(w * 0.35, h * 0.20)
      ..lineTo(w * 0.38, h * 0.46)
      ..close();
    canvas.drawPath(arrow, Paint()..color = accentColor);
  }

  void _paintSwap(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Two mini tiles swapping places
    final tilePaint = Paint()..color = color;
    final accentPaint = Paint()..color = accentColor;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.12, h * 0.16, w * 0.34, h * 0.34),
        Radius.circular(w * 0.08),
      ),
      tilePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.54, h * 0.50, w * 0.34, h * 0.34),
        Radius.circular(w * 0.08),
      ),
      accentPaint,
    );

    // Curved swap arrows
    final arrowStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.10
      ..strokeCap = StrokeCap.round;

    final topArc = Path()
      ..moveTo(w * 0.54, h * 0.24)
      ..quadraticBezierTo(w * 0.78, h * 0.20, w * 0.76, h * 0.40);
    canvas.drawPath(topArc, arrowStroke);

    final bottomArc = Path()
      ..moveTo(w * 0.46, h * 0.76)
      ..quadraticBezierTo(w * 0.22, h * 0.80, w * 0.24, h * 0.60);
    canvas.drawPath(bottomArc, arrowStroke);
  }

  void _paintHammer(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w * 0.50, h * 0.52);
    canvas.rotate(-math.pi / 4);

    // Handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, h * 0.16),
          width: w * 0.14,
          height: h * 0.48,
        ),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = color.withValues(alpha: 0.92),
    );

    // Hammer head
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -h * 0.14),
          width: w * 0.54,
          height: h * 0.24,
        ),
        Radius.circular(w * 0.07),
      ),
      Paint()..color = color,
    );

    // Metallic strike cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(-w * 0.21, -h * 0.14),
          width: w * 0.12,
          height: h * 0.26,
        ),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = accentColor,
    );
    canvas.restore();

    // Small impact spark
    final sparkPaint = Paint()
      ..color = accentColor
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.14, h * 0.66),
      Offset(w * 0.24, h * 0.66),
      sparkPaint,
    );
    canvas.drawLine(
      Offset(w * 0.19, h * 0.75),
      Offset(w * 0.26, h * 0.70),
      sparkPaint,
    );
  }

  void _paintDrop(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Speed lines above
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.34, h * 0.12),
      Offset(w * 0.34, h * 0.26),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.08),
      Offset(w * 0.50, h * 0.26),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.66, h * 0.12),
      Offset(w * 0.66, h * 0.26),
      linePaint,
    );

    // Falling block
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.48),
          width: w * 0.40,
          height: h * 0.32,
        ),
        Radius.circular(w * 0.08),
      ),
      Paint()..color = color,
    );

    // Downward chevron
    final chevron = Path()
      ..moveTo(w * 0.28, h * 0.72)
      ..lineTo(w * 0.50, h * 0.88)
      ..lineTo(w * 0.72, h * 0.72);
    canvas.drawPath(
      chevron,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintPause(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final barPaint = Paint()..color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.20, w * 0.18, h * 0.60),
        Radius.circular(w * 0.06),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.58, h * 0.20, w * 0.18, h * 0.60),
        Radius.circular(w * 0.06),
      ),
      barPaint,
    );
  }

  void _paintPlay(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.30, h * 0.20)
      ..lineTo(w * 0.78, h * 0.50)
      ..lineTo(w * 0.30, h * 0.80)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _PowerUpIconPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.color != color ||
        oldDelegate.accentColor != accentColor;
  }
}
