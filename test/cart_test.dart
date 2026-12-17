import 'package:flutter_test/flutter_test.dart';
import 'package:phm1/cart.dart';

void main() {
  group('Cart', () {
    late Cart cart;

    setUp(() => cart = Cart());

    test('новий кошик порожній', () {
      expect(cart.count, 0);
    });

    test('add без qty додає 1 одиницю', () {
      cart.add('apple');
      expect(cart.count, 1);
    });

    test('повторний add того самого id сумує кількість', () {
      cart.add('apple', 2);
      cart.add('apple', 3);
      cart.add('pear');
      expect(cart.count, 6);
    });

    test('add з qty <= 0 кидає ArgumentError і не змінює кошик', () {
      cart.add('apple', 2);
      expect(() => cart.add('apple', 0), throwsArgumentError);
      expect(() => cart.add('apple', -5), throwsA(isA<ArgumentError>()));
      expect(cart.count, 2);
    });

    test('remove видаляє товар повністю', () {
      cart.add('apple', 4);
      cart.add('pear', 1);
      cart.remove('apple');
      expect(cart.count, 1);
    });

    test('remove неіснуючого id нічого не ламає', () {
      cart.add('apple');
      cart.remove('banana');
      expect(cart.count, 1);
    });
  });
}
