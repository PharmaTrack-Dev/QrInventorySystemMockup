// =====================================================================
// ItemDetailScreen  -  the card shown after a scan.
//
// Shows the item's fields and whether it was already found. The
// "Save / Mark as Found" button calls the repository, which in the real
// app will be POST /api/scans.
// =====================================================================

import 'package:flutter/material.dart';

import '../data/mock_repository.dart';
import '../models/property_item.dart';
import '../widgets/format.dart';
import 'scanner_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final PropertyItem item;
  final String? rawQrText; // shown in a small "QR text" box, if given
  final bool readOnly; // true when opened from a list (no Save button)

  const ItemDetailScreen({
    super.key,
    required this.item,
    this.rawQrText,
    this.readOnly = false,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final _repo = MockRepository.instance;
  bool _saving = false;
  bool _saved = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await _repo.recordScan(widget.item);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });
    // A SnackBar is the small message at the bottom of the screen.
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result.isNewItem
          ? 'Saved! ${widget.item.propertyNo} marked as FOUND.'
          : 'Saved! Scan added (item was already found).'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    // Was this item found before? (looked up BEFORE we save)
    final first = _repo.firstScanOf(item.serialNo);
    final found = first != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Item details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- Status banner ----
          Card(
            color: found ? scheme.secondaryContainer : scheme.tertiaryContainer,
            child: ListTile(
              leading: Icon(found ? Icons.verified : Icons.fiber_new),
              title: Text(found ? 'FOUND' : 'NOT YET FOUND'),
              subtitle: Text(found
                  ? 'First found by ${first.user.fullName}\n'
                      '${formatDateTime(first.scannedAt)}'
                  : 'No one has scanned this item yet.'),
            ),
          ),
          const SizedBox(height: 8),

          // ---- The item card ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.inventory_2, color: scheme.primary, size: 32),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item.description, style: t.titleLarge)),
                  ]),
                  const Divider(height: 24),
                  // One row per field, using the record list from the model.
                  for (final (label, value) in item.displayFields)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 120,
                            child: Text(label,
                                style: t.bodyMedium
                                    ?.copyWith(color: scheme.outline)),
                          ),
                          Expanded(
                            child: Text(value.isEmpty ? '-' : value,
                                style: t.bodyLarge
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ---- Raw QR text (helps us see what the parser received) ----
          if (widget.rawQrText != null)
            ExpansionTile(
              title: const Text('Raw QR text'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(widget.rawQrText!,
                      style: const TextStyle(fontFamily: 'monospace')),
                ),
              ],
            ),
          const SizedBox(height: 16),

          // ---- Actions ----
          if (!widget.readOnly) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              // null onPressed = button is disabled
              onPressed: (_saving || _saved) ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_saved ? Icons.check : Icons.save),
              label: Text(_saved ? 'Saved' : 'Save / Mark as Found'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ScannerScreen()),
              ),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan another'),
            ),
          ],
        ],
      ),
    );
  }
}
