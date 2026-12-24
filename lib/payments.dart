part of 'main.dart';

extension _Payments on _HomeState {
  Widget feeButton(RowData s) {
    final value = r.fees[s['id']] ?? 'unmarked';
    final (background, foreground) = fill(value);
    return Semantics(
      label: "${s['full_name']}, ${period(c.m)}, ${t.fees}, ${label(value)}",
      child: TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background,
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        icon: Icon(symbol(value), size: 18),
        label: Text(value == 'unmarked' ? t.fee : label(value)),
        onPressed: c.readOnly ? null : () => tapMark(s, 'fee'),
      ),
    );
  }
}
