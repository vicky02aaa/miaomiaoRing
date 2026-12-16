import 'package:flutter/material.dart';

import 'model.dart';

class WakeEditor extends StatefulWidget {
  final List<WakeTask> tasks;
  final Book book;
  final Alarm Function(List<WakeTask>) sample;
  const WakeEditor(this.tasks, this.book, this.sample, {super.key});
  @override
  State<WakeEditor> createState() => _WakeEditorState();
}

class _WakeEditorState extends State<WakeEditor> {
  late final List<WakeTask> steps = [...widget.tasks];
  Future<void> addTask(String kind) async {
    final i = steps.indexWhere((e) => e.kind == kind);
    if (i >= 0) {
      change(i);
      return;
    }
    final task = WakeTask(kind);
    setState(() => steps.add(task));
    change(steps.length - 1);
  }

  Future<void> change(int index) async {
    final t = steps[index];
    final next = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),

              for (int i = 0; i < 3; i++)
                ListTile(
                  leading: Icon(
                    i == t.level
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(levels[i]),
                  subtitle: Text(WakeTask(t.kind, level: i).detail),
                  onTap: () => Navigator.pop(ctx, i),
                ),
              if (index > 0)
                ListTile(
                  leading: const Icon(Icons.arrow_upward_rounded),
                  title: const Text('向前移动'),
                  onTap: () => Navigator.pop(ctx, 4),
                ),
              if (index < steps.length - 1)
                ListTile(
                  leading: const Icon(Icons.arrow_downward_rounded),
                  title: const Text('向后移动'),
                  onTap: () => Navigator.pop(ctx, 5),
                ),
              ListTile(
                leading: const Icon(Icons.remove_circle_outline),
                title: const Text('移除任务'),
                onTap: () => Navigator.pop(ctx, 6),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (next == null || !mounted) return;
    setState(() {
      if (next == 6)
        steps.removeAt(index);
      else if (next == 4 || next == 5)
        steps.insert(index + (next == 4 ? -1 : 1), steps.removeAt(index));
      else
        steps[index] = WakeTask(t.kind, level: next);
    });
  }

  Future<void> tryTasks(bool sound) async {
    final book = widget.book;
    if (!sound) {
      await book.run('practice', widget.sample(steps).encode());
      return;
    }
    if (book.test != 0) {
      await book.run('cancelTest');
      return;
    }
    if (!await book.allowed(context) || !mounted) return;
    if (await book.run('test', widget.sample(steps).encode())) {
      tip('15 秒后按当前组合试响，本次不提供贪睡');
    }
  }

  Widget tile(String kind, ColorScheme s) {
    final e = wakeKinds[kind]!;
    final index = steps.indexWhere((t) => t.kind == kind);
    final on = index >= 0;
    return Material(
      color: on ? s.primary.withValues(alpha: .1) : s.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(
          color: on ? s.primary.withValues(alpha: .6) : Colors.transparent,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => addTask(kind),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(e.$2, color: s.primary, size: 25),
                  const Spacer(),
                  Icon(
                    on
                        ? Icons.check_circle_rounded
                        : Icons.add_circle_outline_rounded,
                    size: 19,
                    color: on ? s.primary : s.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                e.$1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                on ? steps[index].detail : e.$3,
                style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('唤醒任务'),
        actions: [
          if (steps.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => steps.clear()),
              child: const Text('普通关闭'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    color: s.surface,
                  ),
                  padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.pets_rounded, color: s.primary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              steps.isEmpty
                                  ? '普通关闭'
                                  : '按顺序完成 ${steps.length} 项',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        steps.isEmpty
                            ? '点选下方任务，组合你的起床步骤。留空时可一键关闭闹钟。'
                            : '点任务调整难度、顺序或移除。完成最后一项时自动停铃。',
                        style: TextStyle(
                          color: s.onSurfaceVariant,
                          height: 1.55,
                          fontSize: 13,
                        ),
                      ),
                      for (int i = 0; i < steps.length; i++)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () => change(i),
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: s.primary,
                            foregroundColor: s.onPrimary,
                            child: Text('${i + 1}'),
                          ),
                          title: Text(steps[i].name),
                          subtitle: Text(steps[i].detail),
                          trailing: IconButton(
                            tooltip: '删除${steps[i].name}',
                            onPressed: () => setState(() => steps.removeAt(i)),
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 19, 0, 10),
                  child: Text(
                    '选择任务',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                LayoutBuilder(
                  builder: (c, box) => Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final kind in wakeKinds.keys)
                        SizedBox(
                          width: kind == 'dial'
                              ? box.maxWidth
                              : (box.maxWidth - 10) / 2,
                          child: tile(kind, s),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
                  child: Text(
                    '任务中仍可紧急停止。摇动任务支持改做计算题。所有任务在本机运行。',
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      height: 1.55,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: steps.isEmpty ? null : () => tryTasks(false),
                      icon: const Icon(Icons.volume_off_outlined, size: 19),
                      label: const Text('静音练习'),
                    ),
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.book,
                      builder: (c, _) => TextButton.icon(
                        onPressed: () => tryTasks(true),
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: 19,
                        ),
                        label: Text(widget.book.test > 0 ? '取消试响' : '15 秒试响'),
                      ),
                    ),
                  ),
                ],
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, steps),
                child: Text(steps.isEmpty ? '使用普通关闭' : '使用这组任务'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RuleEditor extends StatefulWidget {
  final int minutes, limit, duration, fade;
  const RuleEditor(
    this.minutes,
    this.limit,
    this.duration,
    this.fade, {
    super.key,
  });
  @override
  State<RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<RuleEditor> {
  late int minutes = widget.minutes,
      limit = widget.limit,
      duration = widget.duration,
      fade = widget.fade;
  Widget choices(
    String title,
    int current,
    List<int> values,
    String Function(int) name,
    ValueChanged<int> select,
  ) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: s.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 3,
              children: [
                for (final n in values)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(
                      name(n),
                      style: TextStyle(
                        color: n == current ? s.onPrimary : s.onSurface,
                      ),
                    ),
                    selected: n == current,
                    selectedColor: s.primary,
                    side: BorderSide.none,
                    backgroundColor: s.onSurface.withValues(alpha: .06),
                    onSelected: (_) => setState(() => select(n)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('响铃与贪睡')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(17, 6, 17, 22),
            children: [
              choices(
                '每次再睡多久',
                minutes,
                [0, 1, 3, 5, 10, 15],
                (n) => n == 0 ? '禁止贪睡' : '$n 分钟',
                (n) => minutes = n,
              ),
              if (minutes > 0)
                choices(
                  '本轮最多贪睡',
                  limit,
                  [1, 2, 3, 5, 10, -1],
                  (n) => n < 0 ? '不限次数' : '$n 次',
                  (n) => limit = n,
                ),
              choices(
                '单次最长响铃',
                duration,
                [1, 3, 5, 10, 15, 20, 30],
                (n) => '$n 分钟',
                (n) => duration = n,
              ),
              choices(
                '首次响铃方式',
                fade,
                [0, 1, 2],
                (i) => fades[i],
                (i) => fade = i,
              ),
              const Padding(
                padding: EdgeInsets.all(7),
                child: Text(
                  '贪睡后任务从头开始，铃声直接使用系统闹钟音量。到达最长时长会自动停铃。下一轮重复闹钟会重新计算贪睡次数。',
                  style: TextStyle(height: 1.6, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: FilledButton(
          onPressed: () =>
              Navigator.pop(context, (minutes, limit, duration, fade)),
          child: const Text('使用这些设置'),
        ),
      ),
    ),
  );
}
