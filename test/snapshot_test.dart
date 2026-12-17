import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  test('一万条闹钟排序缓存复用且更新后失效', () {
    final b = Book();
    final rows = [
      for (int i = 10000; i > 0; i--)
        Alarm(id: i, hour: 1, minute: 1, enabled: i.isEven, at: i),
    ];
    b.alarms = rows;
    rows.clear();
    expect(b.next?.id, 2);
    final view = b.ordered;
    expect(view.first.id, 2);
    expect(view.last.id, 9999);
    for (int i = 0; i < 1000; i++) {
      expect(identical(b.ordered, view), isTrue);
    }
    b.alarms = [];
    expect(b.next, isNull);
    expect(b.ordered, isEmpty);
  });
}
