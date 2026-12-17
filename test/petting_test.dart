import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  Sunrise painter(WidgetTester t) => t
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((e) => e.painter)
      .whereType<Sunrise>()
      .single;
  Widget scene(
    VoidCallback meow, {
    bool motion = true,
    bool reduced = false,
    int cat = 3,
  }) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: CatScene(
          false,
          cat,
          0,
          motion,
          onPet: meow,
          child: const SizedBox(width: 352, height: 168),
        ),
      ),
    ),
  );
  final zone = find.byKey(const ValueKey('cat-petting-zone'));

  testWidgets('真实往返抚摸，实时爱心反馈且每次手势最多一次声音', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++));
    final start = t.getCenter(zone);
    final g = await t.startGesture(start);
    await g.moveBy(const Offset(40, 0));
    await t.pump();
    await g.moveBy(const Offset(-45, 0));
    await t.pump();
    expect(painter(t).mood, Mood.love);
    expect(calls, 1);
    for (int i = 0; i < 4; i++) {
      await g.moveBy(Offset(i.isEven ? 35 : -35, 0));
      await t.pump();
    }
    expect(calls, 1);
    await g.up();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(painter(t).mood, Mood.love);
    await t.pump(const Duration(seconds: 3));
    expect(painter(t).mood, Mood.sleep);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('长按抱抱，离开页面后不再计时或自动发声', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++));
    await t.longPress(zone);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(painter(t).mood, Mood.cuddle);
    expect(calls, 1);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 10));
    expect(calls, 1);
  });

  testWidgets('减少动画时仍提供静态反馈，不产生位移或动画', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++, reduced: true));
    final g = await t.startGesture(t.getCenter(zone));
    await g.moveBy(const Offset(40, 0));
    await g.moveBy(const Offset(-45, 0));
    await t.pump();
    expect(painter(t).mood, Mood.love);
    expect(painter(t).petOffset, 0);
    expect(painter(t).phase, 0);
    await g.up();
    await t.pump();
    expect(calls, 1);
    await t.pump(const Duration(seconds: 2));
    expect(painter(t).mood, Mood.idle);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('闲置动作不触发音频，猫咪切换清除当前动作', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++));
    await t.pump(const Duration(seconds: 6));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(
      painter(t).mood,
      idleExpression(painter(t).cat, DateTime.now().hour, 0),
    );
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(
      painter(t).mood,
      idleExpression(painter(t).cat, DateTime.now().hour, 1),
    );
    expect(calls, 0);
    await t.pumpWidget(scene(() => calls++, cat: 5));
    expect(painter(t).mood, Mood.sleep);
    expect(painter(t).cat, 5);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('后台暂停、恢复不会自动播放互动声音', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++));
    await t.longPress(zone);
    await t.pump(const Duration(milliseconds: 300));
    expect(calls, 1);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump(const Duration(seconds: 10));
    expect(painter(t).phase, 0);
    expect(painter(t).mood, Mood.idle);
    expect(calls, 1);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(painter(t).mood, Mood.sleep);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('竖向列表滚动及取消未达阈值的抚摸不会发声', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++));
    final g = await t.startGesture(t.getCenter(zone));
    await g.moveBy(const Offset(0, -90));
    await g.up();
    await t.pump();
    expect(calls, 0);
    final h = await t.startGesture(t.getCenter(zone));
    await h.moveBy(const Offset(19, 0));
    await h.cancel();
    await t.pump();
    expect(calls, 0);
    expect(painter(t).mood, Mood.sleep);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('单次快速横划也能触发抚摸，无需来回移动', (t) async {
    int calls = 0;
    await t.pumpWidget(scene(() => calls++));
    final g = await t.startGesture(t.getCenter(zone));
    await g.moveBy(const Offset(48, 0));
    await g.up();
    await t.pump();
    expect(calls, 1);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
