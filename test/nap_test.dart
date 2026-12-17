import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  test('小睡跨年且不提前，整分起算无需多等', () {
    final a = napAlarm(DateTime(2026, 12, 31, 23, 49, 1), 10);
    expect(a.date, '2027-01-01');
    expect(a.hour, 0);
    expect(a.minute, 0);
    expect(a.mode, 'date');
    expect(napAlarm(DateTime(2026, 1, 1, 10), 15).minute, 15);
  });
}
