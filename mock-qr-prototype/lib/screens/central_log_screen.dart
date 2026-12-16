// =====================================================================
// CentralLogScreen  -  every scan by every user: who, when and where.
// Has a search box and a filter for "only mine".
// =====================================================================

import 'package:flutter/material.dart';

import '../data/mock_repository.dart';
import '../widgets/scan_tile.dart';

class CentralLogScreen extends StatefulWidget {
  const CentralLogScreen({super.key});

  @override
  State<CentralLogScreen> createState() => _CentralLogScreenState();
}

class _CentralLogScreenState extends State<CentralLogScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final repo = MockRepository.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Central Log')),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          // Filter by search text (property no, serial, description,
          // location or user name). Case-insensitive.
          final q = _query.toLowerCase();
          final scans = repo.allScans().where((s) {
            if (q.isEmpty) return true;
            return [
              s.item.propertyNo,
              s.item.serialNo,
              s.item.description,
              s.item.location,
              s.user.fullName,
            ].any((field) => field.toLowerCase().contains(q));
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search property no, serial, user, location...',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text('${scans.length} scans'),
                    const Spacer(),
                    Text('${repo.foundCount} of ${repo.allItems.length} items found'),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: scans.length,
                  itemBuilder: (_, i) =>
                      ScanTile(scan: scans[i], showUser: true),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
