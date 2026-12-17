import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/main.dart';

void main() {
  for (final exact in [false, true]) {
    testWidgets('权限不全不直接创建小睡 exact=$exact', (t) async {
      final b = Book()
        ..ready = true
        ..exact = exact
        ..notifications = false;
      await t.pumpWidget(Meow(b));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('快捷小睡'));
      await t.pumpAndSettle();
      await t.tap(find.text('10 分钟'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(exact ? '开启响铃通知' : '允许精确闹钟'),
        ),
        findsOneWidget,
      );
      expect(b.alarms, isEmpty);
      await t.tap(find.text('取消'));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
