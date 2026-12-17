import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/backup.dart';
import 'package:flutter/services.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/manage.dart';

void main() {
  for (final size in [
    const Size(320, 640),
    const Size(412, 915),
    const Size(800, 400),
    const Size(800, 1280),
  ]) {
    for (final dark in [true, false]) {
      testWidgets('管理和隐私页面 $size 深色$dark', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final b = Book()
          ..ready = true
          ..alarms = [
            const Alarm(id: 1, hour: 7, minute: 45, label: '测试很长的闹钟名称和大字体'),
            const Alarm(id: 2, hour: 10, minute: 20),
          ];
        for (final page in [Manage(b), Privacy(b), Preferences(b)]) {
          await t.pumpWidget(
            MaterialApp(
              theme: palette(dark),
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: page,
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      });
    }
  }
  testWidgets('全选、取消删除、开启和失败项保留', (t) async {
    final b = Book()
      ..ready = true
      ..alarms = [
        const Alarm(id: 1, hour: 7, minute: 45),
        const Alarm(id: 2, hour: 10, minute: 20),
      ];
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    m.setMockMethodCallHandler(Book.bridge, (c) async {
      calls.add(c.method);
      expect(c.arguments, {
        'action': 'on',
        'ids': [1, 2],
      });
      return jsonEncode({
        'alarms': b.alarms
            .map((a) => jsonDecode(a.encode())..['at'] = 0)
            .toList(),
        'test': 0,
        'exact': true,
        'notifications': true,
        'full': true,
        'audible': true,
        'theme': 0,
        'fade': false,
        'ringing': false,
        'failedIds': [2],
        'gain': 50,
        'soonest': true,
      });
    });
    addTearDown(() => m.setMockMethodCallHandler(Book.bridge, null));
    await t.pumpWidget(MaterialApp(home: Manage(b)));
    for (final name in ['全选', '删除', '取消', '开启']) {
      await t.tap(find.text(name));
      await t.pumpAndSettle();
    }
    expect(calls, ['manage']);
    expect(find.text('已选 1'), findsOneWidget);
    expect(b.soonest, isTrue);
    expect(b.gain, 50);
  });

  testWidgets('授权可取消，目录被撤销时保留手选入口，关闭不删除文件', (t) async {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bool external = false;
    int requests = 0;
    final calls = <String>[];
    m.setMockMethodCallHandler(Book.bridge, (c) async {
      calls.add(c.method);
      if (c.method == 'chooseTree') {
        if (requests++ == 0) return null;
        external = true;
      }
      if (c.method == 'forgetTree') external = false;
      if (c.method == 'loadDefault')
        throw PlatformException(code: 'backup', message: '目录不可用');
      return jsonEncode({
        'external': external,
        'alarms': 2,
        'history': 0,
        'sounds': 0,
        'bytes': 0,
        'localTime': 0,
      });
    });
    addTearDown(() => m.setMockMethodCallHandler(Book.bridge, null));
    await t.pumpWidget(MaterialApp(home: BackupPage(Book())));
    await t.pumpAndSettle();
    Future<void> tap(String name) async {
      final f = find.text(name);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    expect(calls, ['backupInfo']);
    await tap('使用公共目录');
    expect(external, false);
    await tap('使用公共目录');
    expect(external, true);
    expect(find.textContaining('MiaomiaoRing.mlb'), findsOneWidget);
    await tap('自动导入默认备份');
    expect(find.text('目录不可用'), findsOneWidget);
    expect(find.text('选择备份并预览'), findsOneWidget);
    await tap('使用公共目录');
    expect(external, false);
    expect(calls, [
      'backupInfo',
      'chooseTree',
      'chooseTree',
      'backupInfo',
      'loadDefault',
      'forgetTree',
      'backupInfo',
    ]);
  });
  testWidgets('取消三种隐私操作都不触发系统变更', (t) async {
    final calls = <String>[];
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(Book.bridge, (c) async {
      calls.add(c.method);
      return null;
    });
    addTearDown(() => m.setMockMethodCallHandler(Book.bridge, null));
    await t.pumpWidget(MaterialApp(home: Privacy(Book())));
    await t.pumpAndSettle();
    for (final name in ['清除起床历史', '恢复默认设置', '删除全部应用内部数据']) {
      await t.drag(find.byType(ListView), const Offset(0, -450));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(name));
      await t.pumpAndSettle();
      await t.tap(find.text(name));
      await t.pumpAndSettle();
      expect(find.text('确认'), findsOneWidget);
      await t.tap(find.text('取消'));
      await t.pumpAndSettle();
    }
    expect(calls, isEmpty);
  });
}
