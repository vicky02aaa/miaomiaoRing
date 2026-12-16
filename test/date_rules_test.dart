import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  test('旧闹钟继续按星期执行，指定日期、提醒与跳过字段往返', () {
    const a = Alarm(hour: 7, minute: 0, days: 31);
    final raw = jsonDecode(a.encode()) as Map<String, dynamic>;
    raw.addAll({'id': 1, 'at': 100});
    for (final k in ['mode', 'date', 'skip', 'reminder']) {
      raw.remove(k);
    }
    final old = Alarm.read(raw);
    expect(old.rule, '周一至周五');
    expect(old.reminder, 0);
    const b = Alarm(
      hour: 7,
      minute: 0,
      mode: 'workday',
      skip: '2027-02-14',
      reminder: 15,
    );
    final data = jsonDecode(b.encode()) as Map<String, dynamic>;
    data.addAll({'id': 2, 'at': 100});
    final saved = Alarm.read(data);
    expect(saved.rule, '中国大陆工作日');
    expect(saved.repeats, true);
    expect(saved.reminder, 15);
    expect(saved.skipPending(DateTime(2027, 2, 14, 6, 59)), true);
    expect(saved.skipPending(DateTime(2027, 2, 14, 7, 1)), false);
    const c = Alarm(hour: 7, minute: 0, mode: 'date', date: '2028-02-29');
    expect(c.repeats, false);
    expect(c.rule, '2028-02-29');
  });
}
