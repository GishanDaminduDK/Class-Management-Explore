import 'dart:io';

import 'package:flutter/services.dart';

class Files {
  static const channel = MethodChannel('register/files');
  static Future<File> database() async => File(
    '${await channel.invokeMethod<String>("directory")}/register.sqlite',
  );
  static Future<bool> send(String name, String content, bool share) async =>
      await channel.invokeMethod<bool>(share ? 'share' : 'save', {
        'name': name,
        'content': content,
      }) ??
      false;
  static Future<String?> read() => channel.invokeMethod<String>('read');
}
