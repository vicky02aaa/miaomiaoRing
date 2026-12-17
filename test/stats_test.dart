import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/history.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';

WakeRecord record(
  String status,
  int day, {
  int elapsed = 0,
  int snoozes = 0,
  int due = 1000,
}) => WakeRecord({
  'key': '$status-$day',
  'day': '2026-12-${two(day)}',
  'time': '07:30',
  'label': '晨课',
  'status': status,
  'due': due,
  'ended': status == 'ringing' ? 0 : due + elapsed,
  'elapsed': elapsed,
  'snoozes': snoozes,
});

void main() {
  test('按实际小游戏分组，排除普通关闭和未完成耗时', () {
    final stats = WakeStats([
      WakeRecord({
        'game': 'math',
        'status': 'completed',
        'due': 1000,
        'ended': 6000,
        'elapsed': 5000,
      }),
      WakeRecord({
        'game': 'math',
        'status': 'timeout',
        'due': 1000,
        'ended': 9000,
        'elapsed': 8000,
      }),
      WakeRecord({'game': 'fish', 'status': 'emergency'}),
      record('completed', 2),
    ]);
    expect(stats.games.keys, ['math', 'fish']);
    expect(stats.games['math']!.completed, 1);
    expect(stats.games['math']!.average, 5000);
    expect(stats.games['fish']!.average, isNull);
  });
  test('完成率排除待确认，耗时仅统计实际结束的成功记录', () {
    final s = WakeStats([
      record('completed', 1, elapsed: 4000),
      record('completed', 2, elapsed: 80000, snoozes: 1),
      record('timeout', 3, elapsed: 120000, snoozes: 2),
      record('emergency', 4, elapsed: 1000),
      record('ringing', 5),
      record('snoozed', 6, snoozes: 1),
    ]);
    expect(s.total, 6);
    expect(s.completed, 2);
    expect(s.finished, 4);
    expect(s.pending, 2);
    expect(s.other, 2);
    expect(s.completionPercent, 50);
    expect(s.average, 42000);
    expect(s.prompt, 1);
    expect(s.snoozes, 4);
    expect(s.forDay(2).length, 1);
    expect(s.forWeek(1).total, 6);
    expect(WakeStats([]).average, isNull);
    expect(WakeStats([record('ringing', 7)]).completionPercent, isNull);
  });

  testWidgets('月历统计、点选日期、结果筛选和清除筛选', (t) async {
    t.view.physicalSize = const Size(390, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = monthKey(DateTime.now());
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
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(Book.bridge, (call) async {
      if (call.method == 'history')
        return jsonEncode([
          {
            'key': 'a',
            'day': '$key-03',
            'time': '07:30',
            'label': '起床',
            'status': 'completed',
            'elapsed': 4000,
            'due': 1000,
            'ended': 5000,
          },
          {
            'key': 'b',
            'day': '$key-06',
            'time': '08:00',
            'label': '早课',
            'status': 'timeout',
            'elapsed': 60000,
            'due': 1000,
            'ended': 61000,
            'snoozes': 1,
          },
          {
            'key': 'c',
            'day': '$key-06',
            'time': '09:00',
            'label': '其他',
            'status': 'ringing',
            'due': 1000,
          },
        ]);
      return jsonEncode(raw);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(Book.bridge, null));
    final book = Book();
    await book.run('state');
    await t.pumpWidget(Meow(book));
    await t.pumpAndSettle();
    await t.tap(find.text('历史记录'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('本月统计'));
    await t.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('00:04'), findsOneWidget);
    final day = find.byKey(const ValueKey('stat-day-6'));
    await t.ensureVisible(day);
    await t.pumpAndSettle();
    await Scrollable.ensureVisible(t.element(day), alignment: .5);
    await t.pumpAndSettle();
    await t.tap(day);
    await t.pumpAndSettle();
    expect(find.text('07:30'), findsNothing);
    expect(find.text('08:00'), findsOneWidget);
    await t.tap(find.text('全部结果'));
    await t.pumpAndSettle();
    await t.tap(find.text('超时未完成').last);
    await t.pumpAndSettle();
    expect(find.text('09:00'), findsNothing);
    expect(find.text('08:00'), findsOneWidget);
    await t.tap(find.byType(DropdownButton<HistoryFilter>));
    await t.pumpAndSettle();
    await t.tap(find.text('待确认').last);
    await t.pumpAndSettle();
    expect(find.text('08:00'), findsNothing);
    expect(find.text('09:00'), findsOneWidget);
    await t.tap(find.byTooltip('清除日期筛选'));
    await t.pumpAndSettle();
    await t.tap(find.text('待确认'));
    await t.pumpAndSettle();
    await t.tap(find.text('全部结果').last);
    await t.pumpAndSettle();
    expect(find.text('07:30'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
