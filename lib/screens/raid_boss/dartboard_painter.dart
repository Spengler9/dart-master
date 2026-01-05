import 'package:flutter/material.dart';
import 'dart:math';
import 'raid_boss_game_screen.dart';

class ModernDartboardPainter extends CustomPainter {
  final List<int> activeSeals;
  final Set<int> brokenSeals;
  final int? critPoint;
  final GamePhase phase;

  ModernDartboardPainter({
    required this.activeSeals,
    required this.brokenSeals,
    this.critPoint,
    required this.phase,
  });

  static const dartboardOrder = [
    20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5
  ];

  // Konstanten für bessere Wartbarkeit
  static const _sealColor = Color(0xFFFFAA33);
  static const _critColor = Color(0xFFFF5050);
  static const _lightSegmentColor = Color(0xFF506580);
  static const _darkSegmentColor = Color(0xFF283548);
  static const _backgroundColor = Color(0xFF050A12);
  static const _numberRingColor = Color(0xFF0F1820);
  static const _centerCircleColor = Color(0xFF1A2430);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final totalRadius = size.width / 2 - 4;

    final radii = _DartboardRadii(totalRadius);

    _drawBackground(canvas, center, totalRadius, radii);
    _drawSegments(canvas, center, radii);
    _drawRingBorders(canvas, center, radii);
    _drawBullseye(canvas, center, radii);
    _drawOuterBorder(canvas, center, totalRadius);
  }

  void _drawBackground(Canvas canvas, Offset center, double totalRadius, _DartboardRadii radii) {
    final bgPaint = Paint()..color = _backgroundColor;
    canvas.drawCircle(center, totalRadius, bgPaint);

    final numberRingPaint = Paint()..color = _numberRingColor;
    canvas.drawCircle(center, radii.numberRingOuter, numberRingPaint);

    final centerCirclePaint = Paint()..color = _centerCircleColor;
    canvas.drawCircle(center, radii.centerCircleRadius, centerCirclePaint);
  }

  void _drawSegments(Canvas canvas, Offset center, _DartboardRadii radii) {
    for (int i = 0; i < dartboardOrder.length; i++) {
      final number = dartboardOrder[i];
      final startAngle = (i * 18 - 99) * pi / 180;
      final sweepAngle = 18 * pi / 180;

      final segmentColors = _getSegmentColors(number, i);
      
      _drawSingleSegment(canvas, center, radii, startAngle, sweepAngle, segmentColors);
      _drawSeparatorLine(canvas, center, radii, startAngle);
      _drawSegmentIcons(canvas, center, radii, number, startAngle, sweepAngle);
      _drawNumber(canvas, center, radii, number, startAngle, sweepAngle);
    }
  }

  _SegmentColors _getSegmentColors(int number, int index) {
    final isSeal = activeSeals.contains(number);
    final isCrit = critPoint == number;

    Color baseColor;
    if (isSeal && phase == GamePhase.mechanic) {
      baseColor = _sealColor;
    } else if (isCrit && phase == GamePhase.dps) {
      baseColor = _critColor;
    } else {
      final isLight = index % 2 == 0;
      baseColor = isLight ? _lightSegmentColor : _darkSegmentColor;
    }

    final lighterColor = Color.lerp(baseColor, Colors.white, 0.15)!;
    
    return _SegmentColors(
      base: baseColor,
      lighter: lighterColor,
      isSeal: isSeal,
      isCrit: isCrit,
    );
  }

  void _drawSingleSegment(
    Canvas canvas,
    Offset center,
    _DartboardRadii radii,
    double startAngle,
    double sweepAngle,
    _SegmentColors colors,
  ) {
    // Double Ring (äußerer Ring) - heller
    _drawSegment(
      canvas, center,
      radii.outerRingInner, radii.outerRingOuter,
      startAngle, sweepAngle,
      colors.lighter,
    );

    // Single Ring (mittlerer Ring) - normale Farbe
    _drawSegment(
      canvas, center,
      radii.middleRingInner, radii.middleRingOuter,
      startAngle, sweepAngle,
      colors.base,
    );

    // Triple Ring (innerer Ring) - heller
    _drawSegment(
      canvas, center,
      radii.innerRingInner, radii.innerRingOuter,
      startAngle, sweepAngle,
      colors.lighter,
    );

    // Innerer Single Sektor - normale Farbe
    _drawSegment(
      canvas, center,
      radii.bullRadius, radii.innerRingInner,
      startAngle, sweepAngle,
      colors.base,
    );
  }

  void _drawSegment(
    Canvas canvas,
    Offset center,
    double innerRadius,
    double outerRadius,
    double startAngle,
    double sweepAngle,
    Color color,
  ) {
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

  void _drawSeparatorLine(Canvas canvas, Offset center, _DartboardRadii radii, double startAngle) {
    final linePaint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(
        center.dx + radii.bullRadius * cos(startAngle),
        center.dy + radii.bullRadius * sin(startAngle),
      ),
      Offset(
        center.dx + radii.numberRingInner * cos(startAngle),
        center.dy + radii.numberRingInner * sin(startAngle),
      ),
      linePaint,
    );
  }

  void _drawSegmentIcons(
    Canvas canvas,
    Offset center,
    _DartboardRadii radii,
    int number,
    double startAngle,
    double sweepAngle,
  ) {
    final angle = startAngle + sweepAngle / 2;
    final iconRadius = radii.middleRingOuter * 0.90;
    final position = Offset(
      center.dx + iconRadius * cos(angle),
      center.dy + iconRadius * sin(angle),
    );

    final isSeal = activeSeals.contains(number);
    final isCrit = critPoint == number;

    if (isSeal && phase == GamePhase.mechanic) {
      _drawColoredLock(canvas, position, 28);
    }

    if (isCrit && phase == GamePhase.dps) {
      _drawSkull(canvas, position, 30);
    }
  }

  void _drawNumber(
    Canvas canvas,
    Offset center,
    _DartboardRadii radii,
    int number,
    double startAngle,
    double sweepAngle,
  ) {
    final textAngle = startAngle + sweepAngle / 2;
    final textRadius = (radii.numberRingInner + radii.numberRingOuter) / 2;
    final position = Offset(
      center.dx + textRadius * cos(textAngle),
      center.dy + textRadius * sin(textAngle),
    );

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
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  void _drawRingBorders(Canvas canvas, Offset center, _DartboardRadii radii) {
    final ringBorderPaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radii.numberRingInner, ringBorderPaint);
    canvas.drawCircle(center, radii.outerRingInner, ringBorderPaint);
    canvas.drawCircle(center, radii.middleRingInner, ringBorderPaint);
    canvas.drawCircle(center, radii.innerRingInner, ringBorderPaint);
    canvas.drawCircle(center, radii.bullRadius, ringBorderPaint);
  }

  void _drawBullseye(Canvas canvas, Offset center, _DartboardRadii radii) {
    final bullIsSeal = activeSeals.contains(25);
    final bullIsCrit = critPoint == 25;

    final outerBullColor = _getBullColor(bullIsSeal, bullIsCrit, false);
    final innerBullColor = _getBullColor(bullIsSeal, bullIsCrit, true);

    // Outer Bull
    final outerBullPaint = Paint()
      ..color = outerBullColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radii.bullRadius, outerBullPaint);

    // Inner Bull
    final innerBullRadius = radii.bullRadius * 0.5;
    final innerBullPaint = Paint()
      ..color = innerBullColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, innerBullRadius, innerBullPaint);

    // Inner Bull Border
    final innerBullBorderPaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, innerBullRadius, innerBullBorderPaint);

    // Icons
    if (bullIsSeal && phase == GamePhase.mechanic) {
      _drawColoredLock(canvas, center, 18);
    }
    if (bullIsCrit && phase == GamePhase.dps) {
      _drawSkull(canvas, center, 20);
    }
  }

  Color _getBullColor(bool isSeal, bool isCrit, bool isInner) {
    if (isSeal && phase == GamePhase.mechanic) {
      return isInner 
          ? Color.lerp(_sealColor, Colors.white, 0.15)! 
          : _sealColor;
    }
    if (isCrit && phase == GamePhase.dps) {
      return isInner 
          ? Color.lerp(_critColor, Colors.white, 0.15)! 
          : _critColor;
    }
    return isInner 
        ? Color.lerp(_lightSegmentColor, Colors.white, 0.15)! 
        : _lightSegmentColor;
  }

  void _drawOuterBorder(Canvas canvas, Offset center, double totalRadius) {
    final outerBorderPaint = Paint()
      ..color = const Color(0xFF2A3845)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, totalRadius - 2, outerBorderPaint);
  }

  void _drawColoredLock(Canvas canvas, Offset position, double size) {
    // Schatten
    final lockShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.6)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    
    canvas.drawCircle(
      Offset(position.dx + 2, position.dy + 2),
      size * 0.5,
      lockShadowPaint,
    );

    // Lock shackle (Bügel)
    _drawLockShackle(canvas, position, size);
    
    // Lock body
    _drawLockBody(canvas, position, size);
    
    // Keyhole
    _drawKeyhole(canvas, position, size);
    
    // Highlights
    _drawLockHighlights(canvas, position, size);
  }

  void _drawLockShackle(Canvas canvas, Offset position, double size) {
    final shacklePaint = Paint()
      ..color = const Color(0xFF808080)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.15
      ..strokeCap = StrokeCap.round;

    final shackleShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.15
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

    final shackleRect = Rect.fromCenter(
      center: Offset(position.dx, position.dy - size * 0.20),
      width: size * 0.50,
      height: size * 0.50,
    );

    canvas.drawArc(
      shackleRect.shift(const Offset(1, 1)),
      pi + 0.3,
      pi - 0.6,
      false,
      shackleShadowPaint,
    );

    canvas.drawArc(
      shackleRect,
      pi + 0.3,
      pi - 0.6,
      false,
      shacklePaint,
    );

    // Glanz
    final shackleHighlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.08
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(position.dx - size * 0.05, position.dy - size * 0.20),
        width: size * 0.45,
        height: size * 0.45,
      ),
      pi + 0.4,
      0.8,
      false,
      shackleHighlightPaint,
    );
  }

  void _drawLockBody(Canvas canvas, Offset position, double size) {
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFCC9933),
          Color(0xFFB8860B),
          Color(0xFF8B6914),
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(position.dx, position.dy + size * 0.05),
          width: size * 0.75,
          height: size * 0.65,
        ),
      )
      ..style = PaintingStyle.fill;

    final bodyShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.5)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final lockBody = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(position.dx, position.dy + size * 0.05),
        width: size * 0.75,
        height: size * 0.65,
      ),
      topLeft: Radius.circular(size * 0.08),
      topRight: Radius.circular(size * 0.08),
      bottomLeft: Radius.circular(size * 0.12),
      bottomRight: Radius.circular(size * 0.12),
    );

    final lockBodyShadow = lockBody.shift(const Offset(2, 2));
    canvas.drawRRect(lockBodyShadow, bodyShadowPaint);
    canvas.drawRRect(lockBody, bodyPaint);

    // Border
    final bodyBorderPaint = Paint()
      ..color = const Color(0xFF664400)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(lockBody, bodyBorderPaint);
  }

  void _drawKeyhole(Canvas canvas, Offset position, double size) {
    final keyholePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    // Oberer Kreis
    canvas.drawCircle(
      Offset(position.dx, position.dy + size * 0.02),
      size * 0.10,
      keyholePaint,
    );

    // Unterer Teil (Trapez)
    final keyholePath = Path()
      ..moveTo(position.dx - size * 0.05, position.dy + size * 0.08)
      ..lineTo(position.dx + size * 0.05, position.dy + size * 0.08)
      ..lineTo(position.dx + size * 0.03, position.dy + size * 0.25)
      ..lineTo(position.dx - size * 0.03, position.dy + size * 0.25)
      ..close();
    canvas.drawPath(keyholePath, keyholePaint);
  }

  void _drawLockHighlights(Canvas canvas, Offset position, double size) {
    final highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(position.dx - size * 0.18, position.dy),
          width: size * 0.12,
          height: size * 0.45,
        ),
        topLeft: Radius.circular(size * 0.06),
        bottomLeft: Radius.circular(size * 0.06),
      ),
      highlightPaint,
    );

    final smallHighlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(position.dx - size * 0.15, position.dy - size * 0.10),
      size * 0.04,
      smallHighlightPaint,
    );
  }

  void _drawSkull(Canvas canvas, Offset position, double size) {
    // Schatten
    final skullShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.6)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawCircle(
      Offset(position.dx + 2, position.dy + 2),
      size * 0.5,
      skullShadowPaint,
    );

    // Schädel Hauptform
    _drawSkullShape(canvas, position, size);
    
    // Augen
    _drawSkullEyes(canvas, position, size);
    
    // Nase
    _drawSkullNose(canvas, position, size);
    
    // Mund und Zähne
    _drawSkullMouth(canvas, position, size);
    
    // Highlights
    _drawSkullHighlights(canvas, position, size);
  }

  void _drawSkullShape(Canvas canvas, Offset position, double size) {
    final skullPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFFFFF),
          const Color(0xFFE0E0E0),
          const Color(0xFFCCCCCC),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(
        Rect.fromCircle(center: position, radius: size * 0.5),
      )
      ..style = PaintingStyle.fill;

    final skullPath = Path();
    skullPath.addArc(
      Rect.fromCenter(
        center: Offset(position.dx, position.dy - size * 0.05),
        width: size * 0.65,
        height: size * 0.65,
      ),
      pi * 0.8,
      pi * 1.4,
    );

    skullPath.lineTo(position.dx + size * 0.25, position.dy + size * 0.25);
    skullPath.quadraticBezierTo(
      position.dx,
      position.dy + size * 0.35,
      position.dx - size * 0.25,
      position.dy + size * 0.25,
    );
    skullPath.close();

    canvas.drawPath(skullPath, skullPaint);

    final outlinePaint = Paint()
      ..color = const Color(0xFF333333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(skullPath, outlinePaint);
  }

  void _drawSkullEyes(Canvas canvas, Offset position, double size) {
    final eyeGlowPaint = Paint()
      ..color = const Color(0xFFFF0000).withOpacity(0.4)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    final eyePaint = Paint()
      ..color = const Color(0xFF1a1a1a)
      ..style = PaintingStyle.fill;

    final pupilPaint = Paint()
      ..color = const Color(0xFFFF3333)
      ..style = PaintingStyle.fill;

    // Linkes Auge
    final leftEyeRect = Rect.fromCenter(
      center: Offset(position.dx - size * 0.14, position.dy - size * 0.08),
      width: size * 0.22,
      height: size * 0.25,
    );
    canvas.drawOval(leftEyeRect, eyeGlowPaint);
    canvas.drawOval(leftEyeRect, eyePaint);
    canvas.drawCircle(
      Offset(position.dx - size * 0.14, position.dy - size * 0.08),
      size * 0.05,
      pupilPaint,
    );

    // Rechtes Auge
    final rightEyeRect = Rect.fromCenter(
      center: Offset(position.dx + size * 0.14, position.dy - size * 0.08),
      width: size * 0.22,
      height: size * 0.25,
    );
    canvas.drawOval(rightEyeRect, eyeGlowPaint);
    canvas.drawOval(rightEyeRect, eyePaint);
    canvas.drawCircle(
      Offset(position.dx + size * 0.14, position.dy - size * 0.08),
      size * 0.05,
      pupilPaint,
    );
  }

  void _drawSkullNose(Canvas canvas, Offset position, double size) {
    final nosePaint = Paint()
      ..color = const Color(0xFF1a1a1a)
      ..style = PaintingStyle.fill;

    final nosePath = Path()
      ..moveTo(position.dx, position.dy + size * 0.18)
      ..lineTo(position.dx - size * 0.10, position.dy + size * 0.05)
      ..quadraticBezierTo(
        position.dx - size * 0.05,
        position.dy + size * 0.02,
        position.dx,
        position.dy + size * 0.05,
      )
      ..quadraticBezierTo(
        position.dx + size * 0.05,
        position.dy + size * 0.02,
        position.dx + size * 0.10,
        position.dy + size * 0.05,
      )
      ..close();

    canvas.drawPath(nosePath, nosePaint);
  }

  void _drawSkullMouth(Canvas canvas, Offset position, double size) {
    final mouthPaint = Paint()
      ..color = const Color(0xFF1a1a1a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final mouthPath = Path()
      ..moveTo(position.dx - size * 0.22, position.dy + size * 0.22)
      ..quadraticBezierTo(
        position.dx,
        position.dy + size * 0.30,
        position.dx + size * 0.22,
        position.dy + size * 0.22,
      );

    canvas.drawPath(mouthPath, mouthPaint);

    // Zähne
    final teethPaint = Paint()
      ..color = const Color(0xFF1a1a1a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (int i = -3; i <= 3; i++) {
      final x = position.dx + i * size * 0.07;
      final yTop = position.dy + size * 0.22 + (i.abs() * size * 0.013);
      final yBottom = yTop + size * 0.08;
      canvas.drawLine(Offset(x, yTop), Offset(x, yBottom), teethPaint);
    }
  }

  void _drawSkullHighlights(Canvas canvas, Offset position, double size) {
    final highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(position.dx - size * 0.12, position.dy - size * 0.20),
      size * 0.08,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(covariant ModernDartboardPainter oldDelegate) {
    return oldDelegate.activeSeals != activeSeals ||
        oldDelegate.brokenSeals != brokenSeals ||
        oldDelegate.critPoint != critPoint ||
        oldDelegate.phase != phase;
  }
}

// Helper-Klassen für bessere Code-Organisation
class _DartboardRadii {
  final double numberRingOuter;
  final double numberRingInner;
  final double outerRingOuter;
  final double outerRingInner;
  final double middleRingOuter;
  final double middleRingInner;
  final double innerRingOuter;
  final double innerRingInner;
  final double centerCircleRadius;
  final double bullRadius;

  _DartboardRadii(double totalRadius)
      : numberRingOuter = totalRadius,
        numberRingInner = totalRadius * 0.80,
        outerRingOuter = totalRadius * 0.80,
        outerRingInner = totalRadius * 0.74,
        middleRingOuter = totalRadius * 0.74,
        middleRingInner = totalRadius * 0.42,
        innerRingOuter = totalRadius * 0.42,
        innerRingInner = totalRadius * 0.36,
        centerCircleRadius = totalRadius * 0.15,
        bullRadius = totalRadius * 0.08;
}

class _SegmentColors {
  final Color base;
  final Color lighter;
  final bool isSeal;
  final bool isCrit;

  const _SegmentColors({
    required this.base,
    required this.lighter,
    required this.isSeal,
    required this.isCrit,
  });
}
