import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'user.dart';

class UsersException implements Exception {
  final String message;
  const UsersException(this.message);

  @override
  String toString() => message;
}

/// Результат завантаження: дані та звідки вони (мережа чи кеш).
class UsersResult {
  final List<User> users;
  final bool fromCache;
  final DateTime? cachedAt;

  /// Чому довелося взяти кеш (для банера на екрані).
  final String? error;

  const UsersResult(
    this.users, {
    this.fromCache = false,
    this.cachedAt,
    this.error,
  });
}

class UsersRepository {
  static final Uri usersUri = Uri.parse(
    'https://jsonplaceholder.typicode.com/users',
  );
  static const Duration timeout = Duration(seconds: 5);
  static const String cacheKey = 'users_cache_body';
  static const String cacheTimeKey = 'users_cache_time';

  final http.Client _client;
  final SharedPreferences _prefs;

  UsersRepository(this._client, this._prefs);

  /// Завантажує список із мережі (таймаут 5 с, перевірка статус-коду).
  /// Успішна відповідь кешується. Якщо мережа недоступна, повертається
  /// остання збережена відповідь; якщо її немає, кидається [UsersException].
  Future<UsersResult> fetchUsers() async {
    try {
      final response = await _client
          .get(usersUri, headers: {'Accept': 'application/json'})
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw UsersException('Сервер відповів кодом ${response.statusCode}');
      }
      final body = utf8.decode(response.bodyBytes);
      final users = _parse(body);
      await _prefs.setString(cacheKey, body);
      await _prefs.setString(cacheTimeKey, DateTime.now().toIso8601String());
      return UsersResult(users);
    } on UsersException catch (e) {
      return _fromCacheOr(e.message);
    } on TimeoutException {
      return _fromCacheOr('Сервер не відповів за ${timeout.inSeconds} с');
    } on FormatException {
      return _fromCacheOr('Сервер повернув некоректні дані');
    } on TypeError {
      return _fromCacheOr('Сервер повернув некоректні дані');
    } on Exception {
      return _fromCacheOr('Немає з\'єднання з мережею');
    }
  }

  UsersResult _fromCacheOr(String error) {
    final body = _prefs.getString(cacheKey);
    if (body == null) throw UsersException(error);
    final time = _prefs.getString(cacheTimeKey);
    return UsersResult(
      _parse(body),
      fromCache: true,
      cachedAt: time == null ? null : DateTime.tryParse(time),
      error: error,
    );
  }

  List<User> _parse(String body) {
    final data = jsonDecode(body);
    if (data is! List) throw const FormatException('Очікувався список');
    return data
        .map((e) => User.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
