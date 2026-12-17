import 'package:flutter/material.dart';

import 'note.dart';
import 'notes_repository.dart';

class NotesScreen extends StatefulWidget {
  final NotesRepository? repository;

  const NotesScreen({super.key, this.repository});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final NotesRepository _repo = widget.repository ?? NotesRepository();
  List<Note> _notes = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notes = await _repo.load();
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
      });
    } on NotesStorageException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } on NotesStorageException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit([Note? note]) async {
    final result = await showDialog<Note>(
      context: context,
      builder: (_) => _NoteDialog(note: note),
    );
    if (result != null) await _run(() => _repo.save(result));
  }

  Future<void> _delete(Note note) async {
    await _run(() => _repo.delete(note.id));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Нотатку «${note.title}» видалено'),
        action: SnackBarAction(
          label: 'Повернути',
          onPressed: () => _run(() => _repo.save(note)),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Нотатки')),
      floatingActionButton: _error == null
          ? FloatingActionButton(
              tooltip: 'Нова нотатка',
              onPressed: () => _edit(),
              child: const Icon(Icons.add),
            )
          : null,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _load,
                child: const Text('Спробувати ще'),
              ),
              TextButton(
                onPressed: () => _run(_repo.reset),
                child: const Text('Почати з порожнього списку'),
              ),
            ],
          ),
        ),
      );
    }
    if (_notes.isEmpty) {
      return const Center(child: Text('Нотаток поки немає'));
    }
    return ListView.separated(
      itemCount: _notes.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final note = _notes[i];
        return ListTile(
          title: Text(note.title.isEmpty ? '(без назви)' : note.title),
          subtitle: Text(
            '${note.body}\n${_formatDate(note.updatedAt)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: true,
          onTap: () => _edit(note),
          trailing: IconButton(
            tooltip: 'Видалити',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(note),
          ),
        );
      },
    );
  }
}

class _NoteDialog extends StatefulWidget {
  final Note? note;
  const _NoteDialog({this.note});

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _title = TextEditingController(text: widget.note?.title);
  late final _body = TextEditingController(text: widget.note?.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _submit() {
    if (_title.text.trim().isEmpty && _body.text.trim().isEmpty) {
      Navigator.pop(context);
      return;
    }
    final now = DateTime.now();
    final old = widget.note;
    Navigator.pop(
      context,
      old == null
          ? Note(
              id: now.microsecondsSinceEpoch.toString(),
              title: _title.text.trim(),
              body: _body.text.trim(),
              updatedAt: now,
            )
          : old.copyWith(
              title: _title.text.trim(),
              body: _body.text.trim(),
              updatedAt: now,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.note == null ? 'Нова нотатка' : 'Редагування'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Заголовок'),
            ),
            TextField(
              controller: _body,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Текст'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Скасувати'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Зберегти')),
      ],
    );
  }
}
