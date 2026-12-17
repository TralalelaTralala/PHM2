import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'user.dart';
import 'users_repository.dart';

/// Клієнт, що імітує відсутність мережі (перемикач «Офлайн (тест)»).
class OfflineClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      throw http.ClientException('Немає мережі (тестовий режим)', request.url);
}

enum _Status { loading, error, empty, data }

class UsersScreen extends StatefulWidget {
  final http.Client? client;

  const UsersScreen({super.key, this.client});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late final http.Client _realClient = widget.client ?? http.Client();
  SharedPreferences? _prefs;
  bool _simulateOffline = false;

  _Status _status = _Status.loading;
  UsersResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _status = _Status.loading);
    _prefs ??= await SharedPreferences.getInstance();
    final repo = UsersRepository(
      _simulateOffline ? OfflineClient() : _realClient,
      _prefs!,
    );
    try {
      final result = await repo.fetchUsers();
      if (!mounted) return;
      setState(() {
        _result = result;
        _status = result.users.isEmpty ? _Status.empty : _Status.data;
      });
    } on UsersException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _status = _Status.error;
      });
    }
  }

  @override
  void dispose() {
    if (widget.client == null) _realClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Користувачі'),
        actions: [
          const Text('Офлайн (тест)'),
          Switch(
            value: _simulateOffline,
            onChanged: (v) {
              setState(() => _simulateOffline = v);
              _load();
            },
          ),
          IconButton(
            tooltip: 'Оновити',
            icon: const Icon(Icons.refresh),
            onPressed: _status == _Status.loading ? null : _load,
          ),
        ],
      ),
      body: switch (_status) {
        _Status.loading => const Center(child: CircularProgressIndicator()),
        _Status.error => _ErrorView(message: _error!, onRetry: _load),
        _Status.empty => RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            children: const [
              SizedBox(height: 200),
              Center(child: Text('Список користувачів порожній')),
            ],
          ),
        ),
        _Status.data => _buildList(_result!),
      },
    );
  }

  Widget _buildList(UsersResult result) {
    return Column(
      children: [
        if (result.fromCache)
          MaterialBanner(
            backgroundColor: Colors.amber.shade100,
            leading: const Icon(Icons.cloud_off),
            content: Text(
              'Офлайн: показано збережені дані'
              '${result.cachedAt != null ? ' від ${_formatDate(result.cachedAt!)}' : ''}'
              '\n${result.error ?? ''}',
            ),
            actions: [
              TextButton(onPressed: _load, child: const Text('Повторити')),
            ],
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              itemCount: result.users.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) => _UserTile(user: result.users[i]),
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _UserTile extends StatelessWidget {
  final User user;
  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: CircleAvatar(child: Text(user.name.characters.first)),
      title: Text(user.name),
      subtitle: Text('@${user.username} · ${user.email}'),
      childrenPadding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Телефон: ${user.phone}'),
        Text('Адреса: ${user.address}'),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторити'),
            ),
          ],
        ),
      ),
    );
  }
}
