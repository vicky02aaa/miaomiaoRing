import 'dart:convert';
import 'package:flutter/material.dart';
import 'model.dart';
import 'sunrise.dart';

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
  DateTime get date => DateTime.parse(day);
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

class HistoryPage extends StatefulWidget {
  final Book book;
  const HistoryPage(this.book, {super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> with WidgetsBindingObserver {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  List<WakeRecord> records = [];
  bool loading = true, failed = false;
  int request = 0;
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
      final list =
          (jsonDecode(raw ?? '[]') as List)
              .map((r) => WakeRecord(r as Map))
              .toList()
            ..sort((a, b) {
              final day = b.day.compareTo(a.day);
              return day == 0 ? b.due.compareTo(a.due) : day;
            });
      if (!mounted || request != stamp) return;
      setState(() {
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
    setState(() => month = DateTime(month.year, month.month + n));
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
    for (final r in records) {
      groups.putIfAbsent(monthWeek(r.date), () => []).add(r);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        automaticallyImplyLeading: false,
        actions: [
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
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9, left: 6),
                            child: Text(
                              '本月 ${records.length} 次 · 完成 ${records.where((r) => r.status == "completed").length} 次',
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
