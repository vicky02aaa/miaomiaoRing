import 'guide.dart';
import 'manage.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'editor.dart';
import 'backup.dart';
import 'history.dart';
import 'delivery.dart';
import 'about.dart';
import 'model.dart';
import 'sunrise.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final book = Book()..listen();
  runApp(Meow(book));
  book.run('state');
}

ThemeData palette(bool dark, [int garden = 0]) {
  final s =
      ColorScheme.fromSeed(
        seedColor: dayColors[garden],
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? nightColors[garden] : dayColors[garden],
        onPrimary: dark ? const Color(0xff211d29) : Colors.white,
        surface: dark ? const Color(0xff292832) : const Color(0xfffffefd),
        onSurface: dark ? const Color(0xfffff5ea) : const Color(0xff362c2c),
        onSurfaceVariant: dark
            ? const Color(0xffc8bfc6)
            : const Color(0xff796866),
      );
  final canvas = Color(
    (dark
        ? const [
            0xff191922,
            0xff102320,
            0xff1b1827,
            0xff251916,
            0xff181e28,
            0xff14131b,
          ]
        : const [
            0xfffaf6f0,
            0xfff0f8f5,
            0xfff7f4fc,
            0xfffff5ec,
            0xfff2f7fc,
            0xfff2eff7,
          ])[garden],
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: s,
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: s.surface,
      indicatorColor: s.primary.withValues(alpha: .13),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.onSurface,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: s.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: s.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: s.outlineVariant.withValues(alpha: .45),
      thickness: .8,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: canvas,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: s.primary,
      subtitleTextStyle: TextStyle(
        fontSize: 13,
        height: 1.5,
        color: s.onSurfaceVariant,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? s.primary
            : s.outlineVariant,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      side: BorderSide.none,
      selectedColor: s.primaryContainer,
    ),
    scaffoldBackgroundColor: canvas,
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: s.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 20,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class Meow extends StatelessWidget {
  final Book book;
  const Meow(this.book, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: book,
    builder: (c, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '喵喵铃',
      scaffoldMessengerKey: messenger,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: palette(false, book.garden),
      darkTheme: palette(true, book.garden),
      themeMode: ThemeMode.values[book.theme],
      home: Builder(
        builder: (context) => book.ready && !book.guided && !book.ringing
            ? SetupGuide(book)
            : TweenAnimationBuilder<double>(
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 540,
                ),
                tween: Tween(begin: 0, end: 1),
                curve: Curves.easeOutBack,
                builder: (_, v, child) => Transform.translate(
                  offset: Offset(0, 24 * (1 - v)),
                  child: Transform.scale(scale: .94 + .06 * v, child: child),
                ),
                child: Home(book),
              ),
      ),
    ),
  );
}

class Home extends StatefulWidget {
  final Book book;
  const Home(this.book, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Timer? timer;
  DateTime now = DateTime.now();
  Book get book => widget.book;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  void start() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final value = DateTime.now();
      if (book.test != 0 ||
          now.minute != value.minute ||
          book.ringing ||
          (book.next?.at ?? 1 << 60) <= value.millisecondsSinceEpoch) {
        setState(() => now = value);
        if (book.ringing ||
            (book.test > 0 && book.test <= value.millisecondsSinceEpoch) ||
            (book.next?.at ?? 1 << 60) <= value.millisecondsSinceEpoch)
          book.run('state');
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() => now = DateTime.now());
      start();
      book.run('state');
    } else {
      timer?.cancel();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void edit([Alarm? a]) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Editor(book, a)),
  );
  void settings() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Preferences(book)),
  );
  Future<void> test() async {
    if (book.test != 0) {
      await book.run('cancelTest');
      return;
    }
    if (!await book.allowed(context)) return;
    setState(() => now = DateTime.now());
    await book.run('test');
  }

  Widget banner() {
    final a = book.next;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xfffff1df) : const Color(0xff4a2d26);
    final date = a?.next ?? now;
    final trying = book.test > 0;
    final caption = trying
        ? '即将试响'
        : a == null
        ? '${date.month} 月 ${date.day} 日  ·  周${week[date.weekday - 1]}'
        : '${a.snoozing ? "贪睡" : "下个闹钟"}  ·  ${dayName(date, now)}';
    final big = trying
        ? '${((book.test - now.millisecondsSinceEpoch) / 1000).ceil().clamp(0, 15)} 秒'
        : hm(date.hour, date.minute);
    final small = trying
        ? '可锁屏验证提醒'
        : a == null
        ? '还没有开启的闹钟'
        : left(a.at, now);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CatScene(
        dark,
        book.cat,
        book.garden,
        book.motion,
        onPet: book.petSound ? () => book.run('pet', book.cat) : null,
        child: SizedBox(
          height: 175,
          child: Row(
            children: [
              Expanded(
                flex: 56,
                child: Padding(
                  padding: const EdgeInsets.only(left: 20, right: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final pair in [
                        (caption, 14.0, FontWeight.w600),
                        (big, 48.0, FontWeight.w800),
                        (small, 14.0, FontWeight.w500),
                        ('轻点 · 抚摸猫咪', 12.0, FontWeight.w500),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              pair.$1,
                              style: TextStyle(
                                color: ink,
                                fontSize: pair.$2,
                                fontWeight: pair.$3,
                                height: 1.17,
                                letterSpacing: pair.$2 > 20 ? -1.5 : 0,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Spacer(flex: 44),
            ],
          ),
        ),
      ),
    );
  }

  bool get soonest => book.soonest;
  Future<void> nap() async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('小睡一会儿', style: Theme.of(c).textTheme.titleLarge),
              const Text('点击即创建一次性闹钟，向上取整到分钟'),
              for (final n in [10, 15, 20, 30, 45, 60])
                ListTile(
                  leading: const SleepMark(),
                  title: Text('$n 分钟'),
                  trailing: Text(napAlarm(DateTime.now(), n).time),
                  onTap: () => Navigator.pop(c, n),
                ),
            ],
          ),
        ),
      ),
    );
    if (minutes == null || !mounted) return;
    if (!await book.allowed(context) || !mounted) return;
    final alarm = napAlarm(DateTime.now(), minutes);
    final ok = await book.run('save', alarm.encode());
    if (mounted) tip(ok ? '小睡闹钟已设为 ${alarm.time}' : '未能设置小睡，请检查闹钟权限');
  }

  void duplicate(Alarm a) {
    final raw = jsonDecode(a.encode())
      ..['id'] = 0
      ..['at'] = 0
      ..['skip'] = ''
      ..['label'] = '${a.label} · 副本';
    edit(Alarm.read(raw));
  }

  Future<bool> swipe(Alarm a) async {
    if (a.snoozing) {
      tip('正在贪睡，请在编辑页确认删除');
      return false;
    }
    if (await book.run('delete', a.id) && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('已删除 ${a.time} 闹钟'),
            action: SnackBarAction(
              label: '撤销',
              onPressed: () async {
                if (!await book.run('save', a.encode()))
                  tip('未能恢复，请检查预约时间和闹钟权限');
              },
            ),
          ),
        );
    }
    return false;
  }

  Widget tile(Alarm a) {
    final s = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('swipe-${a.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => swipe(a),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: s.errorContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Icon(Icons.delete_outline, color: s.error),
      ),
      child: alarmCard(a),
    );
  }

  Widget alarmCard(Alarm a) {
    final s = Theme.of(context).colorScheme;
    final ink = a.enabled ? s.onSurface : s.onSurfaceVariant;
    return Padding(
      key: ValueKey(a.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: a.enabled
            ? s.surface
            : Color.alphaBlend(s.onSurface.withValues(alpha: .05), s.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: a.enabled
                ? s.primary.withValues(alpha: .14)
                : Colors.transparent,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onLongPress: () => duplicate(a),
          onTap: () => edit(a),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            a.time,
                            style: TextStyle(
                              fontSize: 35,
                              fontWeight: FontWeight.w700,
                              color: ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              letterSpacing: -.8,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              a.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.snoozing
                            ? '贪睡至 ${hm(a.next.hour, a.next.minute)}'
                            : '${a.rule}  ·  ${a.phones ? "耳机 · " : ""}${book.soundName(a.tone)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: a.snoozing ? s.primary : s.onSurfaceVariant,
                        ),
                      ),
                      if (a.tasks.isNotEmpty || a.hold > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Row(
                            children: [
                              Icon(
                                a.tasks.isEmpty
                                    ? Icons.touch_app_outlined
                                    : a.tasks.first.icon,
                                size: 16,
                                color: ink,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  [
                                    if (a.tasks.isNotEmpty)
                                      taskSummary(a.tasks),
                                    if (a.hold > 0) '长按 ${a.hold} 秒',
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: a.enabled
                                        ? s.primary
                                        : s.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (a.enabled && a.repeats && !a.snoozing)
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () async {
                            final today = DateTime.now();
                            final pending = a.skipPending(today);
                            if (await book.run(
                              pending ? 'undoSkip' : 'skip',
                              a.id,
                            ))
                              tip(pending ? '已恢复下一次闹钟' : '已跳过一次，之后仍会响铃');
                          },
                          child: Text(
                            a.skipPending(now) ? '已跳过 ${a.skip} · 撤销' : '跳过下一次',
                          ),
                        ),
                      if (a.snoozing && a.limit >= 0)
                        Text(
                          "已贪睡 ${a.used} / ${a.limit} 次",
                          style: TextStyle(
                            fontSize: 12,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Semantics(
                  label: '${a.time} 闹钟开关',
                  child: Switch(
                    value: a.enabled,
                    onChanged: (on) async {
                      if (on && !await book.allowed(context)) return;
                      if (await book.run('save', a.encode(on)) && on) {
                        tip(
                          left(
                            book.alarms.firstWhere((v) => v.id == a.id).at,
                            DateTime.now(),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final issues = book.issues;
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        height: 64,
        selectedIndex: 0,
        onDestinationSelected: (i) {
          if (i == 1)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => HistoryPage(book)),
            );
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.alarm_rounded), label: '闹钟'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: '历史记录',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(21, 10, 14, 12),
                  child: Row(
                    children: [
                      Icon(Icons.pets_rounded, size: 27, color: s.primary),
                      const SizedBox(width: 9),
                      const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '喵喵铃',
                            style: TextStyle(
                              fontSize: 24,
                              letterSpacing: .4,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: '使用教学',
                        icon: const Icon(Icons.menu_book_rounded),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => Tutorial(book)),
                        ),
                      ),
                      IconButton(
                        tooltip: '猫咪与主题',
                        icon: const Icon(Icons.palette_outlined),
                        onPressed: () => openStyle(context, book),
                      ),
                      IconButton(
                        tooltip: '设置',
                        onPressed: settings,
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    children: [
                      banner(),
                      if (book.ringing)
                        FilledButton(
                          onPressed: () => book.run('ring'),
                          child: const Text('正在响铃，点按打开'),
                        ),
                      if (book.invalidAlarms > 0)
                        ListTile(
                          leading: const Icon(Icons.warning_amber),
                          title: Text('有 ${book.invalidAlarms} 条闹钟数据异常，暂时无法显示'),
                          subtitle: const Text('原数据仍保留，请核对重要闹钟并另设提醒。'),
                        ),
                      if (book.ready && book.warnPower && issues.isEmpty)
                        Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(top: 10),
                          child: ListTile(
                            leading: Icon(
                              Icons.battery_saver_outlined,
                              color: s.primary,
                            ),
                            title: Text(
                              book.restricted ? '后台运行受限' : '建议加入省电白名单',
                            ),
                            subtitle: const Text('点按检查后台与响铃设置'),
                            onTap: () => delivery(context, book),
                            trailing: IconButton(
                              tooltip: '不再提醒',
                              icon: const Icon(Icons.close),
                              onPressed: () => book.run('hidePower', true),
                            ),
                          ),
                        ),
                      if (issues.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Material(
                            color: s.primary.withValues(alpha: .08),
                            borderRadius: BorderRadius.circular(16),
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.notifications_active_outlined,
                                color: s.primary,
                              ),
                              title: Text(
                                issues.values.first,
                                style: TextStyle(
                                  color: s.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => book.run(issues.keys.first),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(3, 15, 0, 7),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            const Text(
                              '我的闹钟',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (book.alarms.length > 1)
                              IconButton(
                                tooltip: soonest ? '按时刻排序' : '按下次响铃排序',
                                icon: Icon(
                                  soonest ? Icons.schedule : Icons.sort_rounded,
                                  size: 20,
                                ),
                                onPressed: () => book.run('sort', !soonest),
                              ),
                            if (book.alarms.isNotEmpty)
                              IconButton(
                                tooltip: '批量管理',
                                icon: const Icon(Icons.checklist_rounded),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => Manage(book),
                                  ),
                                ),
                              ),
                            TextButton.icon(
                              onPressed: test,
                              icon: Icon(
                                book.test == 0
                                    ? Icons.play_circle_outline_rounded
                                    : Icons.cancel_outlined,
                                size: 19,
                              ),
                              label: Text(book.test == 0 ? '15 秒试响' : '取消试响'),
                            ),
                          ],
                        ),
                      ),
                      if (!book.ready)
                        const Center(child: CircularProgressIndicator())
                      else if (book.alarms.isEmpty)
                        Material(
                          color: s.surface,
                          borderRadius: BorderRadius.circular(24),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.alarm_add_rounded,
                                  size: 36,
                                  color: s.primary,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  '几点叫醒你？',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '添加第一个闹钟，或先试试铃声',
                                  style: TextStyle(color: s.onSurfaceVariant),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    for (final time in [7, 8, 9])
                                      ActionChip(
                                        label: Text(
                                          hm(time, 0),
                                          style: TextStyle(
                                            color: s.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        side: BorderSide.none,
                                        backgroundColor: s.primary.withValues(
                                          alpha: .08,
                                        ),
                                        onPressed: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => Editor(
                                              book,
                                              null,
                                              initialHour: time,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...(soonest ? book.ordered : book.alarms).map(tile),
                      if (book.alarms.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3, bottom: 12),
                          child: Text(
                            '长按复制闹钟  ·  左滑删除',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: s.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: '快捷小睡',
                        onPressed: nap,
                        icon: const SleepMark(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => edit(),
                          icon: const Icon(Icons.add_rounded, size: 24),
                          label: const Text('添加闹钟'),
                        ),
                      ),
                    ],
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

class Preferences extends StatelessWidget {
  final Book book;
  const Preferences(this.book, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    Widget title(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
      child: Text(
        text,
        style: TextStyle(color: s.primary, fontWeight: FontWeight.w700),
      ),
    );
    Widget block(List<Widget> children) => Material(
      color: s.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: book,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            children: [
              title('猫咪与外观'),
              block([
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('猫咪与主题'),
                  subtitle: Text('${cats[book.cat]} · ${gardens[book.garden]}'),
                  onTap: () => openStyle(context, book),
                ),
                ListTile(
                  leading: const Icon(Icons.tonality_rounded),
                  title: const Text('主题'),
                  trailing: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: book.theme,
                      items: [
                        for (int i = 0; i < 3; i++)
                          DropdownMenuItem(value: i, child: Text(themes[i])),
                      ],
                      onChanged: (v) => book.run('theme', v),
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.pets_rounded),
                  value: book.petSound,
                  onChanged: (v) => book.run('petSound', v),
                  title: const Text('猫咪互动声音'),
                  subtitle: const Text('轻点、抚摸、长按猫咪时播放专属喵声，使用媒体音量'),
                ),
              ]),
              title('响铃与唤醒'),
              block([
                ListTile(
                  title: const Text('应用响铃音量'),
                  subtitle: const Text('按系统通道音量的比例播放，试听同步生效'),
                  trailing: DropdownButton<int>(
                    value: book.gain,
                    items: [
                      for (final n in [25, 50, 75, 100])
                        DropdownMenuItem(value: n, child: Text('$n%')),
                    ],
                    onChanged: (v) => book.run('gain', v),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.graphic_eq_rounded),
                  value: book.fade,
                  onChanged: (v) => book.run('fade', v),
                  title: const Text('智能唤醒'),
                  subtitle: const Text('默认 30 秒渐强，可在每个闹钟中调整，贪睡后直接响铃'),
                ),
                ListTile(
                  leading: const Icon(Icons.volume_up_outlined),
                  title: const Text('系统闹钟音量'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => book.run('volume'),
                ),
              ]),
              title('权限与后台 · 响铃检查'),
              block([
                ListTile(
                  leading: const Icon(Icons.checklist_rounded),
                  title: const Text('响铃设置向导'),
                  subtitle: Text(
                    book.startup == 'yes'
                        ? '重新查看全部步骤 · 已记住自启动选择'
                        : book.startup == 'na'
                        ? '此设备无独立自启动开关'
                        : '检查自启动、通知和省电策略',
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SetupGuide(book, review: true),
                    ),
                  ),
                ),
                SwitchListTile(
                  title: const Text('隐藏最近任务卡片'),
                  subtitle: const Text('建议开启，防止误划。仍可从桌面打开，无法阻止系统清理。'),
                  value: book.hideCard,
                  onChanged: (v) => book.run('hideCard', v),
                ),
                ListTile(
                  leading: const Icon(Icons.alarm_on_rounded),
                  title: const Text('后台与响铃'),
                  subtitle: const Text('系统级闹钟、省电白名单、自动弹出'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => delivery(context, book),
                ),
                for (final e in {
                  'exact': '闹钟和提醒',
                  'notifications': '高优先级通知',
                  'full': '锁屏全屏提醒',
                  'volume': '闹钟音量',
                }.entries)
                  ListTile(
                    title: Text(e.value),
                    trailing: book.issues.containsKey(e.key)
                        ? Text(
                            '去设置 ›',
                            style: TextStyle(
                              color: s.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xff47917c),
                          ),
                    onTap: book.issues.containsKey(e.key)
                        ? () => book.run(e.key)
                        : null,
                  ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
                child: Text(
                  '首次使用请锁屏试响。若系统限制后台运行，请允许自启动，并检查省电和勿扰模式。强行停止应用后，请重新打开并确认闹钟。\n\n每个闹钟都可自定响铃时间，试响最多 1 分钟。任务页面和通知栏均可紧急停止。猫爪校准中金色得 2 分，绿色得 1 分，失败保留积分。',
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    height: 1.65,
                    fontSize: 13,
                  ),
                ),
              ),
              title('数据与隐私'),
              block([
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('隐私与数据管理'),
                  subtitle: const Text('权限用途、开源许可与清除数据'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => Privacy(book)),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_copy_outlined),
                  title: const Text('备份与恢复'),
                  subtitle: const Text('本地文件、密码保护、恢复预览'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BackupPage(book)),
                  ),
                ),
              ]),
              title('关于'),
              block([
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('关于喵喵铃'),
                  subtitle: const Text('软件介绍、使用条款与作者信息'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AboutPage(version: book.versionName),
                    ),
                  ),
                ),
              ]),
              Center(
                child: Text(
                  appVersionLabel(book.versionName),
                  style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 先在独立的主题中试搭，点击应用后一次写入。
Future<void> openStyle(BuildContext context, Book book) async {
  int cat = book.cat, garden = book.garden, mode = book.theme;
  bool motion = book.motion;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final dark = mode == 0
              ? MediaQuery.platformBrightnessOf(ctx) == Brightness.dark
              : mode == 2;
          final theme = palette(dark, garden);
          Widget heading(String label) => Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 8),
            child: Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          );
          Widget choices(
            List<String> labels,
            int current,
            ValueChanged<int> change,
          ) => Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < labels.length; i++)
                ChoiceChip(
                  showCheckmark: labels != gardens,
                  avatar: labels == gardens
                      ? CircleAvatar(
                          backgroundColor: (dark ? nightColors : dayColors)[i],
                          child: current == i
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: theme.colorScheme.onPrimary,
                                )
                              : null,
                        )
                      : null,
                  label: Text(labels[i]),
                  selected: current == i,
                  onSelected: (_) => set(() => change(i)),
                ),
            ],
          );
          return Theme(
            data: theme,
            child: Scaffold(
              appBar: AppBar(title: const Text('猫咪与主题')),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: CatScene(
                                  dark,
                                  cat,
                                  garden,
                                  motion,
                                  onPet: book.petSound
                                      ? () => book.run('pet', cat)
                                      : null,
                                  child: SizedBox(
                                    height: 160,
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: .51,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            left: 16,
                                          ),
                                          child: DefaultTextStyle(
                                            style: TextStyle(
                                              color: dark
                                                  ? Colors.white
                                                  : const Color(0xff392d36),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  cats[cat],
                                                  style: const TextStyle(
                                                    fontSize: 26,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(coats[cat]),
                                                if (book.petSound || motion)
                                                  const Padding(
                                                    padding: EdgeInsets.only(
                                                      top: 10,
                                                    ),
                                                    child: Text(
                                                      '轻点 · 左右抚摸 · 长按抱抱',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              heading('唤醒伙伴'),
                              for (
                                int start = 0;
                                start < cats.length;
                                start += 3
                              )
                                Row(
                                  children: [
                                    for (
                                      int i = start;
                                      i < start + 3 && i < cats.length;
                                      i++
                                    )
                                      Expanded(
                                        child: Semantics(
                                          selected: cat == i,
                                          button: true,
                                          child: Card(
                                            elevation: 0,
                                            clipBehavior: Clip.antiAlias,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              side: BorderSide(
                                                color: cat == i
                                                    ? theme.colorScheme.primary
                                                    : Colors.transparent,
                                                width: 2,
                                              ),
                                            ),
                                            child: InkWell(
                                              onTap: () => set(() => cat = i),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 9,
                                                    ),
                                                child: Column(
                                                  children: [
                                                    CustomPaint(
                                                      painter: Sunrise(
                                                        dark,
                                                        cat: i,
                                                        portrait: true,
                                                      ),
                                                      size: const Size(70, 42),
                                                    ),
                                                    Text(cats[i]),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              heading('场景配色'),
                              choices(gardens, garden, (i) => garden = i),
                              heading('显示模式'),
                              choices(themes, mode, (i) => mode = i),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('猫咪动画'),
                                subtitle: Text(
                                  MediaQuery.disableAnimationsOf(ctx)
                                      ? '系统已启用减少动画'
                                      : '首页互动和响铃时的动作',
                                ),
                                value: motion,
                                onChanged: (v) => set(() => motion = v),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () async {
                                if (await book.run('style', {
                                      'cat': cat,
                                      'garden': garden,
                                      'theme': mode,
                                      'motion': motion,
                                    }) &&
                                    ctx.mounted)
                                  Navigator.pop(ctx);
                              },
                              child: const Text('应用外观'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

// 独立于主题切换的小睡图标。
class SleepMark extends StatelessWidget {
  const SleepMark({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 28,
    height: 26,
    child: ExcludeSemantics(
      child: Stack(
        children: [
          for (final (i, x, y) in [
            (0, 0.0, 12.0),
            (1, 7.0, 6.0),
            (2, 15.0, 0.0),
          ])
            Positioned(
              left: x,
              top: y,
              child: Text(
                'Z',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 10.0 + i * 3,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: IconTheme.of(context).color,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class Tutorial extends StatefulWidget {
  final Book book;
  const Tutorial(this.book, {super.key});
  @override
  State<Tutorial> createState() => _TutorialState();
}

class _TutorialState extends State<Tutorial> {
  int index = 0;
  static const pages = [
    (
      Icons.add_alarm_rounded,
      '创建第一个闹钟',
      '点首页「添加闹钟」，滚动选择时分。按星期可选多个重复日，不选就是一次。也可以在日期规则中指定某一天。点「保存并开启」。',
    ),
    (
      Icons.touch_app_rounded,
      '管理闹钟',
      '轻点卡片编辑，长按复制，左滑删除后可及时撤销。重复闹钟支持跳过下一次。列表上方可切换排序。',
    ),
    (
      Icons.snooze_rounded,
      '小睡与贪睡',
      '首页 Zzz 直接添加一次小睡。贪睡用于响铃之后，新闹钟默认 2 次，可关闭。在「响铃与贪睡」中最多选 5 次，每次固定 5 分钟。',
    ),
    (
      Icons.extension_rounded,
      '唤醒挑战',
      '在闹钟里打开「唤醒任务」，选择游戏和难度。可先静音练习，再试响。遇到异常可使用紧急停止。',
    ),
    (
      Icons.music_note_rounded,
      '选择声音',
      '在铃声列表中搜索、试听或长按收藏，也可导入本地音频和视频音轨。保存前确认耳机模式和系统闹钟音量。',
    ),
    (
      Icons.pets_rounded,
      '和猫咪打招呼',
      '点首页调色盘更换猫咪、场景和深浅色。轻点或来回抚摸猫咪会有不同回应。静音或勿扰时不会叫。',
    ),
    (
      Icons.calendar_month_rounded,
      '查看起床记录',
      '进入「历史记录」，点月份切换日期。在本月统计里查看完成率、贪睡次数和星期分布，试响不计入统计。',
    ),
    (
      Icons.folder_outlined,
      '备份与恢复',
      '在设置的「数据与隐私」中打开「备份与恢复」。每个位置只保留最近一份。卸载前可授权公共目录并手动导出，重装后重新授权再导入，恢复前核对预览。',
    ),
    (
      Icons.checklist_rounded,
      '重新检查响铃设置',
      '从「设置 → 权限与后台 · 响铃检查 → 响铃设置向导」重新查看各项设置。检查自启动、通知和电池策略后，可以锁屏试响。',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final p = pages[index];
    return Scaffold(
      appBar: AppBar(title: const Text('使用教学')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              '第 ${index + 1} / ${pages.length} 课',
              style: TextStyle(color: s.primary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: (index + 1) / pages.length),
            const SizedBox(height: 24),
            Icon(p.$1, size: 54, color: s.primary),
            const SizedBox(height: 15),
            Text(
              p.$2,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Text(
                p.$3,
                style: const TextStyle(fontSize: 16, height: 1.65),
              ),
            ),
            if (index == pages.length - 1)
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SetupGuide(widget.book, review: true),
                  ),
                ),
                child: const Text('打开响铃设置向导'),
              ),
            Row(
              children: [
                TextButton(
                  onPressed: index == 0 ? null : () => setState(() => index--),
                  child: const Text('上一课'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    if (index == pages.length - 1) {
                      Navigator.pop(context);
                    } else {
                      setState(() => index++);
                    }
                  },
                  child: Text(index == pages.length - 1 ? '完成' : '下一课'),
                ),
              ],
            ),
            const Divider(height: 40),
            const Text('直接跳到'),
            Wrap(
              spacing: 6,
              children: [
                for (int i = 0; i < pages.length; i++)
                  ChoiceChip(
                    label: Text(pages[i].$2),
                    selected: index == i,
                    onSelected: (_) => setState(() => index = i),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
