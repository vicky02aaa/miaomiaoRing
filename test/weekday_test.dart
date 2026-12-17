import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/history.dart';

void main() {
  test('星期统计排除待处理事件并区分无记录和零完成', () {
    final w = WakeStats([
      for (final s in ['completed', 'timeout', 'ringing'])
        WakeRecord({'day': '2026-12-07', 'status': s}),
      WakeRecord({'day': '2026-12-13', 'status': 'timeout'}),
    ]).weekdays;
    expect(w.first.completionPercent, 50);
    expect(w.last.completionPercent, 0);
    expect(w[1].completionPercent, isNull);
  });
}
