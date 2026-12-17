import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/guide.dart';
import 'package:miaomiaoling/tasks.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('使用教学、首页与设置回顾', (t) async {
    await prepareScreen(t);
    final b = Book()
      ..ready = true
      ..cardChoice = true
      ..startup = 'yes'
      ..alarms = [
        const Alarm(
          id: 1,
          hour: 7,
          minute: 30,
          days: 31,
          enabled: false,
          label: '早安，出发',
        ),
      ];
    for (final page in <String, Widget>{
      'home3': Home(b),
      'tutorial3': Tutorial(b),
      'guide3': SetupGuide(b),
      'rules3': const RuleEditor(0, 0, 10, 0, 30, 0, false, false, false),
    }.entries) {
      final k = await mountScreen(t, page.value, dark: true);
      await t.pumpAndSettle();
      await captureScreen(t, k, page.key);
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
