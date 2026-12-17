import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/history.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  test('保留未过期跳过日期，切换规则、时间或过期则清除', () {
    const a = Alarm(hour: 7, minute: 30, days: 31, skip: '2027-01-04');
    final now = DateTime(2027, 1, 3);
    expect(a.skipForEdit(7, 30, 31, 'weekly', now), a.skip);
    expect(a.skipForEdit(7, 31, 31, 'weekly', now), '');
    expect(a.skipForEdit(7, 30, 31, 'workday', now), '');
    expect(a.skipForEdit(7, 30, 31, 'weekly', DateTime(2027, 1, 4, 7, 30)), '');
  });
  test('历史记录按行隔离并拒绝跨月、日期进位与异常时间戳', () {
    final rows = readMonth([
      null,
      {'day': '2026-02-29'},
      {'day': '2026-03-01'},
      {'day': '2026-02-01', 'due': 'bad'},
      {'day': '2026-02-02', 'ended': 9999999999999999},
      {'day': '2026-02-28'},
    ], '2026-02');
    expect(rows.single.day, '2026-02-28');
  });
  test('大量预约中选择最近的已启用项', () {
    final b = Book()
      ..alarms = List.generate(
        5000,
        (i) =>
            Alarm(hour: 7, minute: 0, id: i, at: 5000 - i, enabled: i.isEven),
      );
    expect(b.next?.id, 4998);
    expect(b.alarms.first.id, 0);
  });
  testWidgets('损坏预约隔离且旧版任务难度和渐强模式有界', (t) async {
    final good =
        jsonDecode(const Alarm(hour: 7, minute: 0, id: 1).encode())
            as Map<String, dynamic>;
    good.addAll({
      'at': 123,
      'fadeMode': 99,
      'tasks': [
        {'kind': 'photo', 'level': 99},
      ],
    });
    final raw = {
      'alarms': [
        null,
        {'id': 4},
        {...good, 'hour': 25},
        {
          ...good,
          "tasks": [null],
        },
        good,
      ],
      'exact': true,
      'notifications': true,
      'full': true,
      'audible': true,
      'test': 0,
      'ringing': false,
      'theme': 0,
      'fade': false,
    };
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(Book.bridge, (call) async => jsonEncode(raw));
    addTearDown(() => m.setMockMethodCallHandler(Book.bridge, null));
    final b = Book();
    expect(await b.run('state'), true);
    expect(b.invalidAlarms, 4);
    expect(b.alarms.single.fadeMode, 2);
    expect(b.alarms.single.tasks.first.level, 2);
  });
}
