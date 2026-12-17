import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  testWidgets('外观兼容旧设置、小屏试搭、取消与跨启动恢复', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final raw = <String, dynamic>{
      'alarms': [],
      'test': 0,
      'ringing': false,
      'full': true,
      'audible': true,
      'notifications': true,
      'exact': true,
      'theme': 0,
      'fade': false,
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async {
          if (call.method == 'style')
            raw.addAll(Map<String, dynamic>.from(call.arguments));
          return jsonEncode(raw);
        });
    final book = Book();
    await book.run('state');
    expect(book.cat, 0);
    expect(book.motion, true);
    await t.pumpWidget(Meow(book));
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.byTooltip('猫咪与主题'));
    await tap(find.text('薄荷').last);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(raw.containsKey('cat'), false);
    await tap(find.byTooltip('猫咪与主题'));
    await tap(find.text('星豆').last);
    await tap(find.text('薄荷山谷'));
    await tap(find.text('深色'));
    await tap(find.text('猫咪动画'));
    await tap(find.text('应用外观'));
    final home = t.widget<CatScene>(find.byType(CatScene));
    expect(
      [home.cat, home.garden, home.dark, home.motion],
      [2, 1, true, false],
    );
    final restored = Book();
    await restored.run('state');
    expect(
      [restored.cat, restored.garden, restored.theme, restored.motion],
      [2, 1, 2, false],
    );
    await t.pumpWidget(const SizedBox.shrink());
  });
  test('六套场景配色均可用于首页、预览和响铃主题', () {
    expect(gardens, ['蜜桃晨光', '薄荷山谷', '星糖暮色', '橘子汽水', '雪绒云境', '乌米夜航']);
    expect(dayColors, hasLength(6));
    expect(nightColors, hasLength(6));
    for (var i = 0; i < gardens.length; i++) {
      expect(palette(false, i).colorScheme.primary, dayColors[i]);
      expect(palette(true, i).colorScheme.primary, nightColors[i]);
      final recorder = ui.PictureRecorder();
      Sunrise(false, garden: i).paint(Canvas(recorder), const Size(360, 200));
      recorder.endRecording().dispose();
    }
  });
}
