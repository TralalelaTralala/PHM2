import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:phm1/task3/users_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _usersJson = [
  {
    'id': 1,
    'name': 'Leanne Graham',
    'username': 'Bret',
    'email': 'Sincere@april.biz',
    'phone': '1-770-736-8031',
    'address': {
      'street': 'Kulas Light',
      'suite': 'Apt. 556',
      'city': 'Gwenborough',
      'zipcode': '92998-3874',
    },
  },
  {
    'id': 2,
    'name': 'Ervin Howell',
    'username': 'Antonette',
    'email': 'Shanna@melissa.tv',
    'phone': '010-692-6593',
    'address': {
      'street': 'Victor Plains',
      'suite': 'Suite 879',
      'city': 'Wisokyburgh',
      'zipcode': '90566-7771',
    },
  },
];

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('успішна відповідь 200: парсить користувачів і кешує', () async {
    final client = MockClient((request) async {
      expect(
        request.url.toString(),
        'https://jsonplaceholder.typicode.com/users',
      );
      return http.Response(
        jsonEncode(_usersJson),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final result = await UsersRepository(client, prefs).fetchUsers();

    expect(result.fromCache, isFalse);
    expect(result.users, hasLength(2));
    expect(result.users.first.name, 'Leanne Graham');
    expect(result.users.first.address.city, 'Gwenborough');
    expect(prefs.getString(UsersRepository.cacheKey), isNotNull);
  });

  test('статус 500 без кешу: кидає UsersException з кодом', () async {
    final client = MockClient((_) async => http.Response('Server error', 500));

    expect(
      () => UsersRepository(client, prefs).fetchUsers(),
      throwsA(
        isA<UsersException>().having(
          (e) => e.message,
          'message',
          contains('500'),
        ),
      ),
    );
  });

  test('статус 500 після успішної відповіді: повертає кеш', () async {
    final ok = MockClient(
      (_) async => http.Response(jsonEncode(_usersJson), 200),
    );
    await UsersRepository(ok, prefs).fetchUsers();

    final fail = MockClient((_) async => http.Response('Server error', 500));
    final result = await UsersRepository(fail, prefs).fetchUsers();

    expect(result.fromCache, isTrue);
    expect(result.users, hasLength(2));
    expect(result.error, contains('500'));
  });

  test('немає мережі без кешу: UsersException', () async {
    final client = MockClient(
      (r) async => throw http.ClientException('offline', r.url),
    );

    expect(
      () => UsersRepository(client, prefs).fetchUsers(),
      throwsA(isA<UsersException>()),
    );
  });
}
