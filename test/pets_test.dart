import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  testWidgets('六只猫，禁用动画仍可点击发声，互动声音开关本地持久化', (t) async {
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
      'cat': 5,
      'motion': false,
    };
    final pets = <int>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(Book.bridge, (MethodCall call) async {
      if (call.method == 'pet') {
        pets.add(call.arguments as int);
        return null;
      }
      if (call.method == 'petSound') raw['petSound'] = call.arguments;
      return jsonEncode(raw);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(Book.bridge, null));
    final book = Book();
    await book.run('state');
    expect(cats.length, 6);
    expect(book.cat, 5);
    expect(book.petSound, true);
    await t.pumpWidget(Meow(book));
    await t.pumpAndSettle();
    await t.tap(find.byType(CatScene));
    await t.pumpAndSettle();
    expect(pets, [5]);
    await book.run('petSound', false);
    await t.pumpAndSettle();
    await t.tap(find.byType(CatScene), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(pets, [5]);
    final restored = Book();
    await restored.run('state');
    expect(restored.petSound, false);
    await t.pumpWidget(MaterialApp(home: Preferences(book)));
    await t.pumpAndSettle();
    expect(find.text('猫咪与外观'), findsOneWidget);
    expect(find.text('猫咪互动声音'), findsOneWidget);
    expect(find.textContaining('https://'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
