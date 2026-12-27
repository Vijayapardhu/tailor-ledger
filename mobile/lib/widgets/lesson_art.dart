import 'package:flutter/material.dart';
import 'studio_art.dart';
import 'theme.dart';

enum Lesson { language, name, tap, hold }

class LessonArt extends StatelessWidget {
  final Lesson lesson;
  const LessonArt(this.lesson, {super.key});
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(30),
        ),
        child: FittedBox(
          child: SizedBox(
            width: 320,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _Illustration(lesson)),
                ),
                if (lesson == Lesson.language) const MachineArt(width: 186),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Illustration extends CustomPainter {
  final Lesson lesson;
  const _Illustration(this.lesson);
  @override
  bool shouldRepaint(_Illustration old) => old.lesson != lesson;
  @override
  void paint(Canvas c, Size size) {
    const gold = Color(0xfff8b64e),
        coral = Color(0xfff17a55),
        cream = Color(0xfffff1d2),
        sea = Color(0xff77bdaa);
    final p = Paint();
    void box(double x, double y, double w, double h, double r, Color color) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          p..color = color,
        );
    void dot(double x, double y, double r, Color color) =>
        c.drawCircle(Offset(x, y), r, p..color = color);
    for (final o in const [
      Offset(43, 63),
      Offset(254, 32),
      Offset(278, 119),
      Offset(79, 144),
    ]) {
      box(o.dx - 6, o.dy - 1, 12, 2, 1, gold);
      box(o.dx - 1, o.dy - 6, 2, 12, 1, gold);
      dot(320 - o.dx, 160 - o.dy, 2, sea);
    }
    if (lesson == Lesson.language) {
      for (final x in [24.0, 245.0]) {
        final y = x < 100 ? 15.0 : 56.0;
        box(x, y, 48, 30, 14, x < 100 ? sea : coral);
        box(x + 10, y + 24, 8, 11, 3, x < 100 ? sea : coral);
        for (var i = 0; i < 3; i++) {
          dot(x + 14 + i * 10, y + 15, 2.5, ink);
        }
      }
    } else if (lesson == Lesson.name) {
      c.save();
      c.translate(153, 88);
      c.rotate(-.12);
      box(-85, -58, 170, 126, 10, sea);
      box(-85, -63, 170, 125, 10, coral);
      for (final x in [-80.0, 1.0]) {
        box(x, -60, 79, 116, 6, cream);
        for (var i = 0; i < 6; i++) {
          box(x + 11, -10 + i * 10, 56, 2, 1, sea);
        }
      }
      dot(-41, -40, 8, coral);
      box(-55, -30, 28, 8, 5, coral);
      box(13, -42, 52, 6, 3, ink);
      box(13, -30, 36, 4, 2, gold);
      box(12, 36, 12, 36, 1, gold);
      c.restore();
      c.save();
      c.translate(187, 107);
      c.rotate(.63);
      box(-9, -105, 18, 99, 4, gold);
      box(-9, -105, 18, 14, 4, coral);
      box(-9, -91, 18, 6, 1, ink);
      c.drawPath(
        Path()
          ..moveTo(-9, -8)
          ..lineTo(9, -8)
          ..lineTo(0, 10)
          ..close(),
        p..color = apricot,
      );
      dot(0, 8, 3, ink);
      c.restore();
    } else {
      final hold = lesson == Lesson.hold;
      dot(150, 90, 71, Colors.white);
      dot(150, 90, 60, pine);
      box(135, 49, 30, 52, 15, cream);
      for (var i = 0; i < 3; i++) {
        box(135, 63 + 9.0 * i, 10, 3, 1, pine);
      }
      c.drawArc(
        const Rect.fromLTWH(124, 58, 52, 54),
        0,
        3.142,
        false,
        Paint()
          ..color = cream
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      box(147, 111, 6, 16, 2, cream);
      box(134, 125, 32, 5, 2, cream);
      for (var i = 0; i < 5; i++) {
        final h = [18.0, 38.0, 61.0, 32.0, 15.0][i];
        box(29 + i * 10, 90 - h / 2, 6, h, 3, sea);
      }
      c.save();
      c.translate(hold ? 182 : 200, hold ? 79 : 89);
      c.rotate(-.6);
      c.scale(.86);
      if (!hold) {
        box(-2, -26, 4, 15, 2, coral);
        box(-22, -8, 12, 4, 2, coral);
        box(10, -8, 12, 4, 2, coral);
      }
      box(-10, 0, 20, 73, 10, apricot);
      for (var i = 0; i < 3; i++) {
        box(10.0 + i * 16, 29.0 + i * 6, 17, 49, 8, apricot);
      }
      box(-21, 50, 80, 50, 22, apricot);
      box(-18, 91, 71, 20, 6, coral);
      c.restore();
    }
  }
}
