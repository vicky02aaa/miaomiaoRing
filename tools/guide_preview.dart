import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/guide.dart';
import 'package:miaomiaoling/model.dart';
import 'capture_screen.dart';

void main() {
  testWidgets('实际引导页逐步渲染', (t) async {
    await prepareScreen(t);
    final b = Book()
      ..intro = false
      ..guided = false
      ..brand = 'Xiaomi'
      ..notifications = false
      ..battery = false;
    final k = await mountScreen(t, SetupGuide(b));
    Future<void> shot(String name) async {
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      b.notifyListeners();
      await t.pumpAndSettle();
      await captureScreen(t, k, name);
    }

    await shot('local');
    b.intro = true;
    await shot('startup');
    b.startup = 'yes';
    await shot('notify');
    b.notifications = true;
    await shot('power');
    b.battery = true;
    await shot('recent');
    b.hideCard = true;
    b.cardChoice = true;
    await shot('ready');
  });
}
