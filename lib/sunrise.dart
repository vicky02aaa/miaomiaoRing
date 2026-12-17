import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';

const cats = ['团子', '薄荷', '星豆', '橘宝', '雪团', '乌米'];
const coats = [
  '团子慢热，喜欢晒太阳',
  '薄荷好奇，爱追新芽',
  '星豆沉稳，喜欢看星星',
  '橘宝活泼，喜欢追尾巴',
  '雪团温柔，喜欢贴贴',
  '乌米机灵，喜欢捉迷藏',
];
const gardens = ['蜜桃晨光', '薄荷山谷', '星糖暮色', '橘子汽水', '雪绒云境', '乌米夜航'];
const dayColors = [
  Color(0xffbc4528),
  Color(0xff11705e),
  Color(0xff6951a7),
  Color(0xffbd4e1d),
  Color(0xff547b9c),
  Color(0xff554668),
];
const nightColors = [
  Color(0xffffaa87),
  Color(0xff80e2c6),
  Color(0xffc8b6ff),
  Color(0xffffb47f),
  Color(0xffb7d9f3),
  Color(0xffd1b9ed),
];

// 间歇播放，离开页面或者系统要求减少动态效果时暂停。
class CatScene extends StatefulWidget {
  final bool dark, motion;
  final int cat, garden;
  final Widget child;
  final VoidCallback? onPet;
  const CatScene(
    this.dark,
    this.cat,
    this.garden,
    this.motion, {
    super.key,
    required this.child,
    this.onPet,
  });
  @override
  State<CatScene> createState() => _CatSceneState();
}

// 手势只改变当前画面，不保存行为记录；不修改闹钟、系统音量或调度。
enum _Interaction { none, tap, stroke, cuddle, idle }

class _CatSceneState extends State<CatScene>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  Timer? timer, stillTimer;
  _Interaction action = _Interaction.none;
  int idleIndex = 0;
  Mood idleMood = Mood.yawn;
  bool dragging = false, rewarded = false, foreground = true;
  double travel = 0, offset = 0;

  bool get enabled =>
      foreground &&
      widget.motion &&
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.of(context);

  void play(_Interaction next) {
    stillTimer?.cancel();
    setState(() => action = next);
    if (!enabled) {
      controller.reset();
      stillTimer = Timer(const Duration(milliseconds: 1700), () {
        if (mounted) setState(() => action = _Interaction.none);
      });
      return;
    }
    controller.duration = Duration(
      milliseconds: next == _Interaction.cuddle
          ? 3000
          : [2600, 1650, 3100, 1800, 2800, 2100][widget.cat],
    );
    controller.forward(from: 0);
  }

  void tap() {
    if (!foreground || !TickerMode.of(context)) return;
    play(_Interaction.tap);
    widget.onPet?.call();
  }

  void cuddle() {
    if (!foreground || !TickerMode.of(context)) return;
    play(_Interaction.cuddle);
    widget.onPet?.call();
  }

  void beginStroke(DragStartDetails _) {
    stillTimer?.cancel();
    controller.stop();
    setState(() {
      dragging = true;
      rewarded = false;
      travel = 0;
      offset = 0;
      action = _Interaction.stroke;
    });
  }

  void stroke(DragUpdateDetails d) {
    if (!dragging) return;
    final dx = d.primaryDelta ?? 0;
    setState(() {
      travel += dx.abs();
      offset = (offset + dx * .07).clamp(-5.0, 5.0);
    });
    // 一次连续抚摸最多一声，手指来回移动不会反复播放。
    if (!rewarded && travel >= 24) {
      rewarded = true;
      widget.onPet?.call();
    }
  }

  void endStroke({bool cancelled = false}) {
    if (!dragging) return;
    final enjoyed = rewarded && !cancelled;
    setState(() {
      dragging = false;
      offset = 0;
      travel = 0;
      rewarded = false;
    });
    if (enjoyed) {
      play(_Interaction.stroke);
    } else {
      controller.reset();
      setState(() => action = _Interaction.none);
    }
  }

  void sync() {
    timer?.cancel();
    stillTimer?.cancel();
    dragging = false;
    offset = 0;
    action = _Interaction.none;
    controller.reset();
    if (!enabled) return;
    timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!controller.isAnimating && !dragging && TickerMode.of(context)) {
        idleMood = idleExpression(widget.cat, DateTime.now().hour, idleIndex++);
        play(_Interaction.idle);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (foreground == active) return;
    setState(() {
      foreground = active;
      sync();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  @override
  void didUpdateWidget(CatScene old) {
    super.didUpdateWidget(old);
    if (old.motion != widget.motion || old.cat != widget.cat) {
      sync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    stillTimer?.cancel();
    controller.dispose();
    super.dispose();
  }

  Mood get expression {
    if (dragging) return rewarded ? Mood.love : Mood.pet;
    if (!enabled) {
      return switch (action) {
        _Interaction.tap => Mood.cheer,
        _Interaction.stroke => Mood.love,
        _Interaction.cuddle => Mood.cuddle,
        _ => Mood.idle,
      };
    }
    final p = controller.value;
    if (p == 0 || p == 1) return Mood.sleep;
    return switch (action) {
      _Interaction.tap =>
        p < .35
            ? Mood.wake
            : p < .83
            ? Mood.cheer
            : Mood.idle,
      _Interaction.stroke => p < .85 ? Mood.love : Mood.idle,
      _Interaction.cuddle => p < .9 ? Mood.cuddle : Mood.idle,
      _Interaction.idle => p > .12 && p < .85 ? idleMood : Mood.idle,
      _ => Mood.idle,
    };
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: cats[widget.cat],
    hint: '轻点叫一声，左右抚摸或长按抱抱',
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: controller,
          child: widget.child,
          builder: (context, child) => CustomPaint(
            painter: Sunrise(
              widget.dark,
              cat: widget.cat,
              garden: widget.garden,
              phase: dragging ? (enabled ? .5 : 0) : controller.value,
              mood: expression,
              petOffset: enabled ? offset : 0,
            ),
            child: Stack(
              children: [
                child!,
                // 只在猫咪所在的右半区捕捉横向滑动。竖向手势仍用于列表滚动。
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final scale = math.min(
                        constraints.maxWidth / 352,
                        constraints.maxHeight / 168,
                      );
                      return Stack(
                        children: [
                          Positioned(
                            right: 0,
                            bottom: 0,
                            width: 174 * scale,
                            height: 133 * scale,
                            child: GestureDetector(
                              key: const ValueKey('cat-petting-zone'),
                              // 从按下位置累计距离，避免漏掉快速横划的首段位移。
                              dragStartBehavior: DragStartBehavior.down,
                              behavior: HitTestBehavior.opaque,
                              onHorizontalDragStart: beginStroke,
                              onHorizontalDragUpdate: stroke,
                              onHorizontalDragEnd: (_) => endStroke(),
                              onHorizontalDragCancel: () =>
                                  endStroke(cancelled: true),
                              onLongPress: cuddle,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// 原创角色的表情由同一个矢量画师绘制，锁屏旧表情保持兼容。
enum Mood {
  idle,
  sleep,
  wake,
  cheer,
  pout,
  pet,
  love,
  cuddle,
  curious,
  yawn,
  stretch,
}

class Sunrise extends CustomPainter {
  final bool dark;
  final int cat, garden;
  final double phase, petOffset;
  final bool portrait;
  final Mood mood;
  const Sunrise(
    this.dark, {
    this.cat = 0,
    this.garden = 0,
    this.phase = 0,
    this.petOffset = 0,
    this.portrait = false,
    this.mood = Mood.idle,
  });
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final area = Offset.zero & size;
    final breath = math.pow(math.sin(math.pi * phase), 2).toDouble();
    final sweep = math.sin(phase * math.pi * 4) * breath;
    final s = portrait
        ? math.min(w / 174, h / 104)
        : math.min(w / 352, h / 168);
    if (!portrait) {
      final sky = (dark
          ? [
              [const Color(0xff383557), const Color(0xff514361)],
              [const Color(0xff173d42), const Color(0xff32605d)],
              [const Color(0xff302e59), const Color(0xff554687)],
              [const Color(0xff493128), const Color(0xff68463a)],
              [const Color(0xff2c3d51), const Color(0xff465d73)],
              [const Color(0xff25202f), const Color(0xff41354c)],
            ]
          : [
              [const Color(0xffffdbbf), const Color(0xffffecd2)],
              [const Color(0xffbce8d7), const Color(0xffe6f6ce)],
              [const Color(0xffded4ff), const Color(0xffffdbe9)],
              [const Color(0xffffd2aa), const Color(0xffffe7bd)],
              [const Color(0xffdcecff), const Color(0xfff5edff)],
              [const Color(0xffd8d0e7), const Color(0xffeee7f2)],
            ])[garden];
      c.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: sky,
          ).createShader(area),
      );
    }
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

    if (!portrait) {
      c.save();
      c.translate(w - 170 * s, h - 173 * s);
      c.scale(s);
      const sun = Color(0xffffbc58),
          cream = Color(0xfffff7dc),
          gold = Color(0xffffdb81);
      oval(
        120,
        55,
        46 + breath * 4,
        46 + breath * 4,
        (dark ? gold : sun).withValues(alpha: .22),
      );
      oval(120, 55, 33, 33, dark ? gold : sun);
      if (dark)
        oval(
          108,
          44,
          29,
          29,
          [
            const Color(0xff4a405f),
            const Color(0xff285253),
            const Color(0xff484077),
            const Color(0xff68483b),
            const Color(0xff42566c),
            const Color(0xff40334c),
          ][garden],
        );
      star(54, 43, 7 + 3 * breath, dark ? gold : Colors.white);
      star(76, 21, 4 + 2 * sweep, cream);
      star(15, 70, 4, cream);
      for (final v in [
        (17.0, 39.0),
        (43.0, 16.0),
        (95.0, 66.0),
        (157.0, 28.0),
      ]) {
        oval(v.$1, v.$2, 1.8, 1.8, cream);
      }
      if (garden == 2) {
        c.save();
        c.rotate(-.12);
        line(
          Path()
            ..moveTo(32, 48)
            ..lineTo(65, 37)
            ..lineTo(88, 57),
          cream,
          1.2,
        );
        for (final v in [(32.0, 48.0), (65.0, 37.0), (88.0, 57.0)])
          star(v.$1, v.$2, 4 + breath, cream);
        c.restore();
      }
      c.translate(-7 * breath, 0);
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
        [
          dark ? const Color(0xff675577) : const Color(0xfff8bc91),
          dark ? const Color(0xff36726b) : const Color(0xff8ecab5),
          dark ? const Color(0xff6a5997) : const Color(0xffb49fdf),
          dark ? const Color(0xff80543e) : const Color(0xffffb17e),
          dark ? const Color(0xff45617b) : const Color(0xffaacce8),
          dark ? const Color(0xff554461) : const Color(0xffb4a1c8),
        ][garden],
      );
      fill(
        Path()
          ..moveTo(0, h - 19)
          ..cubicTo(w * .35, h + 13, w * .75, h - 43, w, h - 24)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        [
          dark ? const Color(0xff786587) : const Color(0xffffcfa5),
          dark ? const Color(0xff529383) : const Color(0xffa9dfbd),
          dark ? const Color(0xff8776bc) : const Color(0xffd5b4ec),
          dark ? const Color(0xff96644d) : const Color(0xffffc58f),
          dark ? const Color(0xff5d7891) : const Color(0xffc5ddf4),
          dark ? const Color(0xff6a5876) : const Color(0xffc7b5d8),
        ][garden],
      );
    }
    c.save();
    if (portrait) {
      c.translate((w - 174 * s) / 2, (h - 104 * s) / 2 - 54 * s);
    } else {
      c.translate(w - 170 * s, h - 173 * s);
    }
    c.scale(s);
    c.translate(petOffset, 0);
    final ink = cat == 5
            ? const Color(0xff251d30)
            : cat == 0
            ? const Color(0xff503633)
            : const Color(0xff343348),
        white = [
          const Color(0xfffff6e6),
          const Color(0xfffff6e6),
          const Color(0xffabb7df),
          const Color(0xffffd89f),
          const Color(0xfff7fbff),
          const Color(0xff898393),
        ][cat],
        ginger = [
          const Color(0xfff39654),
          const Color(0xfffffdf3),
          const Color(0xff737cad),
          const Color(0xffed9145),
          const Color(0xffdbe8f0),
          const Color(0xff494150),
        ][cat],
        black = [
          const Color(0xff645158),
          const Color(0xfffffdf3),
          const Color(0xff737cad),
          const Color(0xffd87b35),
          const Color(0xffeaf2f9),
          const Color(0xff605467),
        ][cat];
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

    c.save();
    if (mood == Mood.cheer || mood == Mood.wake || mood == Mood.stretch) {
      c.translate(0, -[3.0, 7.0, 4.0, 8.0, 2.0, 5.0][cat] * breath);
      if (cat == 1) c.translate(3 * sweep, 0);
    }
    c.translate(0, 149);
    c.scale(
      mood == Mood.stretch ? 1 + .07 * breath : 1.0,
      1 + (mood == Mood.stretch ? .16 : .05) * breath,
    );
    c.translate(0, -149);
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
    // 尾根接后臀，沿后腿向前贴地回弯。尾尖轻扫，根部与躯干共用坐标。
    final flick =
        (mood == Mood.love || mood == Mood.cuddle ? 3.4 : 1.5) * sweep;
    final tip = 103.0 + [1, 4, 0, 2, 5, 3][cat];
    final tail = Path()
      ..moveTo(148, 114)
      ..cubicTo(159, 115, 162, 126, 157, 137)
      ..cubicTo(150, 151, 131, 154, tip, 151 + flick)
      ..cubicTo(tip - 9, 150 + flick, tip - 8, 141 + flick, tip, 140 + flick)
      ..cubicTo(126, 139, 141, 140, 144, 125)
      ..quadraticBezierTo(145, 118, 148, 114)
      ..close();
    fill(tail, ginger);
    c.save();
    c.clipPath(tail);
    oval(tip, 146 + flick, 12, 11, white);
    line(
      Path()
        ..moveTo(122, 137)
        ..lineTo(125, 154)
        ..moveTo(136, 135)
        ..lineTo(142, 151),
      white,
      4,
    );
    c.restore();
    line(
      Path()
        ..moveTo(152, 115)
        ..cubicTo(160, 119, 162, 126, 157, 137)
        ..cubicTo(150, 151, 131, 154, tip, 151 + flick)
        ..cubicTo(tip - 9, 150 + flick, tip - 8, 141 + flick, tip, 140 + flick)
        ..cubicTo(126, 139, 141, 140, 144, 125),
      ink,
      2.8,
    );
    c.restore();
    c.translate(
      [0.0, 2.0, -1.0, 3.0, 1.0, -2.0][cat] * sweep,
      -[4.0, 6.0, 2.0, 7.0, 3.0, 5.0][cat] * breath,
    );
    if (mood == Mood.curious) {
      c.translate(67, 112);
      c.rotate([-.09, .14, -.05, -.16, .08, .12][cat] * breath);
      c.translate(-67, -112);
    }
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
    if (cat == 1) {
      c.save();
      c.translate(66, 81);
      c.rotate(sweep * .18);
      line(
        Path()
          ..moveTo(0, 0)
          ..lineTo(0, -11),
        ink,
        2,
      );
      shape(
        Path()
          ..moveTo(0, -8)
          ..quadraticBezierTo(-16, -6, -15, -20)
          ..quadraticBezierTo(-3, -20, 0, -8),
        const Color(0xff86cf8d),
      );
      shape(
        Path()
          ..moveTo(0, -8)
          ..quadraticBezierTo(3, -23, 17, -19)
          ..quadraticBezierTo(15, -5, 0, -8),
        const Color(0xff57b899),
      );
      c.restore();
    } else if (cat == 2) {
      star(91, 90, 11 + 2 * breath, const Color(0xffffe383));
      star(78, 96, 4, Colors.white);
      oval(67, 125, 18, 10, const Color(0xfff8e8dc));
    }
    if (cat == 3) {
      for (final x in [54.0, 67.0, 80.0]) {
        line(
          Path()
            ..moveTo(x, 78)
            ..quadraticBezierTo(x + 2, 88, 67 + (x - 67) * .65, 94),
          const Color(0xffaf592b),
          3.6,
        );
      }
    } else if (cat == 4) {
      star(94, 94, 8, const Color(0xff9dc6ec));
      star(102, 85, 4, const Color(0xffb6a6e7));
    } else if (cat == 5) {
      oval(67, 126, 19, 11, const Color(0xffb6abbc));
      star(91, 91, 7, const Color(0xfff6c86e));
    }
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
      if (mood == Mood.cheer || mood == Mood.love || mood == Mood.cuddle) {
        line(
          Path()
            ..moveTo(38, 114)
            ..quadraticBezierTo(45, 102, 52, 114),
          ink,
          3.6,
        );
        if (mood == Mood.cheer) star(17, 96, 5, const Color(0xffffb437));
      } else if (mood == Mood.pout) {
        line(
          Path()
            ..moveTo(37, 104)
            ..lineTo(52, 110),
          ink,
          3.6,
        );
        oval(46, 114, 3, 4, ink);
      } else if (mood == Mood.curious) {
        oval(45, 111, 6.5, 8.3, ink);
        oval(43, 108, 2.7, 2.7, Colors.white);
      } else if (mood == Mood.wake ||
          (mood == Mood.idle &&
              phase > .15 &&
              phase < .78 &&
              (phase < .46 || phase > .51))) {
        oval(45, 112, 5.1, 6.4, ink);
        oval(43.5, 110, 1.8, 1.8, Colors.white);
      } else
        line(
          Path()
            ..moveTo(38, 111)
            ..quadraticBezierTo(45, 119, 52, 111),
          ink,
          3.4,
        );
      oval(
        36,
        122,
        mood == Mood.cuddle ? 10 : 7,
        mood == Mood.cuddle ? 5 : 3.7,
        const Color(0xffffbeaa),
      );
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
    if (mood == Mood.sleep) {
      for (int i = 0; i < 2; i++) {
        final x = 129.0 + 16 * i, y = 83.0 - 12 * i;
        line(
          Path()
            ..moveTo(x, y)
            ..relativeLineTo(10, 0)
            ..relativeLineTo(-10, 10)
            ..relativeLineTo(10, 0),
          ink,
          2.3,
        );
      }
    }
    if (mood == Mood.pout) {
      line(
        Path()
          ..moveTo(61, 127)
          ..quadraticBezierTo(67, 121, 73, 127),
        ink,
        2.8,
      );
    } else if (mood == Mood.yawn) {
      oval(67, 126, 8, 7 + 4 * breath, ink);
      oval(67, 130, 4, 3, const Color(0xffff998e));
    } else if (mood == Mood.wake || mood == Mood.cheer) {
      oval(67, 126, 5, mood == Mood.cheer ? 5 : 3 + 3 * breath, ink);
      oval(67, 128, 3, 1.8, const Color(0xffff998e));
    } else
      line(
        Path()
          ..moveTo(60, 122)
          ..quadraticBezierTo(64, 126, 67, 120)
          ..quadraticBezierTo(70, 126, 74, 122),
        ink,
        2.3,
      );
    if (mood == Mood.pet || mood == Mood.love || mood == Mood.cuddle) {
      void heart(double x, double y, double r) {
        fill(
          Path()
            ..moveTo(x, y + r * .8)
            ..cubicTo(
              x - r * 2,
              y - r * .3,
              x - r,
              y - r * 1.35,
              x,
              y - r * .45,
            )
            ..cubicTo(x + r, y - r * 1.35, x + r * 2, y - r * .3, x, y + r * .8)
            ..close(),
          const Color(0xffe96c88),
        );
      }

      heart(128, 67 - 6 * breath, mood == Mood.pet ? 5 : 8);
      if (mood != Mood.pet) heart(151, 86 - 4 * breath, 5.5);
      if (mood == Mood.cuddle) heart(105, 53, 6);
    } else if (mood == Mood.curious) {
      star(130, 67, 8, const Color(0xffffbe5b));
    } else if (mood == Mood.yawn) {
      oval(130, 75, 3 + 2 * breath, 3 + 2 * breath, const Color(0xffbadbec));
      oval(142, 66, 2, 2, const Color(0xffbadbec));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Sunrise oldDelegate) =>
      oldDelegate.dark != dark ||
      cat != oldDelegate.cat ||
      garden != oldDelegate.garden ||
      phase != oldDelegate.phase ||
      mood != oldDelegate.mood ||
      portrait != oldDelegate.portrait ||
      petOffset != oldDelegate.petOffset;
}

// 每隔一次按当地时间活动，间隔中交替展示每只猫的招牌动作。
Mood idleExpression(int cat, int hour, int cycle) {
  if (cycle.isEven)
    return switch (hour) {
      < 6 || >= 22 => Mood.yawn,
      < 10 => Mood.stretch,
      < 18 => Mood.curious,
      _ => Mood.cuddle,
    };
  const traits = [
    [Mood.yawn, Mood.cuddle],
    [Mood.curious, Mood.cheer],
    [Mood.sleep, Mood.stretch],
    [Mood.cheer, Mood.stretch],
    [Mood.cuddle, Mood.love],
    [Mood.curious, Mood.pout],
  ];
  return traits[cat][cycle ~/ 2 % 2];
}
