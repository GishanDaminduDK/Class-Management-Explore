import 'dart:async';

import 'package:flutter/foundation.dart';

import 'data/calendar.dart';
import 'data/db.dart';

typedef ActionFn = Future<void> Function();

class Controller extends ChangeNotifier {
  Controller(this.db) : today = db.today, m = month(db.today);
  final Store db;
  String today, m, language = 'si', search = '', filter = 'all';
  String? cid, lid;
  int tab = 1, revision = 0;
  bool archived = false, past = false;
  Register? register;
  List<RowData> classes = [];
  Map<String, String> upcoming = {};
  Future<void> _queue = Future.value();
  ActionFn? undo;
  bool get readOnly => register?.group['archived_at'] != null;
  RowData? get selected => register?.selected(today, lid);
  void change(void Function() work) {
    work();
    notifyListeners();
  }

  void reset() {
    lid = null;
    search = '';
    filter = 'all';
    past = false;
    undo = null;
    revision++;
  }

  void setTab(int i) => change(() {
    tab = i;
    search = '';
    filter = 'all';
    past = false;
  });
  Future<void> open(String? id) => run(() async {
    final target = month(db.today);
    final next = id == null ? null : await db.load(id, target);
    cid = id;
    m = target;
    tab = 1;
    reset();
    register = next;
  }, loaded: id != null);
  Future<void> jump(String target) => run(() async {
    register = await db.load(cid!, target);
    m = target;
    reset();
  }, loaded: true);
  Future<void> refresh() => run(() async {});
  Future<void> run(
    ActionFn action, {
    ActionFn? inverse,
    bool edit = false,
    bool loaded = false,
  }) {
    final task = _queue.then((_) async {
      await action();
      if (edit) {
        revision++;
        undo = inverse;
      }
      today = db.today;
      language = await db.language;
      if (cid == null) {
        classes = await db.groups();
        upcoming = {for (final g in classes) g['id']: await db.upcoming(g)};
      } else if (!loaded) {
        register = await db.load(cid!, m);
      }
      notifyListeners();
    });
    _queue = task.catchError((Object _) {});
    return task;
  }

  Future<void> revert(int version) => run(() async {
    if (version != revision || undo == null) throw 'changed';
    await undo!();
  }, edit: true);
  Future<void> weekly(
    RowData l,
    List<RowData> students,
    String field,
    String? v, {
    bool bulk = false,
  }) {
    final id = cid!, lesson = l['id'] as String;
    final keys = students.map((s) => s['id'] as String).toList();
    String? before;
    return run(
      () async {
        if (!bulk) {
          final old = register!.value(students.single, l, field);
          before = old == 'unmarked' ? null : old;
        }
        await db.mark(id, lesson, keys, field, v, remaining: bulk);
      },
      edit: true,
      inverse: () => db.mark(id, lesson, keys, field, before),
    );
  }

  Future<void> fee(RowData s, String? v) {
    final id = cid!, target = m, sid = s['id'] as String;
    String? before;
    return run(
      () async {
        before = register!.fees[sid];
        await db.payment(id, sid, target, v);
      },
      edit: true,
      inverse: () => db.payment(id, sid, target, before),
    );
  }

  static const _choices = {
    'attendance': ('present', 'absent'),
    'homework': ('complete', 'incomplete'),
    'fee': ('paid', 'unpaid'),
  };

  /// Unmarked, then yes, then no, then unmarked again.
  /// The value is read inside the queue so quick repeated taps all count.
  Future<void> cycle(RowData s, String field, [RowData? l]) {
    final id = cid!, target = m, sid = s['id'] as String;
    final (yes, no) = _choices[field]!;
    String? before;
    Future<void> write(String? v) => field == 'fee'
        ? db.payment(id, sid, target, v)
        : db.mark(id, l!['id'], [sid], field, v);
    return run(
      () async {
        if (cid != id || m != target) throw 'changed';
        before = field == 'fee'
            ? register!.fees[sid]
            : register!.weekly[(sid, l!['id'])]?[field];
        await write(
          before == null
              ? yes
              : before == yes
              ? no
              : null,
        );
      },
      edit: true,
      inverse: () => write(before),
    );
  }

  /// Moves the joined date back so [students] can be marked from [from].
  Future<void> include(List<RowData> students, String from) {
    final id = cid!;
    Future<void> join(String Function(RowData) joined) =>
        db.transaction(() async {
          for (final s in students) {
            await db.student(
              id,
              s['full_name'],
              s['phone_text'],
              joined(s),
              id: s['id'],
              left: s['left_on'],
              allowDuplicate: true,
            );
          }
        });
    return run(
      () => join((_) => from),
      edit: true,
      inverse: () => join((s) => s['joined_on']),
    );
  }

  List<RowData> get visible {
    final r = register!;
    return (tab == 2 ? r.students : r.roster).where((s) {
      if (!matchesStudent(s, search)) return false;
      if (tab == 2) {
        return past ==
            (s['left_on'] != null && today.compareTo(s['left_on']) > 0);
      }
      if (tab == 1 &&
          (selected == null || !eligible(s, selected!['actual_date']))) {
        return false;
      }
      return switch (filter) {
        'unpaid' => r.fees[s['id']] == 'unpaid',
        'unmarked' => r.fees[s['id']] == null,
        'missing' => r.missing(s, today),
        _ => true,
      };
    }).toList();
  }
}
