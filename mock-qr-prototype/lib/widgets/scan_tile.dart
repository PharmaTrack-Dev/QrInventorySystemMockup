// =====================================================================
// ScanTile  -  one row in the history / central log lists.
// Reused by both screens so they look the same.
// =====================================================================

import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../screens/item_detail_screen.dart';
import 'format.dart';

class ScanTile extends StatelessWidget {
  final ScanRecord scan;
  final bool showUser; // the Central Log shows WHO scanned; history doesn't

  const ScanTile({super.key, required this.scan, this.showUser = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          child: showUser
              ? Text(scan.user.initials)
              : const Icon(Icons.inventory_2_outlined),
        ),
        title: Text('${scan.item.description}  ·  ${scan.item.propertyNo}'),
        subtitle: Text([
          if (showUser) 'By ${scan.user.fullName}',
          formatDateTime(scan.scannedAt),
          '${scan.item.location}  ·  GPS ${scan.gpsText}',
        ].join('\n')),
        isThreeLine: true,
        trailing: Text(timeAgo(scan.scannedAt),
            style: Theme.of(context).textTheme.labelSmall),
        // Tap a row to open the item card again (read-only).
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ItemDetailScreen(item: scan.item, readOnly: true),
          ),
        ),
      ),
    );
  }
}
