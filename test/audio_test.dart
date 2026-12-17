import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  test('二十二首内置铃声与系统铃声不占用导入编号', () {
    final b = Book()..sounds = {3: '我的铃声'};
    expect(tones.length, 22);
    expect(tones[-18], '猫步晨曲 · 木琴');
    expect(tones[-19], '老吴~内个内个');
    expect(b.soundName(3), '我的铃声');
    for (final i in tones.keys) {
      final row = jsonDecode(Alarm(hour: 7, minute: 0, tone: i).encode())
        ..['at'] = 0;
      expect(b.soundName(Alarm.read(row).tone), tones[i]);
    }
  });
  testWidgets('导入音频、耳机试听、保存和开关保留', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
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
    };
    final b = Book();
    Map? preview;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async {
          if (call.method == 'importSound') {
            raw['sounds'] = {'3': '晨间海浪.mp3'};
            return 3;
          }
          if (call.method == 'preview') preview = jsonDecode(call.arguments);
          if (call.method == 'save')
            raw['alarms'] = [
              {...jsonDecode(call.arguments), 'id': 1, 'at': 0},
            ];
          return jsonEncode(raw);
        });
    await b.run('state');
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('添加闹钟'));
    await tap(find.text('耳机模式'));
    await tap(find.text('铃声'));
    await tap(find.text('导入本地音频'));
    expect(find.text('晨间海浪.mp3'), findsOneWidget);
    await tap(find.text('铃声'));
    await tap(find.byTooltip('试听晨间海浪.mp3'));
    expect(preview, {'tone': 3, 'phones': true});
    await tap(find.text('晨间海浪.mp3').last);
    await tap(find.text('保存并开启'));
    expect(b.alarms.single.phones, true);
    await tap(find.byType(Switch));
    expect(b.alarms.single.tone, 3);
    expect(b.alarms.single.phones, true);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('视频音轨导入可选为铃声且耳机模式保留', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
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
    };
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int imports = 0;
    messenger.setMockMethodCallHandler(Book.bridge, (call) async {
      if (call.method == 'importVideo') {
        imports++;
        raw['sounds'] = {'3': '猫咪视频.mp4 · 视频音轨'};
        return 3;
      }
      if (call.method == 'save')
        raw['alarms'] = [
          {...jsonDecode(call.arguments), 'id': 1, 'at': 0},
        ];
      return jsonEncode(raw);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(Book.bridge, null));
    final b = Book();
    await b.run('state');
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('添加闹钟'));
    await tap(find.text('耳机模式'));
    await tap(find.text('铃声'));
    await tap(find.text('从本地视频提取铃声'));
    expect(imports, 1);
    expect(find.text('猫咪视频.mp4 · 视频音轨'), findsOneWidget);
    await tap(find.text('保存并开启'));
    expect(b.alarms.single.tone, 3);
    expect(b.alarms.single.phones, true);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
