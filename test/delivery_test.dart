import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/main.dart';

void main() {
  testWidgets('后台设置：拒绝、授予、撤销、白名单与返回刷新', (t) async {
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
      'battery': false,
      'systemAt': DateTime(2027, 1, 2, 7, 30).millisecondsSinceEpoch,
    };
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async {
          calls.add(call.method);
          if (call.method == 'pin' ||
              call.method == 'autoOpen' ||
              call.method == 'hidePower')
            raw[call.method] = call.arguments;
          return jsonEncode(raw);
        });
    final book = Book();
    await book.run('state');
    await t.pumpWidget(Meow(book));
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      final f = find.text(label);
      if (f.evaluate().isEmpty && find.byType(ListView).evaluate().isNotEmpty) {
        await t.scrollUntilVisible(
          f,
          220,
          scrollable: find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('建议加入省电白名单');
    await t.scrollUntilVisible(
      find.textContaining('1月2日 07:30'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('1月2日 07:30'), findsOneWidget);
    await tap('建议加入省电白名单');
    expect(calls.last, 'battery');
    raw['battery'] = true;
    await book.run('state');
    await t.pumpAndSettle();
    expect(book.warnPower, false);

    await tap('常驻响铃卡片');
    expect(book.pin, false);
    await tap('常驻响铃卡片');
    expect(book.pin, true);
    await tap('允许常驻卡片');
    expect(calls.last, 'overlay');

    await tap('解锁时后台自动打开');
    await tap('仅用通知');
    expect(calls.contains('autoOpen'), false);
    await tap('解锁时后台自动打开');
    await tap('去授权');
    expect(book.autoOpen, true);
    expect(find.text('去授权上层显示'), findsOneWidget);
    raw['overlay'] = true;
    await book.run('state');
    await t.pumpAndSettle();
    expect(find.text('管理上层显示权限'), findsOneWidget);
    raw['overlay'] = false;
    await book.run('state');
    await t.pumpAndSettle();
    expect(find.text('去授权上层显示'), findsOneWidget);
    await tap('解锁时后台自动打开');
    expect(book.autoOpen, false);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
