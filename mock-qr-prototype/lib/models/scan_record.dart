// =====================================================================
// ScanRecord  -  "user X scanned item Y at time Z" (the "Scans" table).
//
// A new ScanRecord is added EVERY time someone saves a scan, even if the
// item was already found before. That is the same rule as the backend.
// =====================================================================

import 'app_user.dart';
import 'property_item.dart';

class ScanRecord {
  final int id;
  final AppUser user;
  final PropertyItem item;
  final DateTime scannedAt;
  final double? latitude; // "?" = may be null (no GPS fix)
  final double? longitude;
  final String? deviceInfo;

  const ScanRecord({
    required this.id,
    required this.user,
    required this.item,
    required this.scannedAt,
    this.latitude,
    this.longitude,
    this.deviceInfo,
  });

  /// "15.4870, 120.5930" or "No GPS".
  String get gpsText => (latitude == null || longitude == null)
      ? 'No GPS'
      : '${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)}';
}
