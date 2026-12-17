import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('小睡菜单与时长', (t) async {
    await prepareScreen(t);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async => null);
    final now = DateTime.now();
    final b = Book()
      ..ready = true
      ..alarms = [
        Alarm(
          id: 1,
          hour: 7,
          minute: 30,
          days: 31,
          label: '早安，出发',
          tone: -18,
          at: DateTime(
            now.year,
            now.month,
            now.day + 1,
            7,
            30,
          ).millisecondsSinceEpoch,
        ),
        Alarm(
          id: 2,
          hour: 14,
          minute: 20,
          label: '午后小憩',
          tone: -2,
          at: DateTime(
            now.year,
            now.month,
            now.day + 1,
            14,
            20,
          ).millisecondsSinceEpoch,
        ),
        const Alarm(
          id: 3,
          hour: 9,
          minute: 0,
          days: 96,
          label: '周末慢慢来',
          enabled: false,
        ),
      ];
    for (final night in [false, true]) {
      final k = await mountScreen(t, Home(b), dark: night);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('快捷小睡'));
      await t.pumpAndSettle();
      expect(find.text('20 分钟'), findsOneWidget);
      await captureScreen(t, k, night ? 'napnight0414' : 'nap0414');
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
