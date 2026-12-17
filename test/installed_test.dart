import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/main.dart';

void main() {
  testWidgets('系统包版本与铃声收藏在设置刷新后保留', (t) async {
    final b = Book();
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
      'versionName': '0.5.0-rc.1',
      'stars': '-18,1,invalid',
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async => jsonEncode(raw));
    expect(await b.run('state'), isTrue);
    expect(b.stars, {-18, 1});
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('设置'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.textContaining('0.5.0-rc.1'),
      300,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 12,
    );
    expect(find.textContaining('0.5.0-rc.1'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
