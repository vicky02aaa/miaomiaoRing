import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sunrise.dart' show cats;

const tones = {
  0: '晨光琴音',
  1: '风铃轻响',
  -1: '云朵摇篮曲',
  -2: '竹林木琴',
  -3: '星际脉冲',
  -4: '午后电钢琴',
  -5: '水晶八音盒',
  -6: '像素猫跳跳',
  -7: '晴空短笛',
  -8: '急速唤醒',
  -9: '团子 · 软绵双喵',
  -10: '薄荷 · 雀跃三连',
  -11: '星豆 · 低声长喵',
  -12: '橘宝 · 元气喵',
  -13: '雪团 · 轻声喵',
  -14: '乌米 · 好奇喵',
  -15: '猫猫斗嘴（原创）',
  -16: '喵语碎碎念（原创）',
  -17: '猫咪早会（原创）',
  -18: '猫步晨曲 · 木琴',
  -19: '老吴~内个内个',
  2: '系统闹钟铃声',
};
const week = ['一', '二', '三', '四', '五', '六', '日'];
const themes = ['跟随系统', '浅色', '深色'];
String two(int n) => n.toString().padLeft(2, '0');
String hm(int h, int m) => '${two(h)}:${two(m)}';
String cycle(int mask) => switch (mask) {
  0 => '仅一次',
  31 => '周一至周五',
  96 => '周六、周日',
  127 => '每天',
  _ =>
    '每周${[for (int i = 0; i < 7; i++)
      if (mask & (1 << i) != 0) week[i]].join('、')}',
};
String left(int at, DateTime now) {
  final min = ((at - now.millisecondsSinceEpoch) / 60000).ceil();
  if (min <= 0) return '即将响铃';
  final d = min ~/ 1440, h = min % 1440 ~/ 60, m = min % 60;
  final parts = [if (d > 0) '$d 天', if (h > 0) '$h 小时', if (m > 0) '$m 分钟'];
  return '${parts.join(' ')}后响铃';
}

String dayName(DateTime target, DateTime now) {
  DateTime date(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  return switch (date(target).difference(date(now)).inDays) {
    0 => '今天',
    1 => '明天',
    2 => '后天',
    _ => '${target.month}月${target.day}日',
  };
}

const wakeKinds = {
  'math': ('算一算', Icons.calculate_outlined, '答对题目'),
  'fish': ('抓住小鱼', Icons.set_meal_rounded, '点移动的小鱼'),
  'memory': ('记住猫爪', Icons.grid_view_rounded, '记住点亮顺序'),
  'shake': ('轻摇手机', Icons.vibration_rounded, '轻轻摇动手机'),
  'dial': ('猫爪校准', Icons.speed_rounded, '指针进入色带时点按'),
  'extreme': ('大小切换', Icons.swap_vert, '交替选最大数和最小数'),
  'random': ('随机一款小游戏', Icons.shuffle_rounded, '每次从六款中抽一款'),
};
const levels = ['简单', '标准', '挑战'];
const fades = ['跟随设置', '直接响铃', '30 秒渐强'];

class WakeTask {
  final String kind;
  final int level;
  const WakeTask(this.kind, {this.level = 1});
  factory WakeTask.from(Map data) =>
      WakeTask(data['kind'], level: ((data['level'] as int?) ?? 1).clamp(0, 2));

  String get name => wakeKinds[kind]!.$1;
  IconData get icon => wakeKinds[kind]!.$2;
  String get detail => switch (kind) {
    'math' => ['1 道加法', '2 道加减法', '3 道乘加题'][level],
    'memory' => '记住 ${3 + level * 2} 步',
    'fish' => '抓到 ${4 + level * 3} 条鱼',
    'shake' => '轻摇 ${5 + level * 5} 次',
    'dial' => '积满 ${level + 2} 分 · ${levels[level]}',
    'extreme' => '交替比较 · ${level + 2} 轮',
    'random' => '随机抽取 · ${levels[level]}',
    _ => '按提示完成',
  };
  Map<String, dynamic> toJson() => {'kind': kind, 'level': level};
}

String taskSummary(List<WakeTask> list) =>
    list.isEmpty ? '普通关闭' : list.first.name;
int snoozeCount(Map a) {
  if ((a['snooze'] as int? ?? 0) <= 0) return 0;
  final n = a['limit'] as int? ?? -1;
  return n < 0 ? 5 : n.clamp(0, 5);
}

String snoozeSummary(int minutes, int limit) =>
    limit == 0 ? '禁止贪睡' : '最多 $limit 次 · 每次 5 分钟';

class Alarm {
  final int id, hour, minute, days, tone, snooze, at;
  final bool enabled, vibrate, snoozing, phones;
  final String label, mode, date, skip;
  final int reminder;
  final List<WakeTask> tasks;
  final int limit, used, duration, fadeMode, ramp, hold;
  final bool shrink;
  const Alarm({
    this.id = 0,
    required this.hour,
    required this.minute,
    this.days = 0,
    this.label = '起床啦',
    this.mode = 'weekly',
    this.date = '',
    this.skip = '',
    this.reminder = 0,
    this.tone = 0,
    this.snooze = 5,
    this.tasks = const [],
    this.limit = 2,
    this.used = 0,
    this.duration = 10,
    this.fadeMode = 0,
    this.ramp = 30,
    this.hold = 0,
    this.shrink = false,
    this.phones = false,
    this.vibrate = true,
    this.enabled = true,
    this.at = 0,
    this.snoozing = false,
  });
  factory Alarm.read(Map a) => Alarm(
    id: a['id'],
    hour: a['hour'],
    minute: a['minute'],
    days: (a['days'] as int).clamp(0, 127),
    tone: a['tone'],
    snooze: snoozeCount(a) == 0 ? 0 : 5,
    // 旧版不限次数收敛到五次，已关闭贪睡的闹钟保持关闭。
    tasks: [
      for (final t in ((a['tasks'] as List?) ?? []).take(1).cast<Map>())
        if (wakeKinds.containsKey(t['kind']))
          WakeTask.from(t)
        else if (t['kind'] == 'photo' || t['kind'] == 'code')
          WakeTask('dial', level: ((t['level'] as int?) ?? 1).clamp(0, 2)),
    ],
    limit: snoozeCount(a),
    used: a['used'] ?? 0,
    duration: a['duration'] ?? 10,
    fadeMode: ((a['fadeMode'] as int?) ?? 0).clamp(0, 2),
    ramp: const [10, 30, 60, 90].contains(a['ramp']) ? a['ramp'] : 30,
    hold: const [2, 3, 5].contains(a['hold']) ? a['hold'] : 0,
    shrink: false,
    phones: a['phones'] == true,
    vibrate: a['vibrate'],
    enabled: a['enabled'],
    at: a['at'],
    label: a['label'],
    mode: a['mode'] ?? 'weekly',
    date: a['date'] ?? '',
    skip: a['skip'] ?? '',
    reminder: a['reminder'] ?? 0,
    snoozing: a['snoozing'] == true,
  );
  String encode([bool? on]) => jsonEncode({
    'id': id,
    'hour': hour,
    'minute': minute,
    'days': days,
    'mode': mode,
    'date': date,
    'skip': skip,
    'reminder': reminder,
    'label': label,
    'tone': tone,
    'snooze': limit > 0 ? 5 : 0,
    'tasks': tasks.take(1).toList(),
    'limit': limit.clamp(0, 5),
    'duration': duration,
    'fadeMode': fadeMode,
    'ramp': ramp,
    'hold': hold,
    'shrink': false,
    'phones': phones,
    'vibrate': vibrate,
    'enabled': on ?? enabled,
  });
  String skipForEdit(int h, int m, int mask, String ruleMode, DateTime now) =>
      repeats &&
          h == hour &&
          m == minute &&
          mask == days &&
          ruleMode == mode &&
          skipPending(now)
      ? skip
      : '';

  bool skipPending(DateTime now) {
    final d = DateTime.tryParse(skip);
    return d != null &&
        DateTime(d.year, d.month, d.day, hour, minute).isAfter(now);
  }

  bool get repeats =>
      mode == 'workday' || mode == 'restday' || (mode == 'weekly' && days != 0);
  String get rule => switch (mode) {
    'date' => date,
    'workday' => '中国大陆工作日',
    'restday' => '中国大陆休息日',
    _ => cycle(days),
  };
  String get time => hm(hour, minute);
  DateTime get next => DateTime.fromMillisecondsSinceEpoch(at);
}

final messenger = GlobalKey<ScaffoldMessengerState>();
void tip(String text) {
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
}

// 原生层持有唯一的闹钟记录，界面只显示系统编排成功后的结果。
class Book extends ChangeNotifier {
  bool soonest = false;
  int gain = 100;
  Set<int> failedIds = {};
  static const bridge = MethodChannel('meow/alarms');
  String versionName = "";
  Set<int> stars = {};
  int theme = 0, test = 0, cat = 0, garden = 0;
  bool motion = true, petSound = true;
  bool battery = true,
      restricted = false,
      overlay = false,
      autoOpen = false,
      hidePower = false;
  int systemAt = 0, arrived = 0, due = 0;
  bool intro = true, guided = true, cardChoice = false, hideCard = false;
  String startup = '', lockDisplay = '', popup = '';
  String brand = '';
  List<Map> events = [];
  String stage = '';
  bool pin = true, reminderAllowed = true;
  int armed = 0;
  bool get warnPower => !hidePower && (!battery || restricted);
  bool exact = true,
      notifications = true,
      full = true,
      audible = true,
      fade = false,
      ringing = false,
      ready = false;
  Map<int, String> sounds = {};
  String soundName(int i) => tones[i] ?? sounds[i] ?? '音频不可用';
  int invalidAlarms = 0;
  // 只有收到新快照时才重新计算下次响铃，秒级计时不重复排序。
  List<Alarm> _alarms = const [];
  List<Alarm>? _ordered;
  Alarm? _next;
  List<Alarm> get alarms => _alarms;
  Alarm? get next => _next;
  set alarms(List<Alarm> rows) {
    _alarms = List.unmodifiable(rows);
    _ordered = null;
    _next = null;
    for (final a in _alarms) {
      if (a.enabled && (_next == null || a.at < _next!.at)) _next = a;
    }
  }

  List<Alarm> get ordered => _ordered ??= List<Alarm>.unmodifiable(
    _alarms.toList()..sort((a, b) {
      final cmp = (a.enabled ? a.at : 1 << 60).compareTo(
        b.enabled ? b.at : 1 << 60,
      );
      return cmp == 0 ? a.id.compareTo(b.id) : cmp;
    }),
  );
  Map<String, String> get issues => {
    if (!exact) 'exact': '允许闹钟和提醒',
    if (!notifications) 'notifications': '开启高优先级响铃通知',
    if (!full) 'full': '允许锁屏全屏提醒',
    if (!audible) 'volume': '调高系统闹钟音量',
  };
  void listen() {
    bridge.setMethodCallHandler((call) async {
      if (call.method == 'refresh') await run('state');
    });
  }

  Future<bool> run(String method, [dynamic data]) async {
    try {
      final raw = await bridge.invokeMethod<String>(method, data);
      if (method == 'preview' || method == 'quiet' || method == 'pet')
        return true;
      final r = jsonDecode(raw!);
      soonest = r['soonest'] ?? false;
      gain = r['gain'] ?? 100;
      failedIds = Set<int>.from(r['failedIds'] ?? []);
      sounds = {
        for (final e in (r['sounds'] ?? {}).entries)
          int.parse(e.key): e.value as String,
      };
      battery = r['battery'] ?? true;
      restricted = r['restricted'] ?? false;
      pin = r['pin'] ?? true;
      armed = r['armed'] ?? 0;
      reminderAllowed = r['reminderAllowed'] ?? true;
      arrived = r['arrived'] ?? 0;
      due = r['due'] ?? 0;
      intro = r['intro'] ?? true;
      guided = r['guided'] ?? true;
      startup = r['startup'] ?? '';
      lockDisplay = r['lockDisplay'] ?? '';
      popup = r['popup'] ?? '';
      hideCard = r['hideCard'] ?? false;
      cardChoice = r['cardChoice'] ?? false;
      brand = r['brand'] ?? '';
      events = (r['events'] as List? ?? [])
          .whereType<Map>()
          .where((e) => e['time'] is int && e['event'] is String)
          .toList();
      stage = r['stage'] ?? '';
      overlay = r['overlay'] ?? false;
      autoOpen = r['autoOpen'] ?? false;
      hidePower = r['hidePower'] ?? false;
      systemAt = r['systemAt'] ?? 0;
      exact = r['exact'];
      notifications = r['notifications'];
      full = r['full'];
      audible = r['audible'];
      test = r['test'];
      ringing = r['ringing'];
      versionName = r["versionName"] ?? "";
      stars = ((r['stars'] as String?) ?? '')
          .split(',')
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
      theme = r['theme'];
      cat = ((r['cat'] as int?) ?? 0).clamp(0, cats.length - 1);
      petSound = r['petSound'] ?? true;
      garden = ((r['garden'] as int?) ?? 0).clamp(0, 5);
      motion = r['motion'] ?? true;
      fade = r['fade'];
      final rows = <Alarm>[];
      invalidAlarms = 0;
      for (final row in r['alarms']) {
        try {
          final a = Alarm.read(row);
          if (a.hour < 0 ||
              a.hour >= 24 ||
              a.minute < 0 ||
              a.minute >= 60 ||
              a.at < 0 ||
              a.at > 8640000000000000) {
            invalidAlarms++;
            continue;
          }
          rows.add(a);
        } on TypeError {
          invalidAlarms++;
        }
      }
      alarms = rows
        ..sort((a, b) {
          int c = a.time.compareTo(b.time);
          return c != 0 ? c : a.id.compareTo(b.id);
        });
      ready = true;
      notifyListeners();
      return true;
    } on PlatformException catch (e) {
      tip(e.message ?? '操作失败，请重试');
      return false;
    }
  }

  Future<bool> allowed(BuildContext context) async {
    if (exact && notifications) return true;
    final issue = exact ? 'notifications' : 'exact';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(exact ? '开启响铃通知' : '允许精确闹钟'),
        content: Text(
          exact
              ? '需要在通知栏显示关闭和贪睡按钮。请允许通知，并将“闹钟响铃”设为高优先级。授权后请再次点击原操作。'
              : '请在系统设置中允许“闹钟和提醒”，返回后再保存。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('去开启'),
          ),
        ],
      ),
    );
    if (ok == true) await run(issue);
    return false;
  }
}

// 闹钟按整分钟调度，向上取整以免提前叫醒。
Alarm napAlarm(DateTime start, int minutes) {
  final end = start.add(Duration(minutes: minutes));
  final d = end.second == 0 && end.millisecond == 0 && end.microsecond == 0
      ? end
      : end.add(const Duration(minutes: 1));
  return Alarm(
    snooze: 0,
    limit: 0,
    hour: d.hour,
    minute: d.minute,
    mode: 'date',
    date: d.toIso8601String().split('T').first,
    label: '小睡 $minutes 分钟',
  );
}
