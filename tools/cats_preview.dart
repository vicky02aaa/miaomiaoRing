import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('招牌表情逐帧渲染', (t) async {
    await prepareScreen(t);
    final k = await mountScreen(
      t,
      Scaffold(
        appBar: AppBar(title: const Text('灵动 · 猫咪表情测试')),
        body: Column(
          children: [
            for (int i = 0; i < 6; i++)
              Expanded(
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(cats[i]),
                    ),
                    for (final n in [1, 3])
                      Expanded(
                        child: CustomPaint(
                          painter: Sunrise(
                            false,
                            cat: i,
                            portrait: true,
                            phase: .5,
                            mood: idleExpression(i, 9, n),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      dark: false,
    );
    await captureScreen(t, k, 'cats0410');
  });
}
