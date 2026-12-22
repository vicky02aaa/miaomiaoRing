import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  testWidgets('向导自动跳过已授权项，拒绝后不误判，确认与选择在重启后保留', (t) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final raw = <String, dynamic>{
      'alarms': [],
      'test': 0,
      'ringing': false,
      'full': true,
      'audible': true,
      'notifications': false,
      'exact': true,
      'theme': 0,
      'fade': false,
      'brand': 'xiaomi',
      'battery': true,
      'guided': false,
      'intro': false,
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async {
          if (['intro', 'guided'].contains(call.method))
            raw[call.method] = true;
          if (['popup', 'lockDisplay'].contains(call.method)) {
            raw[call.method] = call.arguments;
          }
          if (call.method == 'ringDisplay') {
            raw['overlay'] = true;
            raw['autoOpen'] = true;
          }
          if (call.method == 'startup') raw['startup'] = call.arguments;
          if (call.method == 'hideCard') {
            raw['cardChoice'] = true;
            raw['hideCard'] = call.arguments;
          }
          return jsonEncode(raw);
        });
    final b = Book();
    await b.run('state');
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    Future<void> press(String text) async {
      final f = find.text(text);
      await t.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 8,
      );
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await press('开始设置');
    await press('我已开启自启动');
    await press('去系统设置');
    expect(find.text('开启响铃通知'), findsOneWidget);
    raw['notifications'] = true;
    await b.run('state');
    await t.pumpAndSettle();
    expect(find.text('锁屏显示'), findsOneWidget);
    await press('我已检查并开启');
    expect(find.text('后台弹出界面'), findsOneWidget);
    await press('本机没有独立开关');
    await press('开启悬浮提醒与解锁跳转');
    expect(b.overlay && b.autoOpen && b.pin, isTrue);
    await press('开启隐藏');
    expect(b.hideCard, true);
    await press('进入喵喵铃');
    expect(find.text('添加闹钟'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    final other = Book();
    await other.run('state');
    await t.pumpWidget(Meow(other));
    await t.pumpAndSettle();
    expect(other.startup, 'yes');
    expect(other.hideCard, true);
    expect(find.text('添加闹钟'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
