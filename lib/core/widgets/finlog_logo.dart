import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Vector implementation of the FinLog brand logo harmonized with the app's
/// Deep Teal palette (`AppTheme.primarySeed`).
class FinLogLogo extends StatelessWidget {
  const FinLogLogo({
    super.key,
    this.size = 96,
    this.showBackground = true,
    this.borderRadius,
    this.markScale,
  });

  final double size;
  final bool showBackground;
  final double? borderRadius;
  final double? markScale;

  // Harmonized FinLog Teal Palette
  static const Color bgTop = Color(0xFF0A2A29);
  static const Color bgBottom = Color(0xFF0F4441);
  static const Color walletBody = Color(0xFF165C57);
  static const Color walletTopLeft = Color(0xFF0D9488);
  static const Color walletTopRight = Color(0xFF14B8A6);
  static const Color arrowColor = Color(0xFF2DD4BF);
  static const Color claspColor = Color(0xFF5EEAD4);
  static const Color dotColor = Color(0xFF0A2A29);

  @override
  Widget build(BuildContext context) {
    final effectiveScale = markScale ?? (showBackground ? 1.08 : 1.32);
    final radius = borderRadius ?? (size * 0.24);

    final painted = CustomPaint(
      size: Size.square(size),
      painter: _FinLogLogoPainter(
        showBackground: showBackground,
        scale: effectiveScale,
      ),
    );

    if (!showBackground) {
      return SizedBox.square(dimension: size, child: painted);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(dimension: size, child: painted),
    );
  }
}

class _FinLogLogoPainter extends CustomPainter {
  const _FinLogLogoPainter({
    required this.showBackground,
    required this.scale,
  });

  final bool showBackground;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final rect = Offset.zero & size;

    if (showBackground) {
      final bgPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [FinLogLogo.bgTop, FinLogLogo.bgBottom],
        ).createShader(rect);
      canvas.drawRect(rect, bgPaint);
    }

    // Wallet geometry centered on canvas
    final ww = 0.56 * s * scale;
    final wh = 0.43 * s * scale;
    final wx = (size.width - ww) / 2 - (0.01 * s * scale);
    final wy = (size.height - wh) / 2;
    final wr = 0.088 * s * scale;
    final lidH = 0.275 * wh;

    final walletRect = Rect.fromLTWH(wx, wy, ww, wh);
    final walletRRect = RRect.fromRectAndRadius(
      walletRect,
      Radius.circular(wr),
    );

    // 1. Wallet body
    final bodyPaint = Paint()
      ..color = FinLogLogo.walletBody
      ..isAntiAlias = true;
    canvas.drawRRect(walletRRect, bodyPaint);

    // 2. Top teal strip clipped to wallet top region
    canvas.save();
    canvas.clipRRect(walletRRect);
    final topRect = Rect.fromLTWH(wx - 1, wy - 1, ww + 2, lidH + 1);
    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [FinLogLogo.walletTopLeft, FinLogLogo.walletTopRight],
      ).createShader(Rect.fromLTWH(wx, wy, ww, lidH))
      ..isAntiAlias = true;
    canvas.drawRect(topRect, topPaint);
    canvas.restore();

    // 3. Growth arrow inside wallet body (two bold diagonal bars + crisp head)
    final arrowPaint = Paint()
      ..color = FinLogLogo.arrowColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final thickness = 0.092 * ww;

    // Left lower diagonal bar
    _drawThickSegment(
      canvas,
      Offset(wx + 0.21 * ww, wy + 0.80 * wh),
      Offset(wx + 0.34 * ww, wy + 0.56 * wh),
      thickness,
      arrowPaint,
    );

    // Right rising shaft
    _drawThickSegment(
      canvas,
      Offset(wx + 0.43 * ww, wy + 0.70 * wh),
      Offset(wx + 0.65 * ww, wy + 0.315 * wh),
      thickness,
      arrowPaint,
    );

    // Arrowhead flush with top strip
    final headPath = Path()
      ..moveTo(wx + 0.688 * ww, wy + lidH)
      ..lineTo(wx + 0.515 * ww, wy + lidH)
      ..lineTo(wx + 0.688 * ww, wy + 0.505 * wh)
      ..close();
    canvas.drawPath(headPath, arrowPaint);

    // 4. Right clasp protruding over right wallet edge
    final cx = wx + 0.625 * ww;
    final cy = wy + 0.365 * wh;
    final cw = 0.405 * ww;
    final ch = 0.365 * wh;
    final cr = 0.044 * s * scale;
    final claspPaint = Paint()
      ..color = FinLogLogo.claspColor
      ..isAntiAlias = true;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx, cy, cw, ch),
        Radius.circular(cr),
      ),
      claspPaint,
    );

    // 5. Snap button dot inside clasp
    final dotRadius = 0.044 * ww;
    final dotCenter = Offset(cx + 0.40 * cw, cy + 0.50 * ch);
    final dotPaint = Paint()
      ..color = FinLogLogo.dotColor
      ..isAntiAlias = true;
    canvas.drawCircle(dotCenter, dotRadius, dotPaint);
  }

  void _drawThickSegment(
    Canvas canvas,
    Offset p1,
    Offset p2,
    double thickness,
    Paint paint,
  ) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final length = math.sqrt(dx * dx + dy * dy);
    if (length == 0) return;

    final nx = -dy / length * (thickness / 2);
    final ny = dx / length * (thickness / 2);

    final path = Path()
      ..moveTo(p1.dx + nx, p1.dy + ny)
      ..lineTo(p2.dx + nx, p2.dy + ny)
      ..lineTo(p2.dx - nx, p2.dy - ny)
      ..lineTo(p1.dx - nx, p1.dy - ny)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FinLogLogoPainter oldDelegate) {
    return oldDelegate.showBackground != showBackground ||
        oldDelegate.scale != scale;
  }
}
