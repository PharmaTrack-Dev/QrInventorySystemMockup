// =====================================================================
// MockRepository  -  stands in for the real ASP.NET API.
//
// Everything is kept in memory (lists), so it resets when the app
// restarts. Each method is named after the API endpoint it pretends to
// be, so later we can swap this class for one that uses http calls:
//
//   recordScan()   ->  POST /api/scans
//   myScans()      ->  GET  /api/scans/mine?userId=
//   allScans()     ->  (central log: all scans, newest first)
//   findBySerial() ->  GET  /api/items/{serialNo}
//
// It "extends ChangeNotifier" so screens can listen and redraw
// automatically when a new scan is saved.
// =====================================================================

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/property_item.dart';
import '../models/scan_record.dart';
import 'fake_data.dart';

/// What recordScan() gives back (like ScanResultResponse in C#).
class ScanResult {
  final ScanRecord scan;
  final bool isNewItem; // true = first time anyone found this item
  const ScanResult(this.scan, this.isNewItem);
}

class MockRepository extends ChangeNotifier {
  // ---- Singleton: one shared repository for the whole app ----
  MockRepository._internal() {
    _seedSomeHistory();
  }
  static final MockRepository instance = MockRepository._internal();

  final _rng = Random();

  /// Every item that has a QR sticker (the "printed" list).
  final List<PropertyItem> allItems = FakeData.generateItems();

  /// The Scans table. Newest scans are added at the front.
  final List<ScanRecord> _scans = [];
  int _nextScanId = 1;

  AppUser get currentUser => FakeData.currentUser;

  // ------------------------------------------------------------------
  // Pretend camera: pick a random item and return its QR TEXT.
  // The scanner screen then parses that text, just like the real app
  // will parse the text that the camera package returns.
  // ------------------------------------------------------------------
  String simulateCameraRead() =>
      allItems[_rng.nextInt(allItems.length)].toQrText();

  /// The first scan of an item (null if no one has found it yet).
  ScanRecord? firstScanOf(String serialNo) {
    final matches = _scans.where((s) => s.item.serialNo == serialNo);
    return matches.isEmpty ? null : matches.last; // last = oldest
  }

  bool isFound(String serialNo) => firstScanOf(serialNo) != null;

  /// POST /api/scans  -  save a scan and mark the item as found.
  Future<ScanResult> recordScan(PropertyItem item, {AppUser? user}) async {
    // Fake network delay so the loading spinner is visible.
    await Future.delayed(const Duration(milliseconds: 600));

    final isNew = !isFound(item.serialNo);
    final (lat, lng) = FakeData.fakeGps(_rng);
    final scan = ScanRecord(
      id: _nextScanId++,
      user: user ?? currentUser,
      item: item,
      scannedAt: DateTime.now(),
      latitude: lat,
      longitude: lng,
      deviceInfo: 'Demo phone (web prototype)',
    );
    _scans.insert(0, scan);
    notifyListeners(); // tell listening screens to redraw
    return ScanResult(scan, isNew);
  }

  /// GET /api/scans/mine  -  only the current user's scans.
  List<ScanRecord> myScans() =>
      _scans.where((s) => s.user.id == currentUser.id).toList();

  /// Central log  -  every scan by everyone, newest first.
  List<ScanRecord> allScans() => List.unmodifiable(_scans);

  /// How many different items have been found at least once.
  int get foundCount => allItems.where((i) => isFound(i.serialNo)).length;

  // ------------------------------------------------------------------
  // Adds a few old scans by the other fake users, so the Central Log
  // isn't empty the first time you open it.
  // ------------------------------------------------------------------
  void _seedSomeHistory() {
    final rng = Random(7);
    final now = DateTime.now();
    for (var i = 0; i < 8; i++) {
      final (lat, lng) = FakeData.fakeGps(rng);
      _scans.add(ScanRecord(
        id: _nextScanId++,
        user: FakeData.otherUsers[i % FakeData.otherUsers.length],
        item: allItems[(i * 3) % allItems.length],
        // spread over the last few days, newest first
        scannedAt: now.subtract(Duration(hours: 3 + i * 9, minutes: i * 7)),
        latitude: lat,
        longitude: lng,
        deviceInfo: 'Android test phone',
      ));
    }
  }
}
