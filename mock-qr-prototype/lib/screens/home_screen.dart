// =====================================================================
// HomeScreen  -  the first screen: who is logged in, quick stats, and
// the big SCAN button. Links to My Scan History and the Central Log.
// =====================================================================

import 'package:flutter/material.dart';

import '../data/mock_repository.dart';
import 'central_log_screen.dart';
import 'history_screen.dart';
import 'scanner_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = MockRepository.instance;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Inventory'),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      // ListenableBuilder redraws this part whenever the repository
      // calls notifyListeners() (e.g. after a scan is saved).
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---- Logged-in user ----
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text(repo.currentUser.initials)),
                title: Text('Hello, ${repo.currentUser.fullName}'),
                subtitle: Text('Role: ${repo.currentUser.role}  ·  mock login'),
              ),
            ),
            const SizedBox(height: 12),

            // ---- Stats ----
            Row(
              children: [
                _StatCard(
                  label: 'Items found',
                  value: '${repo.foundCount} / ${repo.allItems.length}',
                  icon: Icons.check_circle_outline,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  label: 'My scans',
                  value: '${repo.myScans().length}',
                  icon: Icons.history,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ---- The big Scan button ----
            Center(
              child: SizedBox(
                width: 200,
                height: 200,
                child: FilledButton(
                  style: FilledButton.styleFrom(shape: const CircleBorder()),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ScannerScreen()),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.qr_code_scanner, size: 72),
                      SizedBox(height: 8),
                      Text('SCAN', style: TextStyle(fontSize: 22, letterSpacing: 2)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // ---- Navigation to the two lists ----
            _NavTile(
              icon: Icons.person_search,
              title: 'My Scan History',
              subtitle: 'Items you scanned',
              screen: const HistoryScreen(),
            ),
            _NavTile(
              icon: Icons.list_alt,
              title: 'Central Log',
              subtitle: 'All scans: who, when and where',
              screen: const CentralLogScreen(),
            ),
            const SizedBox(height: 16),
            Text(
              'Prototype only: scanning picks a random item from fake data.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// "_" at the start = private to this file.
class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(value, style: t.headlineSmall),
              Text(label, style: t.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Widget screen;
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.screen,
  });

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => screen)),
        ),
      );
}
