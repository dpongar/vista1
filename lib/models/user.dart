enum UserRole {
  admin('admin', 'Admin'),
  user('usuario', 'Usuario');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole fromValue(String? rawRole) {
    if (rawRole == admin.value) {
      return admin;
    }
    return user;
  }
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.alertasGestionadas = 0,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final int alertasGestionadas;

  bool get isAdmin => role == UserRole.admin;
  int get colorSeed => (uid.isNotEmpty ? uid : '$name|$email').codeUnits.fold(
    0,
    (sum, value) => sum + value,
  );

  factory AppUser.fromMap(Map<String, dynamic> data) {
    return AppUser(
      uid: (data['uid'] ?? '').toString(),
      name: (data['nombre'] ?? data['name'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      role: UserRole.fromValue(data['rol']?.toString()),
      alertasGestionadas: (data['alertas_gestionadas'] as num?)?.toInt() ?? 0,
    );
  }

  String get initials {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return '?';
    }

    final parts = cleanName.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}
