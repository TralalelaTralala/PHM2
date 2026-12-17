class Address {
  final String street;
  final String suite;
  final String city;
  final String zipcode;

  const Address({
    required this.street,
    required this.suite,
    required this.city,
    required this.zipcode,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    street: json['street'] as String? ?? '',
    suite: json['suite'] as String? ?? '',
    city: json['city'] as String? ?? '',
    zipcode: json['zipcode'] as String? ?? '',
  );

  @override
  String toString() => '$street, $suite, $city $zipcode';
}

class User {
  final int id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final Address address;

  const User({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.address,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as int,
    name: json['name'] as String,
    username: json['username'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    address: Address.fromJson(
      Map<String, dynamic>.from(json['address'] as Map? ?? const {}),
    ),
  );
}
