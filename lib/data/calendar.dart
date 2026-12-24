typedef RowData = Map<String, dynamic>;
String day(DateTime d) =>
    '${d.year.toString().padLeft(4, "0")}-${two(d.month)}-${two(d.day)}';
String two(int i) => i.toString().padLeft(2, '0');
String month(String d) => d.substring(0, 7);
DateTime date(String s) {
  final d = DateTime.tryParse(s);
  if (d == null || day(d) != s || d.year < 1) throw 'date';
  return d;
}

String shift(String m, int offset) {
  final d = date('$m-01');
  return month(day(DateTime(d.year, d.month + offset)));
}

String next(String start, int weekday) {
  final d = date(start);
  return day(DateTime(d.year, d.month, d.day + (weekday - d.weekday + 7) % 7));
}

/// The latest [weekday] on or before [today].
String latest(String today, int weekday) {
  final d = date(today);
  return next(day(DateTime(d.year, d.month, d.day - 6)), weekday);
}

Iterable<String> schedule(String m, int weekday, String first) sync* {
  var d = date(next('$m-01', weekday));
  while (month(day(d)) == m) {
    if (day(d).compareTo(first) >= 0) yield day(d);
    d = DateTime(d.year, d.month, d.day + 7);
  }
}

bool eligible(RowData s, String d) =>
    d.compareTo(s['joined_on']) >= 0 &&
    (s['left_on'] == null || d.compareTo(s['left_on']) <= 0);
bool enrolled(RowData s, String m) =>
    month(s['joined_on']).compareTo(m) <= 0 &&
    (s['left_on'] == null || month(s['left_on']).compareTo(m) >= 0);
String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
bool validPhone(String s) =>
    RegExp(r'^\+?[0-9 ()-]+$').hasMatch(s) &&
    digits(s).length >= 7 &&
    digits(s).length <= 15;
bool matchesStudent(RowData s, String q) =>
    s['full_name'].toString().toLowerCase().contains(q.trim().toLowerCase()) ||
    (digits(q).isNotEmpty && s['phone_digits'].toString().contains(digits(q)));

class Register {
  Register(
    this.group,
    this.m,
    this.students,
    this.lessons,
    List<RowData> marks,
    List<RowData> payments,
  ) {
    for (final v in marks) {
      weekly[(v['student_id'], v['session_id'])] = v;
    }
    for (final v in payments) {
      fees[v['student_id']] = v['status'];
    }
  }
  final RowData group;
  final String m;
  final List<RowData> students, lessons;
  final weekly = <(String, String), RowData>{};
  final fees = <String, String>{};
  List<RowData> get roster => students.where((s) => enrolled(s, m)).toList();
  List<RowData> get active =>
      lessons.where((l) => l['state'] == 'scheduled').toList();
  RowData? selected(String today, String? id) {
    final list = active;
    return list.where((l) => l['id'] == id).firstOrNull ??
        list.where((l) => today.compareTo(l['actual_date']) >= 0).lastOrNull ??
        list.firstOrNull;
  }

  String value(RowData s, RowData l, String field) {
    if (l['state'] == 'skipped') return 'skipped';
    if (!eligible(s, l['actual_date'])) return 'not_enrolled';
    return weekly[(s['id'], l['id'])]?[field] ?? 'unmarked';
  }

  /// Current students who joined after [l], so cannot be marked for it yet.
  List<RowData> late(RowData l) => students
      .where(
        (s) =>
            s['left_on'] == null &&
            l['actual_date'].toString().compareTo(s['joined_on']) < 0,
      )
      .toList();

  bool missing(RowData s, String today) => active.any(
    (l) =>
        today.compareTo(l['actual_date']) >= 0 &&
        ['attendance', 'homework'].any((f) => value(s, l, f) == 'unmarked'),
  );
}
