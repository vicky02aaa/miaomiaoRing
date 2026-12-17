import 'dart:convert';
import 'package:flutter/material.dart';
import 'model.dart';
import 'sunrise.dart';

// 每行独立解析。日期必须与查询月份一致，禁止把无效日期自动进位到下个月。
List<WakeRecord> readMonth(List rows, String month) {
  final result = <WakeRecord>[];
  for (final row in rows) {
    if (row is! Map) continue;
    try {
      final r = WakeRecord(row);
      final d = DateTime.tryParse(r.day);
      if (d == null || r.day != '$month-${two(d.day)}' || monthKey(d) != month)
        continue;
      if ([
        r.due,
        r.firstReceived,
        r.firstRing,
        r.ended,
      ].any((t) => t < 0 || t > 8640000000000000))
        continue;
      result.add(r);
    } on TypeError {
      continue;
    }
  }
  return result;
}

class WakeRecord {
  final String key, day, time, label, status, game;
  final int due, firstReceived, firstRing, ended, elapsed, cat, snoozes, hold;
  WakeRecord(Map row)
    : key = row['key'] ?? '',
      day = row['day'] ?? '',
      time = row['time'] ?? '',
      label = row['label'] ?? '起床啦',
      status = row['status'] ?? '',
      game = row['game'] ?? '',
      due = row['due'] ?? 0,
      firstReceived = row['firstReceived'] ?? 0,
      firstRing = row['firstRing'] ?? 0,
      ended = row['ended'] ?? 0,
      elapsed = row['elapsed'] ?? 0,
      cat = ((row['cat'] as int?) ?? 0).clamp(0, cats.length - 1),
      snoozes = row['snoozes'] ?? 0,
      hold = row['hold'] ?? 0;
  late final DateTime date = DateTime.parse(day);
  String get result => switch (status) {
    'completed' => '已完成',
    'timeout' => '超时未完成',
    'emergency' => '紧急停止',
    'snoozed' => '已贪睡',
    'cancelled' => '已取消贪睡',
    'interrupted' => '响铃中断',
    'ringing' => '已响铃 · 结果待确认',
    _ => '已触发 · 结果待确认',
  };
  String get delay => ended == 0 ? '—' : '+${formatElapsed(elapsed)}';
  String get gameName {
    final name = wakeKinds[game]?.$1;
    if (hold > 0) return '${name == null ? '' : '$name · '}长按 $hold 秒';
    return name ?? (firstRing == 0 ? '未开始' : '普通关闭');
  }

  Mood get mood => switch (status) {
    'completed' => Mood.cheer,
    'timeout' || 'emergency' || 'interrupted' => Mood.pout,
    'snoozed' => Mood.sleep,
    _ => Mood.idle,
  };
}

String formatElapsed(int milliseconds) {
  final total = (milliseconds ~/ 1000).clamp(0, 1 << 40);
  final h = total ~/ 3600, m = total ~/ 60 % 60, s = total % 60;
  return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

int monthWeek(DateTime d) =>
    ((d.day - 1 + DateTime(d.year, d.month).weekday - 1) ~/ 7) + 1;
String monthKey(DateTime d) => '${d.year}-${two(d.month)}';

// 统计只基于已有闹钟事件，不推断实际睡眠或起床行为。
enum HistoryFilter { all, completed, other, pending, emergency, timeout }

bool resolved(WakeRecord r) => const {
  'completed',
  'timeout',
  'emergency',
  'interrupted',
  'cancelled',
}.contains(r.status);

class WakeStats {
  final List<WakeRecord> records;
  WakeStats(Iterable<WakeRecord> rows) : records = List.unmodifiable(rows);
  int get total => records.length;
  // 按星期聚合，排除尚未结束的记录。
  List<WakeStats> get weekdays {
    final buckets = List.generate(7, (_) => <WakeRecord>[]);
    for (final r in records) {
      if (resolved(r)) buckets[r.date.weekday - 1].add(r);
    }
    return buckets.map(WakeStats.new).toList();
  }

  int get finished => records.where(resolved).length;
  int get completed => records.where((r) => r.status == 'completed').length;
  int get pending => total - finished;
  int get other => finished - completed;
  int get snoozes => records.fold(0, (n, r) => n + r.snoozes.clamp(0, 1000000));
  late final List<WakeRecord> measured = records
      .where((r) => r.status == 'completed' && r.ended > 0 && r.due > 0)
      .toList();
  int? get average => measured.isEmpty
      ? null
      : (measured.fold(0, (n, r) => n + r.elapsed) / measured.length).round();
  int get prompt => measured.where((r) => r.elapsed <= 60000).length;
  int? get completionPercent =>
      finished == 0 ? null : (100 * completed / finished).round();
  List<WakeRecord> forDay(int day) =>
      records.where((r) => r.date.day == day).toList();
  // 旧记录没有独立的游戏开始时间，按原定响铃时间计算整次唤醒耗时。
  late final Map<String, WakeStats> games = {
    for (final kind in wakeKinds.keys)
      if (kind != 'random' && records.any((r) => r.game == kind))
        kind: WakeStats(records.where((r) => r.game == kind)),
  };
  WakeStats forWeek(int week) =>
      WakeStats(records.where((r) => monthWeek(r.date) == week));
}

class MonthlyStats extends StatelessWidget {
  final DateTime month;
  final WakeStats stats;
  final ValueChanged<int> onDay;
  const MonthlyStats(this.month, this.stats, this.onDay, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final success = dark ? const Color(0xff91d8c1) : const Color(0xff247e65);
    final successFill = dark
        ? const Color(0xff254e43)
        : const Color(0xffd5eee3);
    final otherFill = dark ? const Color(0xff633c43) : const Color(0xffffdcd9);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = DateTime(month.year, month.month, 1).weekday - 1;
    final games = stats.games;
    final weeks = monthWeek(DateTime(month.year, month.month, days));
    Widget panel(List<Widget> children) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: s.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
    Widget metric(String title, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
    return ListView(
      key: const ValueKey('monthly-stats'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        panel([
          Row(
            children: [
              metric('记录次数', '${stats.total} 次'),
              metric(
                '完成率',
                stats.completionPercent == null
                    ? '—'
                    : '${stats.completionPercent}%',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              metric(
                '平均完成耗时',
                stats.average == null ? '—' : formatElapsed(stats.average!),
              ),
              metric('贪睡次数', '${stats.snoozes} 次'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '已完成 ${stats.completed} · 其他结束 ${stats.other} · 待确认 ${stats.pending}',
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
          ),
          Text(
            '1 分钟内完成 ${stats.prompt}/${stats.measured.length} 次（有耗时的已完成记录）',
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            '完成率仅统计已结束的记录；耗时自原定响铃起算，不代表实际睡眠或起床。',
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
          ),
        ]),
        const SizedBox(height: 12),
        if (stats.finished > 0) ...[
          panel([
            const Text(
              '按星期看完成率',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const Text('本月已完成 / 已结束 · 无记录显示横线'),
            for (final (i, group) in stats.weekdays.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text('周${"一二三四五六日"[i]}  '),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (group.completionPercent ?? 0) / 100,
                        color: success,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    SizedBox(
                      width: 88,
                      child: Text(
                        group.finished == 0
                            ? '—'
                            : '${group.completed}/${group.finished}  ${group.completionPercent}%',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
          ]),
          const SizedBox(height: 12),
        ],
        panel([
          const Text(
            '月历',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in week)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          for (int row = 0; row < weeks; row++)
            Row(
              children: [
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final day = row * 7 + col - offset + 1;
                        if (day < 1 || day > days)
                          return const SizedBox(height: 46);
                        final dayStats = WakeStats(stats.forDay(day));
                        final hasRecords = dayStats.total > 0;
                        return Semantics(
                          label:
                              '${month.month} 月 $day 日，${dayStats.total} 条记录，完成 ${dayStats.completed} 条',
                          button: hasRecords,
                          child: InkWell(
                            key: ValueKey('stat-day-$day'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: hasRecords ? () => onDay(day) : null,
                            child: Container(
                              height: 46,
                              margin: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: dayStats.other > 0
                                    ? otherFill
                                    : dayStats.completed > 0
                                    ? successFill
                                    : dayStats.pending > 0
                                    ? s.surfaceContainerHighest
                                    : Colors.transparent,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$day',
                                    style: TextStyle(
                                      fontWeight: hasRecords
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  if (hasRecords)
                                    Text(
                                      '${dayStats.completed}/${dayStats.total}',
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Text(
            '日期下方为完成数 / 记录数；点按有记录的日期查看详情。',
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
          ),
        ]),
        const SizedBox(height: 12),
        if (games.isNotEmpty) ...[
          panel([
            const Text(
              '小游戏唤醒',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            for (final item in games.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(wakeKinds[item.key]!.$2),
                title: Text(wakeKinds[item.key]!.$1),
                subtitle: Text(
                  '完成 ${item.value.completed} 次 · 平均耗时 ${item.value.average == null ? '—' : formatElapsed(item.value.average!)}',
                ),
              ),
            Text(
              '从原定响铃到完成，含贪睡时间。仅统计已完成记录的耗时。',
              style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
            ),
          ]),
          const SizedBox(height: 12),
        ],
        panel([
          const Text(
            '每周完成情况',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          const SizedBox(height: 12),
          for (int w = 1; w <= weeks; w++) ...[
            Builder(
              builder: (context) {
                final data = stats.forWeek(w);
                return Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: Text('第$w周', style: const TextStyle(fontSize: 12)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 12,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (data.total == 0)
                                Expanded(
                                  child: ColoredBox(
                                    color: s.surfaceContainerHighest,
                                  ),
                                ),
                              if (data.completed > 0)
                                Expanded(
                                  flex: data.completed,
                                  child: ColoredBox(color: success),
                                ),
                              if (data.other > 0)
                                Expanded(
                                  flex: data.other,
                                  child: ColoredBox(color: s.error),
                                ),
                              if (data.pending > 0)
                                Expanded(
                                  flex: data.pending,
                                  child: ColoredBox(color: s.outlineVariant),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 45,
                      child: Text(
                        '${data.completed}/${data.total}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 13),
          ],
          Wrap(
            spacing: 12,
            children: [
              for (final item in [
                ('完成', success),
                ('其他结束', s.error),
                ('待确认', s.outlineVariant),
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 9, height: 9, color: item.$2),
                    const SizedBox(width: 4),
                    Text(item.$1, style: const TextStyle(fontSize: 11)),
                  ],
                ),
            ],
          ),
        ]),
      ],
    );
  }
}

class HistoryPage extends StatefulWidget {
  final Book book;
  const HistoryPage(this.book, {super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> with WidgetsBindingObserver {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  List<WakeRecord> records = [];
  bool loading = true, failed = false, statistics = false;
  int? selectedDay;
  HistoryFilter filter = HistoryFilter.all;
  int request = 0, invalidRows = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    final stamp = ++request;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final raw = await Book.bridge.invokeMethod<String>(
        'history',
        monthKey(month),
      );
      final rows = jsonDecode(raw ?? '[]') as List;
      final list = readMonth(rows, monthKey(month))
        ..sort((a, b) {
          final day = b.day.compareTo(a.day);
          return day == 0 ? b.due.compareTo(a.due) : day;
        });
      if (!mounted || request != stamp) return;
      setState(() {
        invalidRows = rows.length - list.length;
        records = list;
        loading = false;
      });
    } catch (_) {
      if (!mounted || request != stamp) return;
      setState(() {
        loading = false;
        failed = true;
        records = [];
      });
    }
  }

  void move(int n) {
    setState(() {
      month = DateTime(month.year, month.month + n);
      selectedDay = null;
      filter = HistoryFilter.all;
    });
    load();
  }

  void detail(WakeRecord r) {
    String stamp(int n) {
      if (n <= 0) return '尚未记录';
      final d = DateTime.fromMillisecondsSinceEpoch(n);
      return '${d.year}-${two(d.month)}-${two(d.day)} ${hm(d.hour, d.minute)}:${two(d.second)}';
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
          children: [
            Text(r.label, style: Theme.of(c).textTheme.titleLarge),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('原定响铃'),
              trailing: Text('${r.day} ${r.time}'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('实际首次响铃'),
              trailing: Text(stamp(r.firstRing)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('结束时间'),
              trailing: Text(stamp(r.ended)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('结果'),
              trailing: Text(r.result),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('贪睡次数'),
              trailing: Text('${r.snoozes} 次'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('唤醒任务'),
              trailing: Text(r.gameName),
            ),
            Text(
              '耗时从原定响铃到本次结束，包含贪睡及排队等待。',
              style: Theme.of(c).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget entry(WakeRecord r, bool showDate) {
    final s = Theme.of(context).colorScheme;
    final ok = r.status == 'completed';
    final color = ok
        ? (Theme.of(context).brightness == Brightness.dark
              ? const Color(0xff90dcc8)
              : const Color(0xff11705e))
        : (r.ended > 0 ? s.error : s.onSurfaceVariant);
    return InkWell(
      onTap: () => detail(r),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 45,
              child: showDate
                  ? Column(
                      children: [
                        Text(
                          '${r.date.day}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: s.onSurface,
                          ),
                        ),
                        Text(
                          '周${week[r.date.weekday - 1]}',
                          style: TextStyle(
                            color: s.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 9,
                    runSpacing: 0,
                    children: [
                      Text(
                        r.time,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        r.delay,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${r.label} · ${r.result}${r.snoozes > 0 ? ' · 贪睡 ${r.snoozes} 次' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 58,
              height: 54,
              child: CustomPaint(
                painter: Sunrise(
                  Theme.of(context).brightness == Brightness.dark,
                  cat: r.cat,
                  garden: widget.book.garden,
                  portrait: true,
                  mood: r.mood,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final latest = DateTime.now();
    final groups = <int, List<WakeRecord>>{};
    final visible = records
        .where(
          (r) =>
              (selectedDay == null || selectedDay == r.date.day) &&
              switch (filter) {
                HistoryFilter.all => true,
                HistoryFilter.completed => r.status == 'completed',
                HistoryFilter.other => resolved(r) && r.status != 'completed',
                HistoryFilter.emergency => r.status == 'emergency',
                HistoryFilter.timeout => r.status == 'timeout',
                HistoryFilter.pending => !resolved(r),
              },
        )
        .toList();
    for (final r in visible) {
      groups.putIfAbsent(monthWeek(r.date), () => []).add(r);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: statistics ? '查看记录' : '本月统计',
            icon: Icon(
              statistics ? Icons.list_alt_rounded : Icons.bar_chart_rounded,
            ),
            onPressed: () => setState(() => statistics = !statistics),
          ),
          IconButton(
            tooltip: '刷新历史',
            onPressed: load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 64,
        selectedIndex: 1,
        onDestinationSelected: (i) {
          if (i == 0) Navigator.pop(context);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.alarm_outlined), label: '闹钟'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_rounded),
            label: '历史记录',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Material(
                    color: s.surface,
                    borderRadius: BorderRadius.circular(20),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: '上个月',
                          onPressed: () => move(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Text(
                            '${month.year} 年 ${month.month} 月',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '下个月',
                          onPressed:
                              month.isBefore(
                                DateTime(latest.year, latest.month),
                              )
                              ? () => move(1)
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!loading && !failed && invalidRows > 0)
                  Text('已跳过 $invalidRows 条异常记录，本月统计仅含有效数据'),
                if (loading)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (failed)
                  Expanded(
                    child: Center(
                      child: TextButton.icon(
                        onPressed: load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('读取失败，点按重试'),
                      ),
                    ),
                  )
                else if (statistics)
                  Expanded(
                    child: MonthlyStats(
                      month,
                      WakeStats(records),
                      (day) => setState(() {
                        selectedDay = day;
                        filter = HistoryFilter.all;
                        statistics = false;
                      }),
                    ),
                  )
                else if (records.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 124,
                            height: 92,
                            child: CustomPaint(
                              painter: Sunrise(
                                Theme.of(context).brightness == Brightness.dark,
                                cat: widget.book.cat,
                                garden: widget.book.garden,
                                portrait: true,
                                mood: Mood.sleep,
                              ),
                            ),
                          ),
                          const Text(
                            '本月还没有闹钟记录',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              '正式闹钟响铃后自动记录，试响和练习不计入。',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedDay == null
                                      ? '全部日期'
                                      : '${month.month} 月 $selectedDay 日',
                                  style: TextStyle(color: s.onSurfaceVariant),
                                ),
                              ),
                              if (selectedDay != null)
                                IconButton(
                                  tooltip: '清除日期筛选',
                                  onPressed: () =>
                                      setState(() => selectedDay = null),
                                  icon: const Icon(Icons.close),
                                ),
                              DropdownButton<HistoryFilter>(
                                value: filter,
                                underline: const SizedBox.shrink(),
                                items: [
                                  for (final item in [
                                    (HistoryFilter.all, '全部结果'),
                                    (HistoryFilter.completed, '已完成'),
                                    (HistoryFilter.other, '其他结束'),
                                    (HistoryFilter.pending, '待确认'),
                                    (HistoryFilter.emergency, '紧急停止'),
                                    (HistoryFilter.timeout, '超时未完成'),
                                  ])
                                    DropdownMenuItem(
                                      value: item.$1,
                                      child: Text(
                                        item.$2,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                ],
                                onChanged: (value) => setState(
                                  () => filter = value ?? HistoryFilter.all,
                                ),
                              ),
                            ],
                          ),
                          if (visible.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: Text('没有符合筛选条件的记录')),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9, left: 6),
                            child: Text(
                              '当前 ${visible.length} 次 · 完成 ${visible.where((r) => r.status == "completed").length} 次',
                              style: TextStyle(color: s.onSurfaceVariant),
                            ),
                          ),
                          for (final g in groups.entries) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(6, 8, 0, 9),
                              child: Text(
                                '第 ${g.key} 周',
                                style: TextStyle(
                                  color: s.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Material(
                              color: s.surface,
                              borderRadius: BorderRadius.circular(22),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (int i = 0; i < g.value.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        indent: 14,
                                        endIndent: 14,
                                      ),
                                    entry(
                                      g.value[i],
                                      i == 0 ||
                                          g.value[i - 1].day != g.value[i].day,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
