import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Де фізично лежить JSON-текст нотаток.
abstract class NotesStorage {
  /// Текст JSON або null, якщо даних ще немає.
  Future<String?> read();

  Future<void> write(String json);

  /// Відкладає пошкоджені дані в резервну копію.
  Future<void> backup();
}

/// Основне сховище: файл `notes.json` у директорії документів (Windows, Android).
class FileNotesStorage implements NotesStorage {
  final Future<Directory> Function() directoryProvider;
  final String fileName;

  FileNotesStorage(this.directoryProvider, this.fileName);

  Future<File> _file() async {
    final dir = await directoryProvider();
    return File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  @override
  Future<String?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  /// Запис через тимчасовий файл, щоб збій під час запису не зіпсував дані.
  @override
  Future<void> write(String json) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    if (await file.exists()) await file.delete();
    await tmp.rename(file.path);
  }

  @override
  Future<void> backup() async {
    final file = await _file();
    if (!await file.exists()) return;
    final copy = File('${file.path}.broken');
    if (await copy.exists()) await copy.delete();
    await file.rename(copy.path);
  }
}

/// У браузері файлової системи немає: той самий JSON-текст лежить у localStorage.
class WebNotesStorage implements NotesStorage {
  final String key;
  WebNotesStorage([this.key = 'notes.json']);

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String json) async =>
      (await SharedPreferences.getInstance()).setString(key, json);

  @override
  Future<void> backup() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(key);
    if (text == null) return;
    await prefs.setString('$key.broken', text);
    await prefs.remove(key);
  }
}
