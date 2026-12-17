import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/editor.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/history.dart';
import 'package:miaomiaoling/tasks.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('星期统计图', (t) async {
    await prepareScreen(t);
    final stats = WakeStats([
      for (int i = 1; i <= 17; i++)
        if (i % 7 != 2)
          WakeRecord({
            'day': '2026-12-${i.toString().padLeft(2, '0')}',
            'status': i % 4 == 0 ? 'timeout' : 'completed',
            'due': 10000,
            'ended': 50000,
            'elapsed': 40000,
          }),
    ]);
    final k = await mountScreen(
      t,
      Scaffold(body: MonthlyStats(DateTime(2026, 12), stats, (_) {})),
      dark: false,
    );
    await captureScreen(t, k, 'week0413');
  });
  testWidgets('挑战菜单', (t) async {
    await prepareScreen(t);
    final k = await mountScreen(
      t,
      WakeEditor(
        [const WakeTask('extreme')],
        Book(),
        (_) => const Alarm(hour: 7, minute: 0),
      ),
      dark: false,
    );
    await t.pumpAndSettle();
    await captureScreen(t, k, 'wake0411');
  });
  testWidgets('铃声搜索', (t) async {
    await prepareScreen(t);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async => null);
    final k = await mountScreen(t, Editor(Book(), null), dark: false);
    await t.scrollUntilVisible(
      find.text('铃声'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text('铃声'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '猫步晨曲');
    await t.pumpAndSettle();
    expect(find.textContaining('猫步晨曲'), findsWidgets);
    await captureScreen(t, k, 'sound0412');
  });
}
