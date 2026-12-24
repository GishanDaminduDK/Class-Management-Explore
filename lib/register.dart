part of 'main.dart';

extension _RegisterView on _HomeState {
  Future<void> chooseMonth() async {
    var year = date('${c.m}-01').year;
    final value = await sheet<String>(
      t.choose,
      (ctx, update) => [
        Row(
          children: [
            IconButton(
              tooltip: dates.previousPageTooltip,
              onPressed: year > 1 ? () => update(() => year--) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(child: Center(child: heading('$year'))),
            IconButton(
              tooltip: dates.nextPageTooltip,
              onPressed: year < 9999 ? () => update(() => year++) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Wrap(
          children: [
            for (int i = 1; i <= 12; i++)
              TextButton(
                onPressed: () =>
                    Navigator.pop(ctx, month(day(DateTime(year, i)))),
                child: Text(dates.formatMonthYear(DateTime(year, i))),
              ),
          ],
        ),
      ],
    );
    if (value != null) await attempt(() => c.jump(value));
  }

  Future<void> lessons() async {
    final l = await sheet<RowData>(
      t.lessons,
      (ctx, _) => [
        if (r.lessons.isEmpty) Text(t.none),
        for (final lesson in r.lessons)
          action(
            Icons.event,
            "${lesson['actual_date']}${lesson['state'] == 'skipped' ? ' · ${t.skipped}' : ''}${lesson['actual_date'] == lesson['scheduled_date'] ? '' : ' (← ${lesson['scheduled_date']})'}",
            c.readOnly ? null : () => Navigator.pop(ctx, lesson),
          ),
      ],
    );
    if (l == null) return;
    final String d = l['actual_date'];
    final skip = l['state'] == 'skipped';
    final choice = await sheet<String>(
      d,
      (ctx, _) => [
        action(Icons.edit_calendar, t.move, () => Navigator.pop(ctx, 'move')),
        action(
          skip ? Icons.restore : Icons.event_busy,
          skip ? t.reinstate : t.skip,
          () => Navigator.pop(ctx, 'state'),
        ),
      ],
    );
    if (choice == null) return;
    String? target = skip ? d : null;
    if (choice == 'move') {
      target = await pick(d);
      if (target == null || !await confirm(t.move, '$d → $target')) return;
    }
    final id = c.cid!;
    await attempt(
      () => c.run(() async {
        await db.reschedule(id, l['id'], target);
        if (target != null) {
          c.m = month(target);
          c.lid = l['id'];
        } else {
          c.lid = null;
        }
      }, edit: true),
      feedback: true,
    );
  }

  Widget monthBar() {
    return Material(
      color: colors.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: t.previous,
                onPressed: () => attempt(() => c.jump(shift(c.m, -1))),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton(
                  onPressed: chooseMonth,
                  child: Text(
                    period(c.m),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: t.nextMonth,
                onPressed: () => attempt(() => c.jump(shift(c.m, 1))),
                icon: const Icon(Icons.chevron_right),
              ),
              TextButton(
                onPressed: () => attempt(() => c.jump(month(c.today))),
                child: Text(t.today),
              ),
            ],
          ),
          if (c.tab == 1) lessonStrip(),
        ],
      ),
    );
  }

  Widget lessonStrip() {
    final l = c.selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: r.active.isEmpty
                ? Text(t.none, style: muted)
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: 6,
                      children: [
                        for (final item in r.active)
                          lessonDay(item, item['id'] == l?['id']),
                      ],
                    ),
                  ),
          ),
          IconButton(
            tooltip: t.lessons,
            onPressed: lessons,
            icon: const Icon(Icons.edit_calendar_outlined),
          ),
        ],
      ),
    );
  }

  Widget lessonDay(RowData l, bool selected) {
    final String d = l['actual_date'];
    final future = d.compareTo(c.today) > 0;
    final people = r.roster.where((s) => eligible(s, d));
    final done =
        people.isNotEmpty &&
        people.every((s) => r.value(s, l, 'attendance') != 'unmarked');
    final color = selected
        ? colors.onPrimary
        : future
        ? colors.onSurfaceVariant
        : colors.onSurface;
    return Semantics(
      label: '${weekday(d)} ${pretty(d)}',
      selected: selected,
      button: true,
      excludeSemantics: true,
      onTap: () => c.change(() => c.lid = l['id']),
      child: Material(
        color: selected ? colors.primary : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => c.change(() => c.lid = l['id']),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              child: Column(
                children: [
                  Text(
                    t.shortDays.split(' ')[date(d).weekday - 1],
                    style: TextStyle(fontSize: 12, color: color),
                  ),
                  Row(
                    spacing: 2,
                    children: [
                      Text(
                        '${date(d).day}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      if (done) Icon(Icons.check, size: 14, color: color),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Explains why a coming lesson is locked and offers the way past it.
  Widget futureNotice(RowData l) {
    final String d = l['actual_date'], first = r.group['first_date'];
    final notStarted = first.compareTo(c.today) > 0;
    final soon = date(d).difference(date(c.today)).inDays < 7;
    return panel([
      Text(t.future),
      if (!c.readOnly && (notStarted ? r.group['locked'] == 0 : soon)) ...[
        const SizedBox(height: 10),
        FilledButton.tonal(
          onPressed: () async {
            if (notStarted) return classForm(r.group);
            if (!await confirm(
              t.heldToday,
              '${pretty(d)} → ${pretty(c.today)}',
            )) {
              return;
            }
            final id = c.cid!, today = c.today;
            await attempt(
              () => c.run(() async {
                await db.reschedule(id, l['id'], today);
                c.m = month(today);
                c.lid = l['id'];
              }, edit: true),
            );
          },
          child: Text(notStarted ? t.changeStart : t.heldToday),
        ),
      ],
    ]);
  }

  List<Widget> lateStudents(RowData l) {
    final String d = l['actual_date'];
    final list = r.late(l).where((s) => matchesStudent(s, c.search)).toList();
    if (list.isEmpty) return const [];
    Future<void> include(List<RowData> people) async {
      if (await confirm(
        '${t.include} · ${people.length == 1 ? people.single['full_name'] : people.length}',
        '${t.includeInfo} ${pretty(d)}',
      )) {
        await attempt(() => c.include(people, d), feedback: true);
      }
    }

    return [
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: Text(t.late, style: muted)),
          if (list.length > 1)
            TextButton(
              onPressed: () => include(list),
              child: Text('${t.includeAll} (${list.length})'),
            ),
        ],
      ),
      for (final s in list)
        Row(
          children: [
            Expanded(child: Text(s['full_name'])),
            TextButton(onPressed: () => include([s]), child: Text(t.include)),
          ],
        ),
    ];
  }

  Widget registerView() {
    final l = c.selected;
    final directory = c.tab == 2, week = c.tab == 1;
    final visible = c.visible;
    final future = l != null && c.today.compareTo(l['actual_date']) < 0;
    final open = week && l != null && !future && !c.readOnly;
    final unmarked = open
        ? visible
              .where((s) => r.value(s, l, 'attendance') == 'unmarked')
              .toList()
        : <RowData>[];
    final untouched =
        open &&
        visible.isNotEmpty &&
        !r.weekly.values.any((w) => w['session_id'] == l['id']);
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (c.readOnly) heading(t.archived),
        if (r.students.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              t.noStudents,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        if (!c.readOnly && (directory || r.students.isEmpty))
          FilledButton.icon(
            onPressed: () => studentForm(),
            icon: const Icon(Icons.person_add_alt),
            label: Text(t.add),
          ),
        if (directory)
          Wrap(
            spacing: 8,
            children: [
              for (final past in [false, true])
                ChoiceChip(
                  label: Text(past ? t.past : t.active),
                  selected: c.past == past,
                  onSelected: (_) => c.change(() => c.past = past),
                ),
            ],
          ),
        if (week && future) futureNotice(l),
        if (r.students.length > 8) search(),
        if (c.tab == 0 && r.roster.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 6,
              children: [
                for (final (id, name) in [
                  ('all', t.all),
                  ('unpaid', t.unpaid),
                  ('unmarked', t.noFee),
                  ('missing', t.missing),
                ])
                  ChoiceChip(
                    label: Text(name),
                    selected: c.filter == id,
                    onSelected: (_) => c.change(() => c.filter = id),
                  ),
              ],
            ),
          ),
        if (week && l != null && r.students.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              heading(pretty(l['actual_date'])),
              if (unmarked.isNotEmpty)
                TextButton.icon(
                  onPressed: () => attempt(
                    () => c.weekly(
                      l,
                      unmarked,
                      'attendance',
                      'present',
                      bulk: true,
                    ),
                    feedback: true,
                  ),
                  icon: const Icon(Icons.done_all, size: 20),
                  label: Text('${t.bulk} (${unmarked.length})'),
                ),
            ],
          ),
        if (untouched) Text(t.tapHint, style: muted),
        if (visible.isEmpty && (c.search.isNotEmpty || c.filter != 'all'))
          Text(t.noMatch, style: muted),
        const SizedBox.shrink(),
      ],
    );
    final bar = monthBar();
    final small =
        MediaQuery.sizeOf(context).height < 530 ||
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    return Column(
      children: [
        if (!small && !directory) bar,
        Expanded(
          child: ListView.builder(
            key: ValueKey((c.cid, c.m, c.tab)),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            itemCount: visible.length + 2,
            itemBuilder: (ctx, i) {
              if (i == 0) {
                return Column(children: [if (small && !directory) bar, header]);
              }
              if (i > visible.length) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: open ? lateStudents(l) : const [],
                );
              }
              final s = visible[i - 1];
              if (directory) return directoryCard(s);
              return week ? markCard(s, l!, open) : monthCard(s);
            },
          ),
        ),
      ],
    );
  }

  IconData symbol(String v) => switch (v) {
    'present' || 'complete' || 'paid' => Icons.check_circle,
    'absent' || 'incomplete' || 'unpaid' => Icons.cancel,
    'unmarked' => Icons.radio_button_unchecked,
    _ => Icons.remove,
  };
  Color ink(String v) => switch (v) {
    'present' || 'complete' || 'paid' => colors.primary,
    'absent' || 'incomplete' || 'unpaid' => colors.error,
    _ => colors.onSurfaceVariant,
  };
  (Color, Color) fill(String v) => switch (v) {
    'present' ||
    'complete' ||
    'paid' => (colors.primaryContainer, colors.onPrimaryContainer),
    'absent' ||
    'incomplete' ||
    'unpaid' => (colors.errorContainer, colors.onErrorContainer),
    _ => (colors.surfaceContainerHighest, colors.onSurfaceVariant),
  };

  Future<void> tapMark(RowData s, String field, [RowData? l]) {
    HapticFeedback.selectionClick();
    return attempt(() => c.cycle(s, field, l));
  }

  /// One student for one lesson: three large targets, no menus.
  Widget markCard(RowData s, RowData l, bool open) => Card(
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: c.readOnly ? null : () => weekSheet(s, l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  Expanded(child: heading(s['full_name'])),
                  if (!c.readOnly)
                    Icon(
                      Icons.more_horiz,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final f in ['attendance', 'homework'])
                  Expanded(
                    child: markTile(
                      '${s['full_name']}, ${l['actual_date']}',
                      label(f),
                      r.value(s, l, f),
                      open ? () => tapMark(s, f, l) : null,
                    ),
                  ),
                Expanded(
                  child: markTile(
                    '${s['full_name']}, ${period(c.m)}',
                    t.fee,
                    r.fees[s['id']] ?? 'unmarked',
                    c.readOnly ? null : () => tapMark(s, 'fee'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget markTile(String owner, String title, String value, VoidCallback? tap) {
    final (background, foreground) = fill(value);
    return Semantics(
      label: '$owner, $title, ${label(value)}',
      button: true,
      enabled: tap != null,
      onTap: tap,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: Opacity(
            opacity: tap == null && value == 'unmarked' ? .5 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 3,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 12, color: foreground),
                    ),
                  ),
                  Icon(symbol(value), size: 24, color: foreground),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value == 'unmarked' ? '–' : label(value),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: foreground,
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
  }

  Widget monthCard(RowData s) {
    final days = r.lessons;
    return panel([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [heading(s['full_name']), feeButton(s)],
      ),
      for (final (field, name) in [('joined_on', t.join), ('left_on', t.left)])
        if (s[field] != null && month(s[field]) == c.m)
          Text('$name · ${s[field]}'),
      if (days.isNotEmpty)
        LayoutBuilder(
          builder: (ctx, limits) {
            final wide =
                MediaQuery.textScalerOf(ctx).scale(14) > 16 ||
                limits.maxWidth < 86 + 48 * days.length;
            Widget col(RowData l) {
              final String d = l['actual_date'];
              final a = r.value(s, l, 'attendance'),
                  h = r.value(s, l, 'homework');
              final enabled =
                  !c.readOnly &&
                  !['skipped', 'not_enrolled'].contains(a) &&
                  d.compareTo(c.today) <= 0;
              final title =
                  "${t.shortDays.split(' ')[date(d).weekday - 1]} ${d.substring(8)}";
              final description =
                  "${s['full_name']}, $d, ${t.attendance} ${label(a)}, ${t.homework} ${label(h)}";
              void edit() => weekSheet(s, l);
              return Semantics(
                label: description,
                button: enabled,
                onTap: enabled ? edit : null,
                excludeSemantics: true,
                child: InkWell(
                  onTap: enabled ? edit : null,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: wide
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heading(title),
                              Text(
                                '${t.attendance} · ${label(a)}',
                                style: TextStyle(color: ink(a)),
                              ),
                              Text(
                                '${t.homework} · ${label(h)}',
                                style: TextStyle(color: ink(h)),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              SizedBox(
                                height: 36,
                                child: Center(
                                  child: Text(
                                    title.replaceAll(' ', '\n'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ),
                              for (final v in [a, h])
                                SizedBox(
                                  height: 36,
                                  child: Center(
                                    child: Icon(
                                      symbol(v),
                                      size: 22,
                                      color: ink(v),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              );
            }

            if (wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final l in days) col(l)],
              );
            }
            return Row(
              children: [
                SizedBox(
                  width: 86,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final text in ['', t.attendance, t.homework])
                        SizedBox(
                          height: 36,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              text,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                for (final l in days) Expanded(child: col(l)),
              ],
            );
          },
        ),
    ]);
  }

  /// Every choice spelled out, for corrections and screen readers.
  Future<void> weekSheet(RowData s, RowData l) => sheet<void>(s['full_name'], (
    ctx,
    _,
  ) {
    final String d = l['actual_date'];
    final locked = d.compareTo(c.today) > 0;
    return [
      Text(pretty(d), style: muted),
      if (locked) Text(t.future, style: muted),
      for (final (f, yes, no) in [
        ('attendance', 'present', 'absent'),
        ('homework', 'complete', 'incomplete'),
      ])
        choices(label(f), r.value(s, l, f), [
          yes,
          no,
        ], locked ? null : (v) => c.weekly(l, [s], f, v)),
      choices('${t.fees} · ${period(c.m)}', r.fees[s['id']] ?? 'unmarked', [
        'paid',
        'unpaid',
      ], (v) => c.fee(s, v)),
      const SizedBox(height: 4),
      FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(t.close)),
    ];
  });

  Widget choices(
    String title,
    String value,
    List<String> options,
    Future<void> Function(String?)? pick,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading(title),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          for (final v in [...options, 'unmarked'])
            ChoiceChip(
              label: Text(v == 'unmarked' ? t.clear : label(v)),
              showCheckmark: false,
              selected: value == v && v != 'unmarked',
              selectedColor: fill(v).$1,
              labelStyle: TextStyle(
                color: value == v ? fill(v).$2 : colors.onSurface,
                fontWeight: value == v && v != 'unmarked'
                    ? FontWeight.w700
                    : null,
              ),
              onSelected: pick == null || (v == 'unmarked' && value == v)
                  ? null
                  : (_) => attempt(() => pick(v == 'unmarked' ? null : v)),
            ),
        ],
      ),
    ],
  );
}
