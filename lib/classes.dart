part of 'main.dart';

extension _Classes on _HomeState {
  Widget classesView() {
    final list = c.classes
        .where(
          (g) =>
              (g['archived_at'] != null) == c.archived &&
              g['name'].toString().toLowerCase().contains(
                c.search.trim().toLowerCase(),
              ),
        )
        .toList();
    if (c.classes.isEmpty && !c.archived) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            spacing: 20,
            children: [
              Icon(Icons.fact_check_outlined, size: 56, color: colors.primary),
              Text(
                t.welcome,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              languagePicker(setLanguage),
              FilledButton.icon(
                onPressed: () => classForm(),
                icon: const Icon(Icons.add),
                label: Text(t.newClass),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (c.classes.length > 6) ...[
          search(home: true),
          const SizedBox(height: 14),
        ],
        for (final g in list) classCard(g),
        if (list.isEmpty) Text(t.noMatch, style: muted),
      ],
    );
  }

  Widget classCard(RowData g) {
    final String? upcoming = c.archived ? null : c.upcoming[g['id']];
    final now = upcoming == c.today;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => attempt(() => c.open(g['id'])),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 14,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
                padding: const EdgeInsets.all(6),
                alignment: Alignment.center,
                width: MediaQuery.textScalerOf(context).scale(52),
                decoration: BoxDecoration(
                  color: now ? colors.primary : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  t.shortDays.split(' ')[g['weekday'] - 1],
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: now ? colors.onPrimary : colors.onSurface,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    heading(g['name']),
                    Text('${t.students} ${g['total']}', style: muted),
                    if (upcoming != null)
                      Text(
                        now ? t.today : '${t.next} · ${pretty(upcoming)}',
                        style: now
                            ? TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              )
                            : muted,
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> classForm([RowData? g]) async {
    var name = g?['name'] as String? ?? '',
        first = g?['first_date'] as String? ?? c.today;
    String? error;
    bool busy = false;
    final locked = g?['locked'] == 1;
    await sheet<void>(
      g == null
          ? t.newClass
          : c.readOnly
          ? t.activate
          : t.editClass,
      (ctx, update) => [
        TextFormField(
          initialValue: name,
          onChanged: (v) => name = v,
          decoration: InputDecoration(labelText: t.className),
        ),
        DropdownButtonFormField<int>(
          key: ValueKey(first),
          initialValue: date(first).weekday,
          isExpanded: true,
          decoration: InputDecoration(labelText: t.weekday),
          items: [
            for (var i = 1; i <= 7; i++)
              DropdownMenuItem(
                value: i,
                child: Text(weekday(latest(c.today, i))),
              ),
          ],
          onChanged: locked
              ? null
              : (v) => update(() => first = latest(c.today, v!)),
        ),
        action(
          Icons.event,
          '${t.first} · ${pretty(first)}',
          locked
              ? null
              : () async {
                  final d = await pick(first);
                  if (d != null && ctx.mounted) update(() => first = d);
                },
        ),
        if (locked) Text(t.locked),
        if (error != null) Text(error!, style: TextStyle(color: colors.error)),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  update(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    if (g != null &&
                        first != g['first_date'] &&
                        !await confirm(
                          t.editClass,
                          '${t.scheduleInfo} $first · ${weekday(first)}',
                        )) {
                      return;
                    }
                    await c.run(() async {
                      await db.saveClass(name, first, id: g?['id']);
                      if (g != null) c.lid = null;
                    }, edit: true);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    error = message(e);
                  } finally {
                    if (ctx.mounted) update(() => busy = false);
                  }
                },
          child: Text(t.save),
        ),
      ],
    );
  }

  Future<void> classMenu() async {
    final g = r.group;
    final choice = await sheet<String>(
      g['name'],
      (ctx, _) => [
        action(
          Icons.edit_outlined,
          c.readOnly ? t.activate : t.editClass,
          () => Navigator.pop(ctx, 'edit'),
        ),
        if (!c.readOnly)
          action(
            Icons.archive_outlined,
            t.archive,
            () => Navigator.pop(ctx, 'archive'),
          ),
        action(
          Icons.calendar_month,
          t.lessons,
          () => Navigator.pop(ctx, 'dates'),
        ),
        action(
          Icons.settings_outlined,
          t.settingsLabel,
          () => Navigator.pop(ctx, 'settings'),
        ),
      ],
    );
    if (choice == 'edit') await classForm(g);
    if (choice == 'archive' && await confirm(t.archive, t.archiveInfo)) {
      await attempt(
        () => c.run(() async {
          await db.saveClass(
            g['name'],
            g['first_date'],
            id: g['id'],
            archive: true,
          );
        }, edit: true),
      );
    }
    if (choice == 'dates') await lessons();
    if (choice == 'settings') await settings();
  }

  Future<void> studentForm([RowData? s]) async {
    final group = r.group;
    final String start = group['first_date'];
    var name = s?['full_name'] as String? ?? '',
        phone = s?['phone_text'] as String? ?? '';
    String joined =
        s?['joined_on'] ??
        // Every lesson this month can then be marked straight away.
        (month(c.today).compareTo(month(start)) > 0
            ? '${month(c.today)}-01'
            : start);
    String? left = s?['left_on'], error;
    bool busy = false;
    await sheet<void>(
      s == null ? t.add : t.edit,
      (ctx, update) => [
        TextFormField(
          initialValue: name,
          onChanged: (v) => name = v,
          decoration: InputDecoration(labelText: t.fullName),
        ),
        TextFormField(
          initialValue: phone,
          keyboardType: TextInputType.phone,
          onChanged: (v) => phone = v,
          decoration: InputDecoration(labelText: t.tel),
        ),
        action(Icons.date_range, '${t.join} · ${pretty(joined)}', () async {
          final d = await pick(joined);
          if (d != null && ctx.mounted) update(() => joined = d);
        }),
        if (joined != start)
          TextButton(
            onPressed: () => update(() => joined = start),
            child: Text('${t.first} · ${pretty(start)}'),
          ),
        if (s != null) ...[
          if (left == null)
            TextButton(
              onPressed: () => update(() => left = c.today),
              child: Text(t.remove),
            )
          else ...[
            Text(t.removeInfo),
            action(Icons.event_busy, '${t.left} · $left', () async {
              final d = await pick(left!);
              if (d != null && ctx.mounted) update(() => left = d);
            }),
            TextButton(
              onPressed: () => update(() => left = null),
              child: Text(t.resume),
            ),
          ],
        ],
        if (error != null) Text(error!, style: TextStyle(color: colors.error)),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  update(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    Future<void> save(bool allow) => c.run(
                      () async {
                        await db.student(
                          group['id'],
                          name,
                          phone,
                          joined,
                          id: s?['id'],
                          left: left,
                          allowDuplicate: allow,
                        );
                      },
                      edit: true,
                      inverse: s == null
                          ? null
                          : () async {
                              await db.student(
                                group['id'],
                                s['full_name'],
                                s['phone_text'],
                                s['joined_on'],
                                id: s['id'],
                                left: s['left_on'],
                                allowDuplicate: true,
                              );
                            },
                    );
                    try {
                      await save(false);
                    } catch (e) {
                      if (e != 'siblings') rethrow;
                      if (!await confirm(t.students, t.siblings)) return;
                      await save(true);
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) toast(t.saved, undo: s != null);
                  } catch (e) {
                    error = message(e);
                  } finally {
                    if (ctx.mounted) update(() => busy = false);
                  }
                },
          child: Text(t.save),
        ),
      ],
    );
  }

  Widget directoryCard(RowData s) => panel([
    ListTile(
      contentPadding: EdgeInsets.zero,
      title: heading(s['full_name']),
      subtitle: Text(
        "${s['phone_text']}\n${t.join}  ${s['joined_on']}${s['left_on'] == null ? '' : '\n${t.left}  ${s['left_on']}'}",
      ),
      trailing: c.readOnly ? null : const Icon(Icons.edit_outlined),
      onTap: c.readOnly ? null : () => studentForm(s),
    ),
  ]);
}
