import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/backup.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  testWidgets('短密码阻止导出，预览和取消覆盖不会写入数据', (t) async {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    m.setMockMethodCallHandler(Book.bridge, (call) async {
      calls.add(call.method);
      return jsonEncode({
        'alarms': 4,
        'history': 28,
        'sounds': 2,
        'bytes': 3250000,
        'time': 1770000000000,
      });
    });
    addTearDown(() => m.setMockMethodCallHandler(Book.bridge, null));
    await t.pumpWidget(MaterialApp(home: BackupPage(Book())));
    await t.pumpAndSettle();
    Future<void> tap(String s) async {
      final f = find.text(s);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await t.enterText(find.byType(TextField), '123');
    await tap('导出本地备份');
    expect(calls, isNot(contains('exportBackup')));
    await t.enterText(find.byType(TextField), '');
    await tap('选择备份并预览');
    await tap('覆盖恢复');
    await tap('开始恢复');
    await tap('取消');
    expect(calls, isNot(contains('restoreBackup')));
    await tap('取消预览');
    expect(calls, contains('discardBackup'));
  });
}
