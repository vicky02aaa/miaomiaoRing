import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/main.dart';

void main() {
  test('循环星期与倒计时', () {
    expect(cycle(31), '周一至周五');
    expect(cycle(65), '每周一、日');
    final now = DateTime(2026, 12, 31, 23, 59);
    expect(dayName(now.add(const Duration(minutes: 2)), now), '明天');
    expect(left(now.millisecondsSinceEpoch + 1, now), '1 分钟后响铃');
    expect(left(now.millisecondsSinceEpoch + 3720000, now), '1 小时 2 分钟后响铃');
  });
  testWidgets('新建、编辑、关闭、删除与深色模式', (t) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final book = Book();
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
          if (call.method == 'save') {
            final row = jsonDecode(call.arguments);
            raw['alarms'] = [
              {
                ...row,
                'id': 1,
                'at': row['enabled']
                    ? DateTime.now()
                          .add(const Duration(hours: 3))
                          .millisecondsSinceEpoch
                    : 0,
              },
            ];
          } else if (call.method == 'delete') {
            raw['alarms'] = [];
          } else if (call.method == 'theme') {
            raw['theme'] = call.arguments;
          }
          return jsonEncode(raw);
        });
    await book.run('state');
    await t.pumpWidget(Meow(book));
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('07:00').last);
    expect(find.text('新建闹钟'), findsOneWidget);
    await tap(find.text('周一至五'));
    await t.scrollUntilVisible(
      find.byType(TextField),
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.enterText(find.byType(TextField), '早课');
    await tap(find.text('保存并开启'));
    expect(book.alarms.single.days, 31);
    expect(book.alarms.single.hour, 7);
    expect(find.text('早课'), findsOneWidget);
    // 仅编辑标签等非排期项时，既有跳过日期必须保留。
    raw['alarms'][0]['skip'] = '2099-01-05';
    await book.run('state');
    await t.pumpAndSettle();
    await tap(find.text('早课'));
    await tap(find.text('保存并开启'));
    expect(book.alarms.single.skip, '2099-01-05');
    await tap(find.byType(Switch));
    expect(book.alarms.single.enabled, isFalse);
    await tap(find.text('早课'));
    await tap(find.text('每天'));
    await tap(find.text('保存并开启'));
    expect(book.alarms.single.days, 127);
    expect(book.alarms.single.skip, isEmpty);
    expect(book.alarms.single.enabled, isTrue);
    await tap(find.text('早课'));
    await tap(find.byTooltip('删除闹钟'));
    await tap(find.text('删除'));
    expect(book.alarms, isEmpty);
    await book.run('theme', 2);
    await t.pumpAndSettle();
    expect(Theme.of(t.element(find.byType(Home))).brightness, Brightness.dark);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('小屏且未授权时仍可打开设置', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final b = Book()
      ..ready = true
      ..exact = false
      ..notifications = false
      ..audible = false;
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('设置'));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView).last, const Offset(0, -260));
    await t.pumpAndSettle();
    expect(find.text('权限与后台 · 响铃检查'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
