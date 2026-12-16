// =====================================================================
// AppUser  -  a person who scans items (the "Users" table).
// Only the fields the screens need. No email or password in the mock.
// =====================================================================

class AppUser {
  final int id;
  final String fullName;
  final String role; // "Staff" or "Admin", like the backend

  const AppUser({required this.id, required this.fullName, this.role = 'Staff'});

  /// First letters of the name, for the little circle avatar.
  String get initials => fullName
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();
}
