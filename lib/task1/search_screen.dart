import 'package:flutter/material.dart';

import 'search_history_service.dart';

class SearchScreen extends StatefulWidget {
  /// Можна передати готовий сервіс (наприклад, у тестах).
  final SearchHistoryService? service;

  const SearchScreen({super.key, this.service});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  SearchHistoryService? _service;
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final service = widget.service ?? await SearchHistoryService.create();
    if (!mounted) return;
    setState(() {
      _service = service;
      _history = service.getAll();
    });
  }

  Future<void> _search([String? value]) async {
    final service = _service;
    if (service == null) return;
    final query = (value ?? _controller.text).trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Введіть запит')));
      return;
    }
    await service.add(query);
    _controller.clear();
    setState(() => _history = service.getAll());
  }

  Future<void> _remove(String query) async {
    await _service!.remove(query);
    setState(() => _history = _service!.getAll());
  }

  Future<void> _clear() async {
    await _service!.clear();
    setState(() => _history = _service!.getAll());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Історія пошуку'),
        actions: [
          IconButton(
            key: const Key('clear_history'),
            tooltip: 'Очистити історію',
            icon: const Icon(Icons.delete_sweep),
            onPressed: _history.isEmpty ? null : _clear,
          ),
        ],
      ),
      body: _service == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    key: const Key('search_field'),
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      labelText: 'Пошук',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        key: const Key('search_button'),
                        icon: const Icon(Icons.search),
                        onPressed: _search,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _history.isEmpty
                      ? const Center(child: Text('Історія порожня'))
                      : ListView.builder(
                          itemCount: _history.length,
                          itemBuilder: (context, i) {
                            final item = _history[i];
                            return ListTile(
                              key: ValueKey('history_$item'),
                              leading: const Icon(Icons.history),
                              title: Text(item),
                              onTap: () => _search(item),
                              trailing: IconButton(
                                tooltip: 'Видалити',
                                icon: const Icon(Icons.close),
                                onPressed: () => _remove(item),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
