import 'dart:io';

/// Propagate the display name in lib/main.dart to both native launchers.
void main() {
  final source = File('lib/main.dart').readAsStringSync();
  final name = RegExp(
    r"const appName\s*=\s*'([^']+)';",
  ).firstMatch(source)!.group(1)!;
  final escaped = name
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  final ios = File('ios/Runner/Info.plist');
  ios.writeAsStringSync(
    ios.readAsStringSync().replaceAllMapped(
      RegExp(
        r'(<key>CFBundle(?:Display)?Name</key>\s*<string>)[^<]*(</string>)',
      ),
      (m) => '${m[1]}$escaped${m[2]}',
    ),
  );
  File('android/app/src/main/res/values/name.xml').writeAsStringSync(
    '<resources><string name="app_name">$escaped</string></resources>\n',
  );
}
