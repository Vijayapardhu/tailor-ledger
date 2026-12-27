import 'package:flutter/material.dart';
import 'theme.dart';

/// A vintage machine with a coral spool and folded fabric. All coordinates
/// use a 180 x 140 drawing surface, scaled with the available header width.
class MachineArt extends StatelessWidget {
  final double width;
  const MachineArt({super.key, this.width = 155});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * 140 / 180),
      painter: const _Machine(),
    ),
  );
}

class _Machine extends CustomPainter {
  const _Machine();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 180);
    const gold = Color(0xfff7ba63),
        ivory = Color(0xfffff3d6),
        coral = Color(0xffef7855),
        dark = Color(0xff102f30),
        sea = Color(0xff85bcab);
    final p = Paint()..isAntiAlias = true;
    void box(double x, double y, double w, double h, double r, Color color) {
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        p..color = color,
      );
    }

    void dot(double x, double y, double r, Color color) =>
        c.drawCircle(Offset(x, y), r, p..color = color);
    void stroke(Path path, Color color, [double width = 1.4]) {
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color
          ..strokeCap = StrokeCap.round,
      );
    }

    void bar(
      double x,
      double y,
      double a,
      double b,
      Color color, [
      double width = 1.4,
    ]) => stroke(
      Path()
        ..moveTo(x, y)
        ..lineTo(a, b),
      color,
      width,
    );
    c.drawOval(
      const Rect.fromLTWH(12, 115, 159, 12),
      p..color = const Color(0x38102725),
    );
    // Hand wheel and wooden plinth
    dot(135, 63, 24, dark);
    dot(135, 63, 21, gold);
    dot(135, 63, 18, ink);
    for (int i = 0; i < 4; i++) {
      c.save();
      c.translate(135, 63);
      c.rotate(i * .7854);
      bar(0, -18, 0, 18, gold, 2);
      c.restore();
    }
    dot(135, 63, 6, gold);
    box(21, 104, 137, 12, 4, const Color(0xffac5734));
    box(19, 100, 141, 10, 3, gold);
    box(29, 100, 120, 4, 2, ivory);
    // Spool and thread guides
    bar(96, 18, 96, 43, ivory, 2);
    box(88, 23, 16, 14, 2, coral);
    for (int i = 0; i < 4; i++) {
      bar(89, 25 + i * 3, 103, 24 + i * 3, apricot, .8);
    }
    box(86, 21, 20, 3, 1, gold);
    box(86, 36, 20, 3, 1, gold);
    stroke(
      Path()
        ..moveTo(88, 27)
        ..quadraticBezierTo(73, 32, 58, 25)
        ..lineTo(49, 47),
      coral,
      1.3,
    );
    bar(58, 25, 58, 44, gold, 2);
    dot(58, 25, 2.4, ivory);
    // Needle, presser foot and arm
    box(40, 69, 6, 22, 2, sea);
    bar(43, 87, 43, 100, ivory);
    bar(52, 74, 52, 97, sea, 3);
    bar(46, 97, 56, 97, ivory, 2);
    final body = Path()
      ..moveTo(39, 39)
      ..lineTo(116, 39)
      ..quadraticBezierTo(134, 39, 134, 56)
      ..lineTo(134, 88)
      ..quadraticBezierTo(134, 94, 144, 95)
      ..lineTo(144, 101)
      ..lineTo(93, 101)
      ..lineTo(93, 95)
      ..quadraticBezierTo(104, 94, 104, 85)
      ..lineTo(104, 74)
      ..cubicTo(104, 57, 63, 54, 59, 72)
      ..lineTo(57, 78)
      ..lineTo(38, 78)
      ..quadraticBezierTo(31, 76, 31, 49)
      ..quadraticBezierTo(31, 39, 39, 39)
      ..close();
    c.drawPath(body, p..color = ivory);
    stroke(
      Path()
        ..moveTo(39, 44)
        ..lineTo(116, 44)
        ..quadraticBezierTo(129, 44, 129, 56)
        ..lineTo(129, 85),
      gold,
      1.6,
    );
    box(38, 48, 6, 25, 3, gold);
    dot(51, 57, 5, ink);
    dot(51, 57, 2, gold);
    for (int i = 0; i < 3; i++) {
      bar(71 + i * 4, 49, 71 + i * 4, 55, rust, 1.5);
    }
    dot(117, 68, 10, gold);
    dot(117, 68, 7, pine);
    dot(117, 68, 2, ivory);
    box(110, 85, 14, 3, 1, rust);
    // Draped cloth
    final cloth = Path()
      ..moveTo(48, 98)
      ..lineTo(83, 98)
      ..cubicTo(64, 102, 85, 128, 57, 130)
      ..lineTo(10, 130)
      ..cubicTo(38, 118, 15, 98, 48, 98);
    c.drawPath(cloth, p..color = coral);
    stroke(
      Path()
        ..moveTo(58, 99)
        ..cubicTo(40, 102, 59, 120, 34, 129),
      const Color(0xffc95138),
      4,
    );
    for (int i = 0; i < 8; i++) {
      bar(23 + i * 5, 125, 25 + i * 5, 125, ivory, 1);
    }
    for (final v in [
      const Offset(18, 68),
      const Offset(142, 21),
      const Offset(164, 92),
      const Offset(27, 24),
    ]) {
      bar(v.dx - 3, v.dy, v.dx + 3, v.dy, gold);
      bar(v.dx, v.dy - 4, v.dx, v.dy + 4, gold);
    }
  }

  @override
  bool shouldRepaint(_Machine oldDelegate) => false;
}

class Stitch extends StatelessWidget {
  final Color color;
  const Stitch({super.key, this.color = line});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        (box.maxWidth / 9).floor(),
        (_) => Container(width: 5, height: 1.3, color: color),
      ),
    ),
  );
}
