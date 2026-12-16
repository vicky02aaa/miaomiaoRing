import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  testWidgets('轻触唤醒、开心后入睡，系统减少动画时保持静态', (t) async {
    Widget scene(bool disabled) => MediaQuery(
      data: MediaQueryData(disableAnimations: disabled),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: CatScene(
          false,
          0,
          0,
          true,
          child: SizedBox(width: 352, height: 168),
        ),
      ),
    );
    Sunrise painter() => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((e) => e.painter)
        .whereType<Sunrise>()
        .single;
    await t.pumpWidget(scene(false));
    expect(painter().mood, Mood.sleep);
    await t.tap(find.byType(CatScene));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1250));
    expect(painter().mood, Mood.cheer);
    await t.pump(const Duration(seconds: 2));
    expect(painter().mood, Mood.sleep);
    await t.pumpWidget(scene(true));
    await t.tap(find.byType(CatScene));
    await t.pump(const Duration(seconds: 7));
    expect(painter().phase, 0);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
