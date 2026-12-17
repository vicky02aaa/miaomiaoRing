import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'model.dart';
import 'manage.dart';
import 'tasks.dart';

class Editor extends StatefulWidget {
  final Alarm? alarm;
  final Book book;
  final int? initialHour;
  const Editor(this.book, this.alarm, {this.initialHour, super.key});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late bool phones;
  late int hour, minute, days, tone, snooze;
  late bool vibrate;
  late int limit, duration, fade, ramp, hold;
  late bool shrink;
  late List<WakeTask> tasks;
  bool busy = false;
  late String mode, date;
  late int reminder;
  late TextEditingController label;
  late FixedExtentScrollController hours, minutes;
  @override
  void initState() {
    super.initState();
    final now = DateTime.now().add(const Duration(minutes: 2));
    final a =
        widget.alarm ??
        Alarm(
          hour: widget.initialHour ?? now.hour,
          minute: widget.initialHour == null ? now.minute : 0,
        );
    hour = a.hour;
    minute = a.minute;
    days = a.days;
    mode = a.mode;
    date = a.date;
    reminder = a.reminder;
    tone = a.tone;
    phones = a.phones;
    snooze = a.snooze;
    vibrate = a.vibrate;
    tasks = a.tasks;
    limit = a.limit;
    duration = a.duration;
    fade = a.fadeMode;
    ramp = a.ramp;
    hold = a.hold;
    shrink = a.shrink;
    label = TextEditingController(text: widget.alarm?.label ?? '');
    hours = FixedExtentScrollController(initialItem: hour);
    minutes = FixedExtentScrollController(initialItem: minute);
  }

  @override
  void dispose() {
    widget.book.run('quiet');
    label.dispose();
    hours.dispose();
    minutes.dispose();
    super.dispose();
  }

  Alarm makeAlarm(List<WakeTask> list) => Alarm(
    id: widget.alarm?.id ?? 0,
    hour: hour,
    minute: minute,
    days: days,
    mode: mode,
    date: date,
    // 非排期编辑不应撤销用户已确认的跳过日期。
    skip:
        widget.alarm?.skipForEdit(hour, minute, days, mode, DateTime.now()) ??
        '',
    reminder: reminder,
    tone: tone,
    phones: phones,
    snooze: snooze,
    vibrate: vibrate,
    tasks: list,
    limit: limit,
    duration: duration,
    fadeMode: fade,
    ramp: ramp,
    hold: hold,
    shrink: shrink,
    label: label.text.trim().isEmpty ? '起床啦' : label.text.trim(),
  );

  Future<void> wake() async {
    final result = await Navigator.push<List<WakeTask>>(
      context,
      MaterialPageRoute(
        builder: (_) => WakeEditor(tasks, widget.book, makeAlarm),
      ),
    );
    if (mounted && result != null) setState(() => tasks = result);
  }

  Future<void> rules() async {
    final result = await Navigator.push<(int, int, int, int, int, int, bool)>(
      context,
      MaterialPageRoute(
        builder: (_) => RuleEditor(
          snooze,
          limit,
          duration,
          fade,
          ramp,
          hold,
          shrink,
          tasks.isNotEmpty,
          widget.book.fade,
        ),
      ),
    );
    if (mounted && result != null)
      setState(() {
        snooze = result.$1;
        limit = result.$2;
        duration = result.$3;
        fade = result.$4;
        ramp = result.$5;
        hold = result.$6;
        shrink = result.$7;
      });
  }

  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (mode == 'date') {
      final d = DateTime.tryParse(date);
      if (d == null ||
          !DateTime(
            d.year,
            d.month,
            d.day,
            hour,
            minute,
          ).isAfter(DateTime.now())) {
        tip('请选择未来的日期和响铃时间');
        return;
      }
    }
    if (!await widget.book.allowed(context) || !mounted || busy) return;
    setState(() => busy = true);
    final a = makeAlarm(tasks);
    if (widget.book.alarms.any(
      (b) =>
          a.id != b.id &&
          b.enabled &&
          a.time == b.time &&
          a.mode == b.mode &&
          (a.mode == 'date' ? a.date == b.date : a.days == b.days),
    )) {
      final yes = await confirmAction(
        context,
        '同一时间已有闹钟',
        '已有相同日期规则的 ${a.time} 闹钟，仍要保存吗？',
      );
      if (!mounted) return;
      if (!yes) {
        setState(() => busy = false);
        return;
      }
    }
    final ok = await widget.book.run('save', a.encode());
    if (!mounted) return;
    if (ok) {
      final list = widget.book.alarms;
      final saved = a.id > 0
          ? list.firstWhere((v) => v.id == a.id)
          : list.reduce((x, y) => x.id > y.id ? x : y);
      Navigator.pop(context);
      tip('${saved.time} 已开启，${left(saved.at, DateTime.now())}');
    } else {
      setState(() => busy = false);
    }
  }

  Future<void> remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('删除 ${widget.alarm!.time} 的闹钟？'),
        content: Text(widget.alarm!.label),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true &&
        await widget.book.run('delete', widget.alarm!.id) &&
        mounted)
      Navigator.pop(context);
  }

  Widget wheel(
    int count,
    FixedExtentScrollController controller,
    ValueChanged<int> onChanged,
  ) {
    return Expanded(
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: 56,
        selectionOverlay: null,
        diameterRatio: 1.5,
        looping: true,
        onSelectedItemChanged: onChanged,
        children: List.generate(
          count,
          (i) => Center(
            child: Text(
              two(i),
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget choice(String text, bool on, VoidCallback tap) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? s.primary : s.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: on ? s.onPrimary : s.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> selectTone() async {
    final book = widget.book;
    String query = '';
    int filter = 0;
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
          child: SafeArea(
            child: FractionallySizedBox(
              heightFactor: .78,
              child: ListenableBuilder(
                listenable: book,
                builder: (context, _) {
                  final ids =
                      [
                        ...book.sounds.keys.toList().reversed,
                        ...tones.keys,
                      ].where(
                        (id) =>
                            book.soundName(id).toLowerCase().contains(query) &&
                            (filter == 0 ||
                                filter == 1 && book.stars.contains(id) ||
                                filter == 2 && tones.containsKey(id) ||
                                filter == 3 && book.sounds.containsKey(id)),
                      );
                  return ListView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    children: [
                      Center(
                        child: Text(
                          '选择铃声',
                          style: Theme.of(c).textTheme.titleLarge,
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.audio_file_outlined),
                        title: const Text('导入本地音频'),
                        subtitle: const Text('复制到应用内 · 单个文件最多 50 MB'),
                        onTap: () async {
                          try {
                            final id = await Book.bridge.invokeMethod<int>(
                              'importSound',
                            );
                            if (id == null) return;
                            await book.run('state');
                            if (c.mounted) Navigator.pop(c, id);
                          } on PlatformException catch (e) {
                            tip(e.message ?? '导入失败');
                          }
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.video_file_outlined),
                        title: const Text('从本地视频提取铃声'),
                        subtitle: const Text('AAC 音轨 · 50 MB 以内 · 只保留音频'),
                        onTap: () async {
                          try {
                            final id = await Book.bridge.invokeMethod<int>(
                              'importVideo',
                            );
                            if (id == null) return;
                            await book.run('state');
                            if (c.mounted) Navigator.pop(c, id);
                          } on PlatformException catch (e) {
                            tip(e.message ?? '无法提取音轨');
                          }
                        },
                      ),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: '搜索铃声',
                          ),
                          onChanged: (s) =>
                              refresh(() => query = s.trim().toLowerCase()),
                        ),
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          for (int n = 0; n < 4; n++)
                            ChoiceChip(
                              label: Text(const ['全部', '收藏', '内置', '导入'][n]),
                              selected: filter == n,
                              onSelected: (_) => refresh(() => filter = n),
                            ),
                        ],
                      ),
                      if (ids.isEmpty) const ListTile(title: Text('没有匹配的铃声')),
                      for (final i in ids)
                        ListTile(
                          leading: IconButton(
                            tooltip: '试听${book.soundName(i)}',
                            onPressed: () => book.run(
                              'preview',
                              jsonEncode({'tone': i, 'phones': phones}),
                            ),
                            icon: const Icon(Icons.play_circle_outline_rounded),
                          ),
                          title: Text(
                            book.soundName(i),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            book.stars.contains(i) ? '★ 已收藏 · 长按取消' : '长按收藏',
                          ),
                          onLongPress: () {
                            final stars = {...book.stars};
                            if (!stars.add(i)) stars.remove(i);
                            book.run('stars', stars.join(','));
                          },
                          selected: i == tone,
                          trailing: i == tone
                              ? const Icon(Icons.check_rounded)
                              : i < 3
                              ? null
                              : IconButton(
                                  tooltip: '删除导入的副本',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    final yes = await showDialog<bool>(
                                      context: c,
                                      builder: (d) => AlertDialog(
                                        title: const Text('删除音频副本？'),
                                        content: const Text(
                                          '原文件不受影响。正在使用的铃声需要先更换并保存。',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(d),
                                            child: const Text('取消'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(d, true),
                                            child: const Text('删除'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (yes == true && c.mounted) {
                                      Navigator.pop(c);
                                      await book.run('removeSound', i);
                                    }
                                  },
                                ),
                          onTap: () => Navigator.pop(c, i),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await widget.book.run('quiet');
    if (mounted && selected != null) setState(() => tone = selected);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    Widget group(List<Widget> children) => Material(
      color: s.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '返回',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text((widget.alarm?.id ?? 0) == 0 ? '新建闹钟' : '编辑闹钟'),
        centerTitle: true,
        actions: [
          if ((widget.alarm?.id ?? 0) > 0)
            IconButton(
              tooltip: '删除闹钟',
              onPressed: remove,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: FilledButton(
            onPressed: busy ? null : save,
            child: const Text('保存并开启'),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 570),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
              children: [
                Container(
                  height: 172,
                  decoration: BoxDecoration(
                    color: s.surface,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 58,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: s.primary.withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      Row(
                        children: [
                          wheel(24, hours, (v) => hour = v),
                          const Text(
                            ':',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          wheel(60, minutes, (v) => minute = v),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                  child: Row(
                    children: [
                      const Text(
                        '重复',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Text(
                          mode == "weekly"
                              ? cycle(days)
                              : mode == "date"
                              ? date
                              : mode == "workday"
                              ? "工作日"
                              : "休息日",
                          textAlign: TextAlign.end,
                          style: TextStyle(color: s.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                if (mode == "weekly")
                  Row(
                    children: [
                      for (int i = 0; i < 7; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: SizedBox(
                              height: 44,
                              child: choice(
                                week[i],
                                days & (1 << i) != 0,
                                () => setState(() => days ^= 1 << i),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 8),
                if (mode == "weekly")
                  Row(
                    children: [
                      for (final pair in {
                        0: '仅一次',
                        31: '周一至五',
                        96: '周末',
                        127: '每天',
                      }.entries)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: SizedBox(
                              height: 39,
                              child: choice(
                                pair.value,
                                pair.key == days,
                                () => setState(() => days = pair.key),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                group([
                  ListTile(
                    title: const Text('日期规则'),
                    subtitle: Text(
                      mode == 'weekly'
                          ? '按星期重复或仅一次'
                          : mode == 'date'
                          ? '指定日期 · $date'
                          : '旧版规则继续生效，改选后无法重新选择',
                    ),
                    trailing: DropdownButton<String>(
                      value: ['date', 'weekly'].contains(mode) ? mode : null,
                      hint: const Text('旧版规则'),
                      items: const [
                        DropdownMenuItem(value: 'weekly', child: Text('按星期')),
                        DropdownMenuItem(value: 'date', child: Text('指定日期')),
                      ],
                      onChanged: (v) async {
                        if (v == null) return;
                        if (v == 'date') {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          final old = DateTime.tryParse(date);
                          final d = await showDatePicker(
                            context: context,
                            initialDate:
                                old != null &&
                                    !old.isBefore(today) &&
                                    old.year <= now.year + 10
                                ? old
                                : today,
                            firstDate: today,
                            lastDate: DateTime(now.year + 10, 12, 31),
                          );
                          if (d == null || !mounted) return;
                          setState(() {
                            date = '${d.year}-${two(d.month)}-${two(d.day)}';
                            mode = v;
                          });
                        } else {
                          setState(() => mode = v);
                        }
                      },
                    ),
                  ),
                  if (mode == 'date')
                    ListTile(
                      title: const Text('更改响铃日期'),
                      subtitle: Text(date),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final old = DateTime.tryParse(date);
                        final d = await showDatePicker(
                          context: context,
                          initialDate:
                              old != null &&
                                  !old.isBefore(today) &&
                                  old.year <= now.year + 10
                              ? old
                              : today,
                          firstDate: today,
                          lastDate: DateTime(now.year + 10, 12, 31),
                        );
                        if (d != null && mounted)
                          setState(
                            () => date =
                                '${d.year}-${two(d.month)}-${two(d.day)}',
                          );
                      },
                    ),
                  ListTile(
                    title: const Text('响铃前提醒'),
                    subtitle: const Text('独立通知，省电模式下可能延迟'),
                    trailing: DropdownButton<int>(
                      value: reminder,
                      items: [
                        for (final n in [0, 5, 10, 15, 30, 60])
                          DropdownMenuItem(
                            value: n,
                            child: Text(n == 0 ? '关闭' : '提前 $n 分钟'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => reminder = v);
                      },
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                group([
                  ListTile(
                    leading: Icon(Icons.pets_rounded, color: s.primary),
                    title: const Text(
                      '唤醒任务',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      tasks.isEmpty
                          ? (hold > 0 ? '长按 $hold 秒确认' : '普通关闭 · 六款小游戏或随机')
                          : taskSummary(tasks),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: wake,
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                  ListTile(
                    leading: Icon(Icons.snooze_rounded, color: s.primary),
                    title: const Text('响铃与贪睡'),
                    subtitle: Text(
                      '${snoozeSummary(snooze, limit)}\n最长响铃 $duration 分钟 · ${fade == 2 ? '$ramp 秒渐强' : fades[fade]}${hold > 0 ? ' · 长按 $hold 秒' : ''}',
                    ),
                    onTap: rules,
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ]),
                const SizedBox(height: 12),
                group([
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: label,
                      maxLength: 20,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        icon: Icon(Icons.edit_outlined),
                        hintText: '名称 · 起床啦',
                        counterText: '',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.music_note_outlined),
                    title: const Text('铃声'),
                    subtitle: Text(
                      widget.book.soundName(tone),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: selectTone,
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.headphones_rounded),
                    title: const Text('耳机模式'),
                    subtitle: Text(
                      phones
                          ? '使用媒体音量。无耳机或断开时改为振动。蓝牙音箱也可能被识别，请先试听。'
                          : '仅在确认耳机输出后播放',
                    ),
                    value: phones,
                    onChanged: (v) => setState(() => phones = v),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.vibration_rounded),
                    title: const Text('振动'),
                    value: vibrate,
                    onChanged: (v) => setState(() => vibrate = v),
                  ),
                ]),
                if (widget.alarm?.snoozing == true)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: Text('保存修改后将结束本次贪睡。'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
