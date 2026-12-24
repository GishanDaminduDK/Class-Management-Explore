part of 'main.dart';

extension _ExportTools on _HomeState {
  List<Widget> sendOptions(BuildContext ctx) => [
    Text(t.privacy, style: TextStyle(color: colors.error)),
    FilledButton.icon(
      onPressed: () => Navigator.pop(ctx, false),
      icon: const Icon(Icons.save_alt),
      label: Text(t.saveFile),
    ),
    TextButton.icon(
      onPressed: () => Navigator.pop(ctx, true),
      icon: const Icon(Icons.ios_share),
      label: Text(t.share),
    ),
  ];
  Future<void> exportMenu() async {
    final choice = await sheet<String>(
      t.export,
      (ctx, _) => [
        action(Icons.table_view, t.report, () => Navigator.pop(ctx, 'csv')),
        action(Icons.save_alt, t.backup, () => Navigator.pop(ctx, 'backup')),
      ],
    );
    if (choice == 'backup') await attempt(backup);
    if (choice != 'csv') return;
    bool phone = false;
    final data = r;
    final share = await sheet<bool>(
      t.report,
      (ctx, update) => [
        heading("${data.group['name']} · ${period(data.m)}"),
        Text('${data.roster.length} ${t.students}\n${t.fields}'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: phone,
          title: Text(t.includePhone),
          onChanged: (v) => update(() => phone = v),
        ),
        ...sendOptions(ctx),
      ],
    );
    if (share != null) {
      await attempt(() async {
        final saved = await Files.send(
          'class_register_${data.m}.csv',
          report(data, phone: phone),
          share,
        );
        if (saved && !share) toast(t.saved);
      });
    }
  }

  Future<void> backup() async {
    final share = await sheet<bool>(
      t.backup,
      (ctx, _) => [Text(t.loss), ...sendOptions(ctx)],
    );
    if (share == null) return;
    final saved = await Files.send(
      'class_register_backup_${db.today}.json',
      await db.backup(),
      share,
    );
    if (saved && !share) toast(t.saved);
  }

  Future<void> setLanguage(String code) =>
      attempt(() => c.run(() => db.setLanguage(code)));

  Widget languagePicker(ValueChanged<String> pick) => SegmentedButton<String>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: 'si', label: Text('සිංහල')),
      ButtonSegment(value: 'en', label: Text('English')),
    ],
    selected: {c.language},
    onSelectionChanged: (v) => pick(v.single),
  );

  Future<void> settings() async {
    final value = await sheet<String>(
      t.settingsLabel,
      (ctx, _) => [
        heading(t.language),
        languagePicker((code) => Navigator.pop(ctx, code)),
        const SizedBox(height: 4),
        heading(t.backups),
        Text(t.loss, style: muted),
        action(Icons.save_alt, t.backup, () => Navigator.pop(ctx, 'save')),
        action(
          Icons.settings_backup_restore,
          t.restore,
          () => Navigator.pop(ctx, 'restore'),
        ),
        if (c.cid == null && !c.archived)
          action(
            Icons.inventory_2_outlined,
            t.archived,
            () => Navigator.pop(ctx, 'archived'),
          ),
      ],
    );
    if (value == 'si' || value == 'en') await setLanguage(value!);
    if (value == 'archived') {
      c.change(() {
        c.archived = true;
        c.reset();
      });
    }
    if (value == 'save') await attempt(backup);
    if (value == 'restore') await attempt(restore);
  }

  Future<void> restore() async {
    final source = await Files.read();
    if (source == null) return;
    final snapshot = await Snapshot.parse(source);
    if (!mounted) return;
    final ok = await sheet<bool>(
      t.restore,
      (ctx, _) => [
        Text(
          "${snapshot.exported}\n${t.classes} · ${snapshot.data['classes']!.length}\n${t.students} · ${snapshot.data['class_students']!.length}\n${t.lessons} · ${snapshot.data['sessions']!.length}",
        ),
        Text(t.replace),
        TextButton(onPressed: () => attempt(backup), child: Text(t.backup)),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(t.restore),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(t.cancel),
        ),
      ],
    );
    if (ok == true && await confirm(t.restore, t.replace)) {
      await c.run(() async {
        await db.restore(snapshot);
        c.archived = false;
        c.cid = null;
        c.register = null;
        c.reset();
      }, edit: true);
      if (mounted) toast(t.saved);
    }
  }
}
