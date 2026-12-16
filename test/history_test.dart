import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/history.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  test('历史耗时格式与跨月周数', () {
    expect(formatElapsed(4000), '00:04');
    expect(formatElapsed(16993000), '04:43:13');
    expect(monthWeek(DateTime(2026, 12, 1)), 1);
    expect(monthWeek(DateTime(2026, 12, 17)), 3);
    expect(monthWeek(DateTime(2027, 1, 31)), 5);
    expect(
      WakeRecord({
        'day': '2026-12-17',
        'status': 'timeout',
        'ended': 1000,
        'elapsed': 9000,
      }).result,
      '超时未完成',
    );
  });
  testWidgets('历史入口、月份切换、同日多条与详情', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = DateTime.now();
    final key = monthKey(m);
    final calls = <String>[];
    final raw = {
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
      if (call.method == 'history') {
        calls.add(call.arguments as String);
        if (call.arguments != key) return '[]';
        return jsonEncode([
          {
            'key': 'a',
            'day': '$key-14',
            'time': '07:30',
            'due': 100,
            'label': '晨课',
            'status': 'completed',
            'elapsed': 4000,
            'ended': 4100,
            'cat': 0,
            'snoozes': 0,
          },
          {
            'key': 'b',
            'day': '$key-14',
            'time': '09:30',
            'due': 200,
            'label': '周末',
            'status': 'timeout',
            'elapsed': 183000,
            'ended': 183200,
            'cat': 1,
            'snoozes': 2,
            'game': 'fish',
          },
        ]);
      }
      return jsonEncode(raw);
    });
    final b = Book();
    await b.run('state');
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    await t.tap(find.text('历史记录'));
    await t.pumpAndSettle();
    expect(find.text('09:30'), findsOneWidget);
    expect(find.text('+00:04'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    await t.tap(find.text('09:30'));
    await t.pumpAndSettle();
    expect(find.text('超时未完成'), findsOneWidget);
    Navigator.pop(t.element(find.text('超时未完成')));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('上个月'));
    await t.pumpAndSettle();
    expect(find.text('本月还没有闹钟记录'), findsOneWidget);
    expect(calls.last, monthKey(DateTime(m.year, m.month - 1)));
    await t.tap(find.byTooltip('下个月'));
    await t.pumpAndSettle();
    expect(find.text('+00:04'), findsOneWidget);
    await t.tap(find.text('闹钟'));
    await t.pumpAndSettle();
    expect(find.text('添加闹钟'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    messenger.setMockMethodCallHandler(Book.bridge, null);
  });
}
