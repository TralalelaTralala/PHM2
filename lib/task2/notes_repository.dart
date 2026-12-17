import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'note.dart';
import 'notes_storage.dart';

/// Помилка читання файлу нотаток (наприклад, пошкоджений JSON).
class NotesStorageException implements Exception {
  final String message;
  const NotesStorageException(this.message);

  @override
  String toString() => message;
}

/// Зберігає список нотаток у JSON-файлі в директорії документів.
class NotesRepository {
  static const String defaultFileName = 'notes.json';

  final NotesStorage _storage;

  /// [directoryProvider] можна підмінити в тестах на тимчасову папку.
  /// У веб-версії замість файлу використовується [WebNotesStorage].
  NotesRepository({
    Future<Directory> Function()? directoryProvider,
    String fileName = defaultFileName,
    NotesStorage? storage,
  }) : _storage =
           storage ??
           (kIsWeb
               ? WebNotesStorage(fileName)
               : FileNotesStorage(
                   directoryProvider ?? getApplicationDocumentsDirectory,
                   fileName,
                 ));

  /// Відсутній файл - порожній список.
  /// Пошкоджений JSON - [NotesStorageException] із зрозумілим текстом.
  Future<List<Note>> load() async {
    final String? text;
    try {
      text = await _storage.read();
    } on FileSystemException catch (e) {
      throw NotesStorageException(
        'Не вдалося прочитати файл нотаток: ${e.message}',
      );
    }
    if (text == null || text.trim().isEmpty) return [];

    try {
      final data = jsonDecode(text);
      if (data is! List) {
        throw const FormatException('очікувався список нотаток');
      }
      final notes = data
          .map((e) => Note.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return notes;
    } on FormatException {
      throw const NotesStorageException(
        'Файл нотаток пошкоджено: це не коректний JSON.',
      );
    } on TypeError {
      throw const NotesStorageException(
        'Файл нотаток пошкоджено: неочікувана структура даних.',
      );
    }
  }

  /// Створює нову нотатку або оновлює наявну з тим самим id.
  Future<void> save(Note note) async {
    final notes = await load();
    final index = notes.indexWhere((n) => n.id == note.id);
    if (index == -1) {
      notes.add(note);
    } else {
      notes[index] = note;
    }
    await _write(notes);
  }

  Future<void> delete(String id) async {
    final notes = await load();
    notes.removeWhere((n) => n.id == id);
    await _write(notes);
  }

  /// Відкладає пошкоджений файл у резервну копію і починає з порожнього списку.
  Future<void> reset() => _storage.backup();

  Future<void> _write(List<Note> notes) async {
    const encoder = JsonEncoder.withIndent('  ');
    await _storage.write(
      encoder.convert(notes.map((n) => n.toJson()).toList()),
    );
  }
}
