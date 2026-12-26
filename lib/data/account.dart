enum Role {
  developer('Developer'),
  admin('Admin');

  const Role(this.label);

  final String label;
}

class Account {
  const Account(this.username, this.role);

  final String username;
  final Role role;

  bool get isDeveloper => role == Role.developer;
}

/// Akun admin seperti yang dilihat developer.
class AdminEntry {
  const AdminEntry({required this.id, required this.username, this.password});

  factory AdminEntry.fromJson(Map<String, dynamic> json) => AdminEntry(
    id: json['id'] as String,
    username: json['username'] as String,
    password: json['password'] as String?,
  );

  final String id;
  final String username;

  /// null jika password diubah di luar aplikasi.
  final String? password;
}

const passwordMinLength = 6;

/// Pesan kesalahan format, atau null jika username valid.
String? usernameError(String value) {
  final valid =
      value.length >= 3 &&
      value.length <= 32 &&
      RegExp(r'^[A-Za-z0-9]+([._][A-Za-z0-9]+)*$').hasMatch(value);
  return valid
      ? null
      : 'Username 3 sampai 32 huruf atau angka, boleh titik dan garis bawah';
}

String? passwordError(String value) => value.length < passwordMinLength
    ? 'Password minimal $passwordMinLength karakter'
    : null;
