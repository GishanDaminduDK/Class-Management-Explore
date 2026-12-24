import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'controller.dart';
import 'data/calendar.dart';
import 'data/db.dart';
import 'data/report.dart';
import 'files.dart';
import 'l10n/strings.dart';
part 'classes.dart';
part 'register.dart';
part 'payments.dart';
part 'exports.dart';

const appName = 'Class Register';
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Noto Sans Sinhala',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key, this.store});
  final Store? store;
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  Controller? c;
  Object? error;
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    try {
      final control = Controller(widget.store ?? Store(await Files.database()));
      await control.refresh();
      if (mounted) setState(() => c = control);
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  void dispose() {
    if (widget.store == null) c?.db.close();
    super.dispose();
  }

  ThemeData theme(Brightness brightness) {
    final light = brightness == Brightness.light;
    Color tone(int day, int night) => Color(light ? day : night);
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff0e7a5f),
          brightness: brightness,
        ).copyWith(
          primary: tone(0xff0e7a5f, 0xff6fd9b5),
          onPrimary: tone(0xffffffff, 0xff00382a),
          primaryContainer: tone(0xffd9f1e6, 0xff12493a),
          onPrimaryContainer: tone(0xff07503d, 0xffb5f2dc),
          secondaryContainer: tone(0xffd9f1e6, 0xff12493a),
          onSecondaryContainer: tone(0xff07503d, 0xffb5f2dc),
          error: tone(0xffb93a26, 0xffffb4a5),
          errorContainer: tone(0xfffbe5df, 0xff5c2018),
          onErrorContainer: tone(0xff8a2615, 0xffffdad2),
          surface: tone(0xffffffff, 0xff171c1a),
          surfaceContainerLow: tone(0xfff5f6f4, 0xff0f1312),
          surfaceContainerHighest: tone(0xffeef0ed, 0xff28302c),
          onSurface: tone(0xff17201c, 0xffe7ece9),
          onSurfaceVariant: tone(0xff56615b, 0xffa9b5af),
          outlineVariant: tone(0xffe1e5e1, 0xff2e3733),
          surfaceTint: Colors.transparent,
        );
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamilyFallback: const ['NotoSansSinhala'],
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surfaceContainerLow,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surfaceContainerLow,
        foregroundColor: colors.onSurface,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.surface),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: border(colors.outlineVariant),
        enabledBorder: border(colors.outlineVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c ?? const AlwaysStoppedAnimation(0),
    builder: (context, _) => MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      locale: Locale(c?.language ?? 'si'),
      supportedLocales: Strings.supportedLocales,
      localizationsDelegates: Strings.localizationsDelegates,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: c == null
          ? Builder(
              builder: (context) {
                final t = Strings.of(context);
                return Scaffold(
                  body: Center(
                    child: error == null
                        ? const CircularProgressIndicator()
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                error == 'version' ? t.versionError : t.error,
                              ),
                              FilledButton(
                                onPressed: () {
                                  setState(() => error = null);
                                  start();
                                },
                                child: Text(t.retry),
                              ),
                            ],
                          ),
                  ),
                );
              },
            )
          : Home(c!),
    ),
  );
}

class Home extends StatefulWidget {
  const Home(this.c, {super.key});
  final Controller c;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Controller get c => widget.c;
  Store get db => c.db;
  Register get r => c.register!;
  Strings get t => Strings.of(context);
  ColorScheme get colors => Theme.of(context).colorScheme;
  MaterialLocalizations get dates => MaterialLocalizations.of(context);
  String period(String m) => dates.formatMonthYear(date('$m-01'));
  String pretty(String d) => dates.formatMediumDate(date(d));
  String weekday(String d) => [
    t.monday,
    t.tuesday,
    t.wednesday,
    t.thursday,
    t.friday,
    t.saturday,
    t.sunday,
  ][date(d).weekday - 1];
  String label(String v) => switch (v) {
    'attendance' => t.attendance,
    'homework' => t.homework,
    'complete' => t.complete,
    'incomplete' => t.incomplete,
    'present' => t.present,
    'absent' => t.absent,
    'paid' => t.paid,
    'unpaid' => t.unpaid,
    'skipped' => t.skipped,
    'not_enrolled' => t.outside,
    _ => t.unmarked,
  };
  String message(Object e) => switch (e) {
    'date' => t.dateError,
    'name' => t.name,
    'phone' => t.phone,
    'duplicate' => t.duplicate,
    'locked' => t.locked,
    'orphan' => t.orphan,
    'occupied' => t.occupied,
    'clearFirst' => t.clearFirst,
    'future' => t.future,
    'changed' => t.changed,
    'invalid' => t.invalid,
    'format' => t.formatError,
    'version' => t.versionError,
    _ => t.error,
  };
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => tick());
  }

  void tick() {
    if (db.today != c.today) attempt(c.refresh);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) tick();
  }

  @override
  void dispose() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void toast(String text, {VoidCallback? retry, bool undo = false}) {
    if (!mounted) return;
    final version = c.revision;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 3),
          // Flutter keeps a snack bar with an action open unless told not to.
          persist: false,
          showCloseIcon: true,
          action: undo
              ? SnackBarAction(
                  label: t.undo,
                  onPressed: () =>
                      attempt(() => c.revert(version), feedback: true),
                )
              : retry == null
              ? null
              : SnackBarAction(label: t.retry, onPressed: retry),
        ),
      );
  }

  Future<void> attempt(ActionFn action, {bool feedback = false}) async {
    try {
      await action();
      if (mounted && feedback) toast(t.saved, undo: c.undo != null);
    } catch (e) {
      if (mounted) {
        toast(
          message(e),
          retry: e is String ? null : () => attempt(action, feedback: feedback),
        );
      }
    }
  }

  Future<bool> confirm(String title, String text) => showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(t.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(t.confirm),
        ),
      ],
    ),
  ).then((v) => v == true);
  Future<T?> sheet<T>(
    String title,
    List<Widget> Function(BuildContext, StateSetter) children,
  ) => showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      // Marks changed inside a sheet show there straight away.
      builder: (ctx, update) => ListenableBuilder(
        listenable: c,
        builder: (ctx, _) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              20 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                Text(title, style: Theme.of(ctx).textTheme.titleLarge),
                ...children(ctx, update),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Future<String?> pick(String d) async {
    final value = await showDatePicker(
      context: context,
      initialDate: date(d),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      currentDate: date(c.today),
    );
    return value == null ? null : day(value);
  }

  Widget action(IconData icon, String text, VoidCallback? tap) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(text),
    onTap: tap,
    enabled: tap != null,
  );
  Widget search({bool home = false}) => TextFormField(
    key: ValueKey((c.cid, c.m, c.tab, c.archived)),
    initialValue: c.search,
    onChanged: (v) => c.change(() => c.search = v),
    decoration: InputDecoration(
      hintText: home ? t.searchClasses : t.search,
      prefixIcon: const Icon(Icons.search),
    ),
  );
  Widget panel(List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  TextStyle? get muted => Theme.of(
    context,
  ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
  Widget heading(String text) => Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
  );
  void back() {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    if (c.cid != null) {
      attempt(() => c.open(null));
    } else {
      c.change(() {
        c.archived = false;
        c.reset();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = c.cid == null;
    final root = home && !c.archived;
    return PopScope(
      canPop: root,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: root ? null : BackButton(onPressed: back),
          title: Text(
            home ? (c.archived ? t.archived : t.classes) : r.group['name'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: home
              ? [
                  IconButton(
                    tooltip: t.settingsLabel,
                    onPressed: settings,
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ]
              : [
                  if (c.undo != null)
                    IconButton(
                      tooltip: t.undo,
                      onPressed: () => attempt(() => c.revert(c.revision)),
                      icon: const Icon(Icons.undo),
                    ),
                  IconButton(
                    tooltip: t.export,
                    onPressed: exportMenu,
                    icon: const Icon(Icons.ios_share),
                  ),
                  IconButton(
                    tooltip: t.settingsLabel,
                    onPressed: classMenu,
                    icon: const Icon(Icons.more_horiz),
                  ),
                ],
        ),
        floatingActionButton: root && c.classes.isNotEmpty
            ? FloatingActionButton.extended(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                elevation: 2,
                onPressed: () => classForm(),
                icon: const Icon(Icons.add),
                label: Text(t.newClass),
              )
            : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: home ? classesView() : registerView(),
            ),
          ),
        ),
        bottomNavigationBar: home
            ? null
            : SafeArea(
                top: false,
                child: Material(
                  color: colors.surface,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, icon, text) in [
                        (1, Icons.fact_check_outlined, t.mark),
                        (0, Icons.calendar_view_month, t.monthView),
                        (2, Icons.people_outline, t.students),
                      ])
                        Expanded(
                          child: Semantics(
                            selected: c.tab == i,
                            child: InkWell(
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                c.setTab(i);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.tab == i
                                            ? colors.primaryContainer
                                            : null,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        icon,
                                        color: c.tab == i
                                            ? colors.onPrimaryContainer
                                            : colors.outline,
                                      ),
                                    ),
                                    Text(
                                      text,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                              ),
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
