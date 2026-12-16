import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'editor.dart';
import 'model.dart';
import 'sunrise.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final book = Book()..listen();
  runApp(Meow(book));
  book.run('state');
}

ThemeData palette(bool dark) {
  final s =
      ColorScheme.fromSeed(
        seedColor: const Color(0xffd45e3d),
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? const Color(0xffffaa87) : const Color(0xffbc4528),
        onPrimary: dark ? const Color(0xff4a2016) : Colors.white,
        surface: dark ? const Color(0xff292832) : const Color(0xfffffefd),
        onSurface: dark ? const Color(0xfffff5ea) : const Color(0xff362c2c),
        onSurfaceVariant: dark
            ? const Color(0xffc8bfc6)
            : const Color(0xff796866),
      );
  final canvas = dark ? const Color(0xff191922) : const Color(0xfffaf6f0);
  return ThemeData(
    useMaterial3: true,
    colorScheme: s,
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
      theme: palette(false),
      darkTheme: palette(true),
      themeMode: ThemeMode.values[book.theme],
      home: Home(book),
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
      child: CustomPaint(
        painter: Sunrise(dark),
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

  Widget tile(Alarm a) {
    final s = Theme.of(context).colorScheme;
    final ink = a.enabled ? s.onSurface : s.onSurfaceVariant;
    return Padding(
      key: ValueKey(a.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: s.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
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
                              fontSize: 33,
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
                            : '${cycle(a.days)}  ·  ${a.phones ? "耳机 · " : ""}${book.soundName(a.tone)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: a.snoozing ? s.primary : s.onSurfaceVariant,
                        ),
                      ),
                      if (a.tasks.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Row(
                            children: [
                              Icon(a.tasks.first.icon, size: 16, color: ink),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  taskSummary(a.tasks),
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
                      const Text(
                        '喵喵铃',
                        style: TextStyle(
                          fontSize: 24,
                          letterSpacing: .4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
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
                        child: Row(
                          children: [
                            const Text(
                              '我的闹钟',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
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
                        ...book.alarms.map(tile),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                  child: FilledButton.icon(
                    onPressed: () => edit(),
                    icon: const Icon(Icons.add_rounded, size: 24),
                    label: const Text('添加闹钟'),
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
              title('外观与响铃'),
              block([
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
                  secondary: const Icon(Icons.graphic_eq_rounded),
                  value: book.fade,
                  onChanged: (v) => book.run('fade', v),
                  title: const Text('智能唤醒'),
                  subtitle: const Text('首次响铃在 30 秒内渐强，贪睡后直接使用系统闹钟音量'),
                ),
                ListTile(
                  leading: const Icon(Icons.volume_up_outlined),
                  title: const Text('系统闹钟音量'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => book.run('volume'),
                ),
              ]),
              title('响铃检查'),
              block([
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
              Center(
                child: Text(
                  '喵喵铃  0.2.0',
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
