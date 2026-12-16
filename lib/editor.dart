import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'model.dart';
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
  late int hour, minute, days, tone, snooze;
  late bool vibrate;
  late int limit, duration, fade;
  late List<WakeTask> tasks;
  bool busy = false;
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
    tone = a.tone;
    snooze = a.snooze;
    vibrate = a.vibrate;
    tasks = a.tasks;
    limit = a.limit;
    duration = a.duration;
    fade = a.fadeMode;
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
    tone: tone,
    snooze: snooze,
    vibrate: vibrate,
    tasks: list,
    limit: limit,
    duration: duration,
    fadeMode: fade,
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
    final result = await Navigator.push<(int, int, int, int)>(
      context,
      MaterialPageRoute(
        builder: (_) => RuleEditor(snooze, limit, duration, fade),
      ),
    );
    if (mounted && result != null)
      setState(() {
        snooze = result.$1;
        limit = result.$2;
        duration = result.$3;
        fade = result.$4;
      });
  }

  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (!await widget.book.allowed(context) || !mounted) return;
    setState(() => busy = true);
    final a = makeAlarm(tasks);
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
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                '选择铃声',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            for (int i = 0; i < tones.length; i++)
              ListTile(
                leading: IconButton(
                  tooltip: '试听${tones[i]}',
                  onPressed: () => widget.book.run('preview', i),
                  icon: const Icon(Icons.play_circle_outline_rounded),
                ),
                title: Text(tones[i]),
                trailing: i == tone ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(c, i),
              ),
            const SizedBox(height: 16),
          ],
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
        title: Text(widget.alarm == null ? '新建闹钟' : '编辑闹钟'),
        centerTitle: true,
        actions: [
          if (widget.alarm != null)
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
                          cycle(days),
                          textAlign: TextAlign.end,
                          style: TextStyle(color: s.primary),
                        ),
                      ),
                    ],
                  ),
                ),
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
                const SizedBox(height: 16),
                group([
                  ListTile(
                    leading: Icon(Icons.pets_rounded, color: s.primary),
                    title: const Text(
                      '唤醒任务',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      tasks.isEmpty ? '普通关闭 · 可选 6 种任务' : taskSummary(tasks),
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
                      '${snoozeSummary(snooze, limit)}\n最长响铃 $duration 分钟 · ${fades[fade]}',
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
                    trailing: Text(tones[tone]),
                    onTap: selectTone,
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
