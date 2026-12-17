import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phm1/task2/note.dart';
import 'package:phm1/task2/notes_repository.dart';

void main() {
  late Directory dir;
  late NotesRepository repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('notes_test');
    repo = NotesRepository(directoryProvider: () async => dir);
  });

  tearDown(() async => dir.delete(recursive: true));

  Note note(String id, String title) => Note(
    id: id,
    title: title,
    body: 'body $id',
    updatedAt: DateTime(2026, 12, 1, 10, int.parse(id)),
  );

  test('відсутній файл: порожній список', () async {
    expect(await repo.load(), isEmpty);
  });

  test('toJson / fromJson зберігають усі поля', () {
    final n = note('1', 'A');
    expect(Note.fromJson(n.toJson()), n);
  });

  test('save створює й оновлює, delete видаляє', () async {
    await repo.save(note('1', 'A'));
    await repo.save(note('2', 'B'));
    await repo.save(note('1', 'A2'));

    var notes = await repo.load();
    expect(notes, hasLength(2));
    expect(notes.firstWhere((n) => n.id == '1').title, 'A2');

    await repo.delete('1');
    notes = await repo.load();
    expect(notes.map((n) => n.id), ['2']);
  });

  test('пошкоджений JSON: зрозуміла NotesStorageException', () async {
    await File('${dir.path}/notes.json').writeAsString('{ broken json');
    expect(
      repo.load,
      throwsA(
        isA<NotesStorageException>().having(
          (e) => e.message,
          'message',
          contains('пошкоджено'),
        ),
      ),
    );
  });

  test('reset відкладає пошкоджений файл', () async {
    await File('${dir.path}/notes.json').writeAsString('[{"id": 1}]');
    await expectLater(repo.load, throwsA(isA<NotesStorageException>()));
    await repo.reset();
    expect(await repo.load(), isEmpty);
    expect(File('${dir.path}/notes.json.broken').existsSync(), isTrue);
  });
}
