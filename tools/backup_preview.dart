import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/backup.dart';
import 'package:miaomiaoling/model.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('导出页面与恢复预览实际组件截图', (t) async {
    await prepareScreen(t);
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      Book.bridge,
      (call) async => jsonEncode({
        'alarms': 4,
        'history': 28,
        'sounds': 2,
        'bytes': 3250000,
        'time': DateTime(2026, 12, 17, 7, 35).millisecondsSinceEpoch,
      }),
    );
    final k = await mountScreen(t, BackupPage(Book()));
    await t.pumpAndSettle();
    await captureScreen(t, k, 'backup048');
    await t.ensureVisible(find.text('选择备份并预览'));
    await t.pumpAndSettle();
    await t.tap(find.text('选择备份并预览'));
    await t.pumpAndSettle();
    expect(find.text('备份校验通过'), findsOneWidget);
    await captureScreen(t, k, 'restore048');
    await t.pumpWidget(const SizedBox.shrink());
  });
}
