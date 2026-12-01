import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Custom vector brand logo for TIX featuring a golden ticket stub emblem
/// combined with the bold TIX wordmark, crisp at any size.
class TixLogo extends StatelessWidget {
  final double size;
  final bool showContainer;
  final bool iconOnly;

  const TixLogo({
    super.key,
    this.size = 40,
    this.showContainer = true,
    this.iconOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final logoPaint = CustomPaint(
      size: Size.square(size),
      painter: _TixLogoPainter(iconOnly: iconOnly),
    );

    if (!showContainer) {
      return logoPaint;
    }

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E212B), Color(0xFF0E0F13)],
        ),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: CustomPaint(
        painter: _TixLogoPainter(iconOnly: iconOnly),
      ),
    );
  }
}

class _TixLogoPainter extends CustomPainter {
  final bool iconOnly;

  const _TixLogoPainter({required this.iconOnly});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFF5D77F),
        Color(0xFFD4AF37),
        Color(0xFFB38718),
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final goldPaint = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.fill;

    final darkCutoutPaint = Paint()
      ..color = AppTheme.backgroundColor
      ..style = PaintingStyle.fill;

    final darkStrokePaint = Paint()
      ..color = AppTheme.backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.032;

    // 1. Ticket stub (tilted -11 degrees)
    canvas.save();
    canvas.translate(w * 0.5, iconOnly ? h * 0.5 : h * 0.34);
    canvas.rotate(-11 * math.pi / 180);

    final ticketW = iconOnly ? w * 0.82 : w * 0.66;
    final ticketH = iconOnly ? h * 0.44 : h * 0.31;
    final ticketRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: ticketW, height: ticketH),
      Radius.circular(w * 0.05),
    );

    final notchRadius = ticketH * 0.24;
    final ticketPath = Path()..addRRect(ticketRect);
    final notchLeft = Path()
      ..addOval(Rect.fromCircle(center: Offset(-ticketW * 0.5, 0), radius: notchRadius));
    final notchRight = Path()
      ..addOval(Rect.fromCircle(center: Offset(ticketW * 0.5, 0), radius: notchRadius));

    final carvedTicket = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, ticketPath, notchLeft),
      notchRight,
    );
    canvas.drawPath(carvedTicket, goldPaint);

    // Perforation line on stub left
    canvas.drawLine(
      Offset(-ticketW * 0.24, -ticketH * 0.36),
      Offset(-ticketW * 0.24, ticketH * 0.36),
      darkStrokePaint,
    );

    // Inner ticket border
    final innerFrame = Rect.fromCenter(
      center: Offset(ticketW * 0.08, 0),
      width: ticketW * 0.52,
      height: ticketH * 0.62,
    );
    canvas.drawRect(innerFrame, darkStrokePaint..strokeWidth = w * 0.024);

    // Star inside ticket
    final starPath = _buildStarPath(
      center: Offset(ticketW * 0.08, 0),
      outerRadius: ticketH * 0.20,
      innerRadius: ticketH * 0.085,
    );
    canvas.drawPath(starPath, darkCutoutPaint);

    canvas.restore();

    if (iconOnly) return;

    // 2. Subtle gold swoosh under ticket
    final swooshPath = Path()
      ..moveTo(w * 0.42, h * 0.54)
      ..quadraticBezierTo(w * 0.78, h * 0.58, w * 0.74, h * 0.44)
      ..quadraticBezierTo(w * 0.84, h * 0.57, w * 0.64, h * 0.61)
      ..quadraticBezierTo(w * 0.50, h * 0.62, w * 0.42, h * 0.54)
      ..close();
    canvas.drawPath(swooshPath, goldPaint);

    // 3. Geometric TIX wordmark
    final whitePaint = Paint()
      ..color = AppTheme.textPrimary
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(w * 0.5, h * 0.76);
    canvas.skew(-0.18, 0);

    final letterH = h * 0.26;
    final topY = -letterH * 0.5;
    final botY = letterH * 0.5;
    final strokeW = w * 0.072;

    // T
    canvas.drawRect(
      Rect.fromLTRB(-w * 0.38, topY, -w * 0.13, topY + strokeW * 0.85),
      whitePaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(-w * 0.285, topY, -w * 0.215, botY),
      whitePaint,
    );

    // I
    canvas.drawRect(
      Rect.fromLTRB(-w * 0.085, topY, -w * 0.015, botY),
      whitePaint,
    );

    // X (white leg + gold accent leg)
    final x1 = Path()
      ..moveTo(w * 0.04, topY)
      ..lineTo(w * 0.125, topY)
      ..lineTo(w * 0.34, botY)
      ..lineTo(w * 0.255, botY)
      ..close();
    canvas.drawPath(x1, whitePaint);

    final x2 = Path()
      ..moveTo(w * 0.26, topY)
      ..lineTo(w * 0.35, topY)
      ..lineTo(w * 0.12, botY)
      ..lineTo(w * 0.03, botY)
      ..close();
    canvas.drawPath(x2, goldPaint);

    canvas.restore();
  }

  Path _buildStarPath({
    required Offset center,
    required double outerRadius,
    required double innerRadius,
  }) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? outerRadius : innerRadius;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _TixLogoPainter oldDelegate) =>
      oldDelegate.iconOnly != iconOnly;
}
