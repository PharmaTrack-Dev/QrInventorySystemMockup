// =====================================================================
// HistoryScreen  -  "My Scan History": only the logged-in user's scans.
// Real app: GET /api/scans/mine
// =====================================================================

import 'package:flutter/material.dart';

import '../data/mock_repository.dart';
import '../widgets/scan_tile.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = MockRepository.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('My Scan History')),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final scans = repo.myScans();
          if (scans.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'You have no scans yet.\nGo back and tap SCAN, then Save.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: scans.length,
            itemBuilder: (_, i) => ScanTile(scan: scans[i]),
          );
        },
      ),
    );
  }
}
