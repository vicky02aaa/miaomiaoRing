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
  late final List<WakeTask> steps = widget.tasks.take(1).toList();
  Future<void> addTask(String kind) async {
    final selected = steps.firstOrNull;
    final level = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                wakeKinds[kind]!.$1,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              if (kind == 'random')
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('每次响铃随机抽取一款，使用下方选择的难度。'),
                ),
              for (int i = 0; i < 3; i++)
                ListTile(
                  leading: Icon(
                    selected?.kind == kind && selected?.level == i
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(levels[i]),
                  subtitle: kind == 'random'
                      ? null
                      : Text(WakeTask(kind, level: i).detail),
                  onTap: () => Navigator.pop(ctx, i),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (!mounted || level == null) return;
    setState(() {
      steps
        ..clear()
        ..add(WakeTask(kind, level: level));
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
      tip('15 秒后按当前设置试响，本次不提供贪睡');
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
                        : Icons.radio_button_off_rounded,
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
    final confirm = widget.sample(steps).hold;
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('唤醒任务'),
        actions: [
          if (steps.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => steps.clear()),
              child: Text(confirm > 0 ? '取消游戏' : '普通关闭'),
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
                                  ? (confirm > 0 ? '长按 $confirm 秒确认' : '普通关闭')
                                  : '${steps.first.name} · ${levels[steps.first.level]}',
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
                        confirm > 0
                            ? (steps.isEmpty
                                  ? '按住 $confirm 秒停铃，可再选一款小游戏。'
                                  : '先完成游戏，再长按 $confirm 秒确认清醒。')
                            : steps.isEmpty
                            ? '每个闹钟可选一款小游戏，也可以保留普通关闭。'
                            : '选择其他游戏会替换当前选择。完成一款即可停铃。',
                        style: TextStyle(
                          color: s.onSurfaceVariant,
                          height: 1.55,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 19, 0, 10),
                  child: Text(
                    '选择小游戏',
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
                          width: (box.maxWidth - 10) / 2,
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
                      onPressed: steps.isEmpty && confirm == 0
                          ? null
                          : () => tryTasks(false),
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
                child: Text(
                  steps.isEmpty
                      ? (confirm > 0 ? '使用长按确认' : '使用普通关闭')
                      : '使用这款游戏',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RuleEditor extends StatefulWidget {
  final int minutes, limit, duration, fade, ramp, hold;
  final bool shrink, game, globalFade;
  const RuleEditor(
    this.minutes,
    this.limit,
    this.duration,
    this.fade,
    this.ramp,
    this.hold,
    this.shrink,
    this.game,
    this.globalFade, {
    super.key,
  });
  @override
  State<RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<RuleEditor> {
  late int minutes = widget.minutes,
      limit = widget.limit,
      duration = widget.duration,
      fade = widget.fade,
      ramp = widget.ramp,
      hold = widget.hold;
  late bool shrink = widget.shrink;
  String get preview {
    final n = limit < 0 ? 5 : limit.clamp(1, 5);
    final values = [
      for (int i = 0; i < n; i++) (minutes - i).clamp(1, minutes),
    ];
    return '${values.join(" → ")} 分钟${limit > 5 || limit < 0 ? " …" : ""}';
  }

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
              if (minutes > 1 && limit != 1)
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 13),
                  child: SwitchListTile(
                    title: const Text('每次少睡 1 分钟'),
                    subtitle: Text(shrink ? preview : '第一次按设定时长，之后递减，最短 1 分钟'),
                    value: shrink,
                    onChanged: (v) => setState(() => shrink = v),
                  ),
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
                (i) => i == 2 ? "$ramp 秒渐强" : fades[i],
                (i) => fade = i,
              ),
              if (fade == 2 || fade == 0 && widget.globalFade)
                choices(
                  '渐强时长 · 从 12% 平滑升至当前音量',
                  ramp,
                  [10, 30, 60, 90],
                  (n) => '$n 秒',
                  (n) => ramp = n,
                ),
              choices(
                widget.game ? '游戏通关后长按确认' : '长按确认清醒',
                hold,
                [0, 2, 3, 5],
                (n) => n == 0 ? '关闭' : '$n 秒',
                (n) => hold = n,
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本次唤醒流程',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        fade == 2 || fade == 0 && widget.globalFade
                            ? '$ramp 秒渐强'
                            : '直接响铃',
                        if (widget.game) '完成游戏',
                        if (hold > 0) '长按 $hold 秒',
                        if (hold == 0 && !widget.game) '点击关闭',
                        '停铃',
                      ].join(' → '),
                    ),
                    if ((fade == 2 || fade == 0 && widget.globalFade) &&
                        ramp >= duration * 60)
                      const Text('渐强时长已达到响铃上限，建议延长响铃时间。'),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(7),
                child: Text(
                  '贪睡后任务从头开始，随机模式重新抽取，铃声直接使用系统闹钟音量。到达最长时长会自动停铃。下一轮重复闹钟会重新计算贪睡次数。',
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
          onPressed: () => Navigator.pop(context, (
            minutes,
            limit,
            duration,
            fade,
            ramp,
            hold,
            shrink,
          )),
          child: const Text('使用这些设置'),
        ),
      ),
    ),
  );
}
