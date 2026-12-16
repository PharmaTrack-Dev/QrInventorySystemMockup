// =====================================================================
// FakeData  -  makes up PLACEHOLDER items and users for the prototype.
//
// Nothing here is real TSU data. A fixed "seed" for Random means the
// same fake list is generated every time the app starts, which makes
// demos repeatable.
// =====================================================================

import 'dart:math';

import '../models/app_user.dart';
import '../models/property_item.dart';

class FakeData {
  // "static" = belongs to the class, so we call FakeData.users directly.
  static const AppUser currentUser =
      AppUser(id: 1, fullName: 'Demo Staff', role: 'Staff');

  /// Other pretend users, so the Central Log shows more than one person.
  static const List<AppUser> otherUsers = [
    AppUser(id: 2, fullName: 'Sample User A'),
    AppUser(id: 3, fullName: 'Sample User B'),
    AppUser(id: 4, fullName: 'Sample Admin', role: 'Admin'),
  ];

  static const _descriptions = [
    'Laptop computer', 'Desktop computer set', 'Projector', 'Office chair',
    'Steel filing cabinet', 'Air conditioner (window type)', 'Printer',
    'Office table', 'Whiteboard', 'Electric fan', 'Network switch',
    'Microscope', 'Smart TV', 'Document scanner', 'UPS battery backup',
  ];

  static const _owners = [
    'Sample College A', 'Sample College B', 'Sample Office C',
    'Sample Department D', 'Sample Library',
  ];

  static const _endUsers = [
    'End User 01', 'End User 02', 'End User 03', 'End User 04',
    'End User 05', 'End User 06',
  ];

  static const _locations = [
    'Building A, Room 101', 'Building A, Room 204', 'Building B, Lab 1',
    'Building B, Lab 2', 'Main Office', 'Library, 2nd Floor',
    'Building C, Faculty Room',
  ];

  /// Generates [count] fake items with unique Property and Serial numbers.
  static List<PropertyItem> generateItems({int count = 30, int seed = 42}) {
    final rng = Random(seed);
    // Small helper that picks a random element from a list.
    T pick<T>(List<T> list) => list[rng.nextInt(list.length)];

    return List.generate(count, (i) {
      final n = (i + 1).toString().padLeft(4, '0'); // 1 -> "0001"
      return PropertyItem(
        propertyNo: 'PN-2024-$n',
        serialNo: 'SN-${rng.nextInt(900000) + 100000}-$n',
        propertyOwner: pick(_owners),
        description: pick(_descriptions),
        endUser: pick(_endUsers),
        location: pick(_locations),
      );
    });
  }

  /// A fake GPS point near a made-up campus center, so the map
  /// numbers look realistic without being anyone's real location.
  static (double, double) fakeGps(Random rng) => (
        15.0 + rng.nextDouble() * 0.01,
        120.0 + rng.nextDouble() * 0.01,
      );
}
