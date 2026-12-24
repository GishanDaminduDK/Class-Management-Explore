import 'calendar.dart';

String safeText(String text) =>
    RegExp(
      r'^(?:[\t\r\n]|[\s\u0000-\u001f\u200b\ufeff]*[=+@\-\t\r\n＝＋－＠])',
    ).hasMatch(text)
    ? "'$text"
    : text;
String _field(String v) =>
    v.contains(RegExp('[,"\r\n]')) ? '"${v.replaceAll('"', '""')}"' : v;
String report(Register r, {bool phone = false}) {
  final out = StringBuffer('\ufeff');
  void write(List<String> row) => out.write('${row.map(_field).join(',')}\r\n');
  const fields = ['attendance', 'homework'];
  write([
    'class_id',
    'class_name',
    'month',
    'student_id',
    'student_name',
    if (phone) 'phone',
    'payment',
    for (final l in r.lessons)
      for (final f in fields) '${l['actual_date']}_$f',
  ]);
  final people = r.roster
    ..sort((a, b) {
      final cmp = a['full_name'].toString().compareTo(b['full_name']);
      return cmp == 0 ? a['id'].toString().compareTo(b['id']) : cmp;
    });
  for (final s in people) {
    write([
      safeText(r.group['id']),
      safeText(r.group['name']),
      r.m,
      safeText(s['id']),
      safeText(s['full_name']),
      if (phone) safeText(s['phone_text']),
      r.fees[s['id']] ?? 'unmarked',
      for (final l in r.lessons)
        for (final f in fields) r.value(s, l, f),
    ]);
  }
  return out.toString();
}
