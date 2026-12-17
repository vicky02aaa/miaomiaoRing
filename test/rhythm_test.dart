import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  test('昼夜边界与六种性格', () {
    expect([5, 6, 9, 10, 17, 18, 21, 22].map((h) => idleExpression(0, h, 0)), [
      Mood.yawn,
      Mood.stretch,
      Mood.stretch,
      Mood.curious,
      Mood.curious,
      Mood.cuddle,
      Mood.cuddle,
      Mood.yawn,
    ]);
    expect({
      for (int i = 0; i < 6; i++)
        (idleExpression(i, 12, 1), idleExpression(i, 12, 3)),
    }, hasLength(6));
  });
}
