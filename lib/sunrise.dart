import 'dart:math' as math;
import 'package:flutter/material.dart';

// 将天空、卷尾和三花猫分层绘制，让不同屏幕上的猫保持相同比例。
class Sunrise extends CustomPainter {
  final bool dark;
  const Sunrise(this.dark);
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final area = Offset.zero & size;
    final sky = dark
        ? [const Color(0xff383557), const Color(0xff514361)]
        : [const Color(0xffffdbbf), const Color(0xffffecd2)];
    c.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: sky,
        ).createShader(area),
    );
    final paint = Paint()
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void fill(Path p, Color col) {
      c.drawPath(
        p,
        paint
          ..style = PaintingStyle.fill
          ..color = col,
      );
    }

    void line(Path p, Color col, [double width = 2.6]) {
      c.drawPath(
        p,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = col,
      );
    }

    void oval(double x, double y, double rx, double ry, Color col) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        paint
          ..style = PaintingStyle.fill
          ..color = col,
      );
    }

    void star(double x, double y, double r, Color col) {
      fill(
        Path()
          ..moveTo(x, y - r)
          ..quadraticBezierTo(x + r * .1, y - r * .09, x + r * .75, y)
          ..quadraticBezierTo(x + r * .1, y + r * .09, x, y + r)
          ..quadraticBezierTo(x - r * .1, y + r * .09, x - r * .75, y)
          ..quadraticBezierTo(x - r * .1, y - r * .09, x, y - r),
        col,
      );
    }

    c.save();
    final s = math.min(w / 352, h / 168);
    c.translate(w - 170 * s, h - 173 * s);
    c.scale(s);
    const sun = Color(0xffffbc58),
        cream = Color(0xfffff7dc),
        gold = Color(0xffffdb81);
    oval(120, 55, 46, 46, (dark ? gold : sun).withValues(alpha: .22));
    oval(120, 55, 33, 33, dark ? gold : sun);
    if (dark) oval(108, 44, 29, 29, const Color(0xff4a405f));
    star(54, 43, 7, dark ? gold : Colors.white);
    star(76, 21, 4, cream);
    star(15, 70, 4, cream);
    for (final v in [(17.0, 39.0), (43.0, 16.0), (95.0, 66.0), (157.0, 28.0)]) {
      oval(v.$1, v.$2, 1.8, 1.8, cream);
    }
    final cloud = dark ? const Color(0xff796993) : const Color(0xfffff5de);
    fill(
      Path()
        ..moveTo(94, 75)
        ..quadraticBezierTo(96, 68, 108, 69)
        ..cubicTo(112, 54, 137, 56, 139, 68)
        ..quadraticBezierTo(159, 66, 163, 75)
        ..close(),
      cloud,
    );
    c.restore();
    fill(
      Path()
        ..moveTo(0, h - 12)
        ..cubicTo(w * .34, h - 1, w * .63, h - 36, w, h - 51)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      dark ? const Color(0xff675577) : const Color(0xfff8bc91),
    );
    fill(
      Path()
        ..moveTo(0, h - 19)
        ..cubicTo(w * .35, h + 13, w * .75, h - 43, w, h - 24)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      dark ? const Color(0xff786587) : const Color(0xffffcfa5),
    );
    c.save();
    c.translate(w - 170 * s, h - 173 * s);
    c.scale(s);
    const ink = Color(0xff503633),
        white = Color(0xfffff6e6),
        ginger = Color(0xfff39654),
        black = Color(0xff645158);
    oval(
      90,
      151,
      74,
      9,
      dark ? const Color(0x80301d35) : const Color(0x36ad512e),
    );
    void shape(Path p, Color col) {
      fill(p, col);
      line(p, ink, 2.8);
    }

    shape(
      Path()
        ..moveTo(84, 92)
        ..cubicTo(115, 71, 157, 94, 155, 128)
        ..quadraticBezierTo(151, 149, 120, 149)
        ..lineTo(60, 148)
        ..close(),
      ginger,
    );
    line(
      Path()
        ..moveTo(120, 90)
        ..lineTo(117, 101)
        ..moveTo(131, 94)
        ..lineTo(127, 105),
      ink,
      5,
    );
    shape(
      Path()
        ..moveTo(100, 134)
        ..cubicTo(155, 140, 128, 105, 154, 111)
        ..cubicTo(180, 120, 146, 165, 94, 147)
        ..close(),
      white,
    );
    line(
      Path()
        ..moveTo(132, 132)
        ..lineTo(142, 143)
        ..moveTo(141, 124)
        ..lineTo(154, 131),
      ginger,
      6,
    );
    final head = Path()
      ..moveTo(26, 98)
      ..lineTo(25, 72)
      ..quadraticBezierTo(25, 64, 33, 68)
      ..lineTo(54, 81)
      ..quadraticBezierTo(67, 77, 81, 82)
      ..lineTo(101, 70)
      ..quadraticBezierTo(109, 65, 109, 74)
      ..lineTo(108, 99)
      ..cubicTo(130, 136, 102, 148, 68, 148)
      ..cubicTo(24, 148, 7, 129, 26, 98)
      ..close();
    fill(head, white);
    c.save();
    c.clipPath(head);
    fill(
      Path()
        ..moveTo(19, 60)
        ..lineTo(60, 63)
        ..quadraticBezierTo(66, 105, 21, 109)
        ..close(),
      ginger,
    );
    fill(
      Path()
        ..moveTo(72, 60)
        ..lineTo(115, 62)
        ..lineTo(116, 106)
        ..quadraticBezierTo(75, 107, 72, 60),
      black,
    );
    c.restore();
    line(head, ink, 2.8);
    for (final x in [0, 1]) {
      c.save();
      if (x == 1) {
        c.translate(134, 0);
        c.scale(-1, 1);
      }
      fill(
        Path()
          ..moveTo(31, 77)
          ..lineTo(45, 87)
          ..lineTo(32, 93)
          ..close(),
        const Color(0xffffb09d),
      );
      line(
        Path()
          ..moveTo(38, 111)
          ..quadraticBezierTo(45, 119, 52, 111),
        ink,
        3.4,
      );
      oval(36, 122, 7, 3.7, const Color(0xffffbeaa));
      line(
        Path()
          ..moveTo(25, 118)
          ..lineTo(13, 115)
          ..moveTo(25, 124)
          ..lineTo(12, 126),
        ink,
        1.8,
      );
      shape(
        Path()
          ..moveTo(36, 148)
          ..cubicTo(35, 134, 61, 134, 60, 148)
          ..cubicTo(60, 154, 36, 155, 36, 148)
          ..close(),
        white,
      );
      line(
        Path()
          ..moveTo(43, 149)
          ..lineTo(43, 152)
          ..moveTo(49, 149)
          ..lineTo(49, 152),
        ink,
        1.4,
      );
      c.restore();
    }
    line(
      Path()
        ..moveTo(64, 117)
        ..lineTo(70, 117)
        ..lineTo(67, 120)
        ..close(),
      ink,
      2.3,
    );
    line(
      Path()
        ..moveTo(60, 122)
        ..quadraticBezierTo(64, 126, 67, 120)
        ..quadraticBezierTo(70, 126, 74, 122),
      ink,
      2.3,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(Sunrise oldDelegate) => oldDelegate.dark != dark;
}
