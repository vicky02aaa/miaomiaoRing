import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/manage.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('正式版首页、管理与隐私组件截图', (t) async {
    await prepareScreen(t);
    final b = Book()
      ..ready = true
      ..cardChoice = true
      ..startup = 'yes'
      ..alarms = [
        Alarm(
          id: 1,
          hour: 7,
          minute: 30,
          days: 31,
          label: '早安，出发',
          at: DateTime.now()
              .copyWith(hour: 7, minute: 30, second: 0)
              .add(const Duration(days: 1))
              .millisecondsSinceEpoch,
        ),
        const Alarm(
          id: 2,
          hour: 9,
          minute: 0,
          days: 96,
          enabled: false,
          label: '周末自然醒',
        ),
        const Alarm(id: 3, hour: 13, minute: 25, enabled: false, label: '午后小憩'),
      ];
    for (final p in <String, Widget>{
      'welcome': Home(b),
      'manage': Manage(b),
      'privacy': Privacy(b),
    }.entries) {
      final k = await mountScreen(t, p.value, dark: true);
      await t.pumpAndSettle();
      if (p.key == 'manage') {
        await t.tap(find.text('全选'));
        await t.pumpAndSettle();
      }
      await captureScreen(t, k, p.key);
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
