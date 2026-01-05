import 'package:flutter/material.dart';
import 'dart:math';
import '../../models/rpg_buff.dart';

class RPGDartboardPainter extends CustomPainter {
  final List<BoardBuff> boardBuffs;
  final Map<String, int> opponentDoubles;
  final Map<String, String> opponentNames;

  RPGDartboardPainter({
    required this.boardBuffs,
    required this.opponentDoubles,
    required this.opponentNames,
  });

  static const dartboardOrder = [
    20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final totalRadius = size.width / 2 - 4;

    // EXAKT WIE RAID BOSS - Radien für die Ringe
    final numberRingOuter = totalRadius;
    final numberRingInner = totalRadius * 0.80;
    final outerRingOuter = numberRingInner;
    final outerRingInner = totalRadius * 0.74;
    final middleRingOuter = outerRingInner;
    final middleRingInner = totalRadius * 0.42;
    final innerRingOuter = middleRingInner;
    final innerRingInner = totalRadius * 0.36;
    final centerCircleRadius = totalRadius * 0.15;
    final bullRadius = totalRadius * 0.08;

    // Background - DUNKLER (wie Raid Boss)
    final bgPaint = Paint()..color = const Color(0xFF050A12);
    canvas.drawCircle(center, totalRadius, bgPaint);

    // Äußerer Zahlenring
    final numberRingPaint = Paint()..color = const Color(0xFF0F1820);
    canvas.drawCircle(center, numberRingOuter, numberRingPaint);

    // Innerer Kreis als dunkler Hintergrund
    final centerCirclePaint = Paint()..color = const Color(0xFF1A2430);
    canvas.drawCircle(center, centerCircleRadius, centerCirclePaint);

    // Zeichne alle 20 Segmente
    for (int i = 0; i < dartboardOrder.length; i++) {
      final number = dartboardOrder[i];
      final startAngle = (i * 18 - 99) * pi / 180;
      final sweepAngle = 18 * pi / 180;

      // Standard Dartboard Farben - DUNKLER und KRÄFTIGER
      final isLight = i % 2 == 0;
      final baseColor = isLight ? const Color(0xFF506580) : const Color(0xFF283548);
      final lighterColor = Color.lerp(baseColor, Colors.white, 0.15)!;

      // Äußerer schmaler Ring (DOUBLE) - HELLER
      _drawSegment(canvas, center, outerRingInner, outerRingOuter,
          startAngle, sweepAngle, lighterColor);

      // Mittlerer breiter Ring (SINGLE) - NORMALE FARBE
      _drawSegment(canvas, center, middleRingInner, middleRingOuter,
          startAngle, sweepAngle, baseColor);

      // Innerer schmaler Ring (TRIPLE) - HELLER
      _drawSegment(canvas, center, innerRingInner, innerRingOuter,
          startAngle, sweepAngle, lighterColor);

      // INNERER SINGLE SEKTOR - NORMALE FARBE
      _drawSegment(canvas, center, bullRadius, innerRingInner,
          startAngle, sweepAngle, baseColor);

      // Trennlinien zwischen Segmenten
      final linePaint = Paint()
        ..color = Colors.black54
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(
          center.dx + bullRadius * cos(startAngle),
          center.dy + bullRadius * sin(startAngle),
        ),
        Offset(
          center.dx + numberRingInner * cos(startAngle),
          center.dy + numberRingInner * sin(startAngle),
        ),
        linePaint,
      );

      // Zahlen im Zahlenring
      final textAngle = startAngle + sweepAngle / 2;
      final textRadius = (numberRingInner + numberRingOuter) / 2;
      final textX = center.dx + textRadius * cos(textAngle);
      final textY = center.dy + textRadius * sin(textAngle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: number.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(textX - textPainter.width / 2, textY - textPainter.height / 2),
      );
    }

    // Ring-Grenzen zeichnen
    final ringBorderPaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, numberRingInner, ringBorderPaint);
    canvas.drawCircle(center, outerRingInner, ringBorderPaint);
    canvas.drawCircle(center, middleRingInner, ringBorderPaint);
    canvas.drawCircle(center, innerRingInner, ringBorderPaint);
    canvas.drawCircle(center, bullRadius, ringBorderPaint);

    // Bullseye - mit Outer Bull und Inner Bull
    final outerBullRadius = bullRadius;
    final innerBullRadius = bullRadius * 0.5;

    // Outer Bull (äußerer Ring)
    final outerBullPaint = Paint()
      ..color = const Color(0xFF506580)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, outerBullRadius, outerBullPaint);

    // Inner Bull (innerer Kreis) - Double Bull - heller
    final innerBullColor = Color.lerp(const Color(0xFF506580), Colors.white, 0.15)!;
    final innerBullPaint = Paint()
      ..color = innerBullColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, innerBullRadius, innerBullPaint);

    // Border um Inner Bull
    final innerBullBorderPaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, innerBullRadius, innerBullBorderPaint);

    // Äußerer Border
    final outerBorderPaint = Paint()
      ..color = const Color(0xFF2A3845)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, numberRingOuter - 2, outerBorderPaint);

    // ✅ KORRIGIERT: totalRadius wird jetzt übergeben
    _drawBuffs(canvas, center, totalRadius);
    _drawOpponentDoubles(canvas, center, totalRadius);
  }

  void _drawSegment(Canvas canvas, Offset center, double innerRadius,
      double outerRadius, double startAngle, double sweepAngle, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.arcTo(
      Rect.fromCircle(center: center, radius: outerRadius),
      startAngle,
      sweepAngle,
      false,
    );

    final endAngle = startAngle + sweepAngle;
    path.lineTo(
      center.dx + innerRadius * cos(endAngle),
      center.dy + innerRadius * sin(endAngle),
    );

    path.arcTo(
      Rect.fromCircle(center: center, radius: innerRadius),
      endAngle,
      -sweepAngle,
      false,
    );

    path.close();
    canvas.drawPath(path, paint);
  }

  // ✅ KORRIGIERT: totalRadius als Parameter
  void _drawBuffs(Canvas canvas, Offset center, double totalRadius) {
    for (final buff in boardBuffs) {
      final buffInfo = BuffInfo.buffData[buff.type];
      if (buffInfo == null) continue;

      final position = _getBuffPosition(buff, center, totalRadius);
      if (position == null) continue;

      _drawBuffIcon(canvas, position, buffInfo);
    }
  }

  // ✅ KORRIGIERT: totalRadius als Parameter + RICHTIGE RADIEN
  Offset? _getBuffPosition(BoardBuff buff, Offset center, double totalRadius) {
    if (buff.segment == 25) {
      return center; // Bull
    }

    final segmentIndex = dartboardOrder.indexOf(buff.segment);
    if (segmentIndex == -1) return null;

    final startAngle = (segmentIndex * 18 - 99) * pi / 180;
    final sweepAngle = 18 * pi / 180;
    final angle = startAngle + sweepAngle / 2;

    // ✅ KORRIGIERTE RADIEN (entsprechen den tatsächlichen Ring-Positionen)
    double targetRadius;
    switch (buff.ring) {
      case 'double':
        targetRadius = totalRadius * 0.77;  // Mitte des Double-Rings (zwischen 0.74 und 0.80)
        break;
      case 'triple':
        targetRadius = totalRadius * 0.39;  // Mitte des Triple-Rings (zwischen 0.36 und 0.42)
        break;
      case 'single':
      default:
        targetRadius = totalRadius * 0.58;  // Mitte des breiten Single-Rings (zwischen 0.42 und 0.74)
    }

    return Offset(
      center.dx + targetRadius * cos(angle),
      center.dy + targetRadius * sin(angle),
    );
  }

  void _drawBuffIcon(Canvas canvas, Offset position, BuffInfo buffInfo) {
    // Hintergrund-Kreis
    final bgPaint = Paint()
      ..color = buffInfo.isDebuff
          ? Colors.red.withOpacity(0.8)
          : Colors.green.withOpacity(0.8)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(position, 18, bgPaint);

    // Border
    final borderPaint = Paint()
      ..color = buffInfo.isDebuff ? Colors.red : Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(position, 18, borderPaint);

    // Icon Text
    final textPainter = TextPainter(
      text: TextSpan(
        text: buffInfo.icon,
        style: const TextStyle(fontSize: 20),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  void _drawOpponentDoubles(Canvas canvas, Offset center, double totalRadius) {
    for (final entry in opponentDoubles.entries) {
      final playerId = entry.key;
      final segment = entry.value;
      final playerName = opponentNames[playerId];
      
      if (playerName == null) continue; // ✅ Bulls Eye-Check ENTFERNT
      
      Offset position;
      double angle = 0;
      
      // ✅ NEU: Spezielle Behandlung für Bulls Eye
      if (segment == 25) {
        position = Offset(
          center.dx,
          center.dy + totalRadius * 0.0, // Unterhalb des Bulls Eye
        );
      } else {
        final segmentIndex = dartboardOrder.indexOf(segment);
        if (segmentIndex == -1) continue;
        
        final startAngle = (segmentIndex * 18 - 99) * pi / 180;
        final sweepAngle = 18 * pi / 180;
        angle = startAngle + sweepAngle / 2;
        
        // Double Ring bei 0.77
        final targetRadius = totalRadius * 0.77;
        position = Offset(
          center.dx + targetRadius * cos(angle),
          center.dy + targetRadius * sin(angle),
        );
      }
      
      _drawOpponentMarker(canvas, position, playerName, angle);
    }
  }


  void _drawOpponentMarker(Canvas canvas, Offset position, String name, double angle) {
    // Roter Hintergrund (Rechteck)
    final bgPaint = Paint()
      ..color = Colors.red.withOpacity(0.95)
      ..style = PaintingStyle.fill;

    // KOMPLETTER NAME (nicht nur Initialen)
    final textPainter = TextPainter(
      text: TextSpan(
        text: name,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    textPainter.layout();

    // Rechteck um Text
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: position,
        width: textPainter.width + 12,
        height: textPainter.height + 8,
      ),
      const Radius.circular(6),
    );

    canvas.drawRRect(rect, bgPaint);

    // Border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rect, borderPaint);

    // Text zeichnen
    textPainter.paint(
      canvas,
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(RPGDartboardPainter oldDelegate) {
    return boardBuffs != oldDelegate.boardBuffs ||
        opponentDoubles != oldDelegate.opponentDoubles ||
        opponentNames != oldDelegate.opponentNames;
  }
}

class RPGDartboardDisplay extends StatelessWidget {
  final List<BoardBuff> boardBuffs;
  final Map<String, int> opponentDoubles;
  final Map<String, String> opponentNames;

  const RPGDartboardDisplay({
    Key? key,
    required this.boardBuffs,
    required this.opponentDoubles,
    required this.opponentNames,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: RPGDartboardPainter(
        boardBuffs: boardBuffs,
        opponentDoubles: opponentDoubles,
        opponentNames: opponentNames,
      ),
      child: Container(),
    );
  }
}
