import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';
import 'package:miaomiaoling/tasks.dart';

void main() {
  test('旧组合保留第一项和难度，去掉绑定数据', () {
    final src = jsonDecode(const Alarm(hour: 6, minute: 30).encode())
      ..['at'] = 0;
    src['tasks'] = [
      {'kind': 'code', 'level': 2, 'proof': 'old'},
      {'kind': 'memory'},
      {'kind': 'photo', 'level': 2, 'proof': 'old'},
    ];
    final alarm = Alarm.read(src);
    expect(alarm.tasks.map((t) => t.kind), ['dial']);
    expect(alarm.tasks.last.level, 2);
    expect(alarm.encode(), isNot(contains('proof')));
  });
  test('旧版不限次数收敛到五次', () {
    final old = Alarm.read({
      'id': 8,
      'hour': 6,
      'minute': 45,
      'enabled': true,
      'vibrate': true,
      'snooze': 5,
      'days': 31,
      'at': 12,
      'label': '工作日',
      'tone': 1,
    });
    expect(old.limit, 5);
    expect([old.hold, old.ramp, old.shrink], [0, 30, false]);
    expect(old.duration, 10);
    expect(old.tasks, isEmpty);
    expect(old.fadeMode, 0);
    expect(old.time, '06:45');
    expect(jsonDecode(old.encode(false))['enabled'], false);
  });
  test('独立配置切换开关不会丢失任务和难度', () {
    const a = Alarm(
      id: 3,
      hour: 8,
      minute: 1,
      limit: 1,
      duration: 3,
      fadeMode: 2,
      tasks: [WakeTask('math'), WakeTask('memory', level: 2), WakeTask('dial')],
    );
    final raw = jsonDecode(a.encode(false))..['at'] = 0;
    final b = Alarm.read(raw);
    expect(b.tasks.map((t) => t.kind), ['math']);
    expect(b.tasks.single.level, 1);
    expect(b.limit, 1);
    expect(b.duration, 3);
    expect(b.fadeMode, 2);
    expect(b.enabled, false);
  });

  testWidgets('单选替换、练习、响铃和贪睡设置可一并保存', (t) async {
    t.view.physicalSize = const Size(390, 812);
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
    List<dynamic>? practice;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async {
          if (call.method == 'save') {
            final row = jsonDecode(call.arguments);
            raw['alarms'] = [
              {
                ...row,
                'id': 1,
                'at': DateTime.now()
                    .add(const Duration(hours: 2))
                    .millisecondsSinceEpoch,
              },
            ];
          }
          if (call.method == 'practice')
            practice = jsonDecode(call.arguments)['tasks'];
          return jsonEncode(raw);
        });
    await b.run('state');
    await t.pumpWidget(Meow(b));
    await t.pumpAndSettle();
    Future<void> tap(String text, {bool last = false}) async {
      final f = last ? find.text(text).last : find.text(text).first;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('添加闹钟');
    await tap('唤醒任务');
    expect(find.text('使用普通关闭'), findsOneWidget);
    await tap('算一算');
    await tap('简单');
    await tap('抓住小鱼');
    await tap('挑战');

    await tap('静音练习');
    expect(practice?.first['kind'], 'fish');
    expect(practice?.single['level'], 2);
    await tap('使用这款游戏');
    await tap('响铃与贪睡');
    await tap('3 次');
    expect(find.text('每次再睡多久'), findsNothing);
    await tap('15 分钟', last: true);
    await tap('30 秒渐强');
    await tap('60 秒');
    await tap('3 秒');
    await tap('使用这些设置');
    await tap('保存并开启');
    final saved = b.alarms.single;
    expect(saved.duration, 15);
    expect(saved.limit, 3);
    expect(saved.ramp, 60);
    expect(saved.hold, 3);
    expect(saved.shrink, false);
    expect(saved.snooze, 5);
    expect(saved.fadeMode, 2);
    expect(saved.tasks.first.level, 2);
    expect(saved.tasks.single.kind, 'fish');
    expect(find.textContaining('抓住小鱼'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('小屏切换随机游戏、取消试响和切换普通关闭', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final book = Book()..ready = true;
    final calls = <String>[];
    List<dynamic>? trial;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Book.bridge, (call) async {
          calls.add(call.method);
          if (call.method == 'test')
            trial = jsonDecode(call.arguments)['tasks'];
          return jsonEncode({
            'alarms': [],
            'exact': true,
            'notifications': true,
            'audible': true,
            'full': true,
            'test': call.method == 'test' ? 15000 : 0,
            'ringing': false,
            'theme': 2,
            'fade': false,
          });
        });
    await t.pumpWidget(
      MaterialApp(
        theme: palette(true),
        home: WakeEditor(
          const [
            WakeTask('math'),
            WakeTask('fish'),
            WakeTask('memory'),
            WakeTask('shake'),
          ],
          book,
          (tasks) => Alarm(hour: 6, minute: 20, tasks: tasks),
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(String title) async {
      final target = find.text(title).last;
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await t.drag(find.byType(ListView), const Offset(0, -650));
    await t.pumpAndSettle();
    await tap('随机一款小游戏');
    await tap('挑战');
    await tap('15 秒试响');
    expect(trial!.single['kind'], 'random');
    expect(trial!.last['level'], 2);
    await tap('取消试响');
    expect(book.test, 0);
    await tap('普通关闭');
    expect(find.text('使用普通关闭'), findsOneWidget);
    expect(calls, ['test', 'cancelTest']);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
