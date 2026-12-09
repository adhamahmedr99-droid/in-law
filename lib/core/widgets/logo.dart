import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The in law mark: an "i" and an "n" built from a column and an arch,
/// a portico seen as lettering. The dot of the "i" is the single gold accent.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40, this.framed = true, this.ink});
  final double size;
  final bool framed;
  final Color? ink;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MarkPainter(framed: framed, ink: ink ?? Brand.ivory)),
      );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.framed, required this.ink});
  final bool framed;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    if (framed) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.22)),
        Paint()..color = Brand.deepNavy,
      );
    }
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.085
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;
    Offset p(double x, double y) => Offset(x * s, y * s);
    // i
    canvas.drawLine(p(0.27, 0.45), p(0.27, 0.76), stroke);
    canvas.drawCircle(p(0.27, 0.28), s * 0.062, Paint()..color = Brand.gold);
    // n
    final path = Path()
      ..moveTo(0.47 * s, 0.76 * s)
      ..lineTo(0.47 * s, 0.56 * s)
      ..arcTo(Rect.fromCircle(center: p(0.60, 0.56), radius: 0.13 * s), math.pi, math.pi, false)
      ..lineTo(0.73 * s, 0.76 * s);
    canvas.drawPath(path, stroke);
    // stylobate: the step the letters stand on
    canvas.drawRect(Rect.fromLTRB(0.20 * s, 0.805 * s, 0.80 * s, 0.845 * s), Paint()..color = Brand.gold);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.ink != ink || old.framed != framed;
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.size = 40, this.showWord = true});
  final double size;
  final bool showWord;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size),
        if (showWord) ...[
          SizedBox(width: size * 0.3),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text('in law',
                style: TextStyle(
                    fontFamily: AppTheme.display,
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.62,
                    height: 1.2,
                    color: c.text)),
          ),
        ],
      ],
    );
  }
}
