import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/guide.dart';

void main() {
  test('新闹钟默认贪睡两次，旧版上限为五次', () {
    const a = Alarm(hour: 6, minute: 30);
    expect(a.limit, 2);
    expect(a.snooze, 5);
    expect(snoozeCount({'snooze': 5, 'limit': 3}), 3);
    expect(napAlarm(DateTime(2026, 12, 22), 20).limit, 0);
    expect(snoozeCount({'snooze': 10, 'limit': 10}), 5);
    expect(snoozeCount({'snooze': 0, 'limit': 2}), 0);
  });
  testWidgets('重新引导可回退到已完成页且不清空设置', (t) async {
    final b = Book()
      ..ready = true
      ..lockDisplay = 'yes'
      ..popup = 'na'
      ..overlay = true
      ..autoOpen = true
      ..startup = 'yes'
      ..cardChoice = true;
    await t.pumpWidget(MaterialApp(home: SetupGuide(b, review: true)));
    await t.pumpAndSettle();
    expect(find.text('数据只留在本机'), findsOneWidget);
    await t.tap(find.text('下一步'));
    await t.pumpAndSettle();
    expect(find.text('自启动'), findsOneWidget);
    await t.tap(find.text('上一步'));
    await t.pumpAndSettle();
    expect(find.text('数据只留在本机'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(MaterialApp(home: SetupGuide(b)));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('上一步'));
    await t.pumpAndSettle();
    expect(find.text('隐藏最近任务卡片'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('将省电策略设为无限制'), findsOneWidget);
    expect(b.startup, 'yes');
    expect(b.cardChoice, true);
  });
  testWidgets('首页教学和小睡入口分离', (t) async {
    await t.pumpWidget(Meow(Book()..ready = true));
    await t.pumpAndSettle();
    expect(find.byType(SleepMark), findsOneWidget);
    await t.tap(find.byTooltip('使用教学'));
    await t.pumpAndSettle();
    await t.tap(find.text('下一课'));
    await t.pumpAndSettle();
    expect(find.text('第 2 / 9 课'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
