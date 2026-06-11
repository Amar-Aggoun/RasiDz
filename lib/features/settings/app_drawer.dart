import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/hive_service.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeProvider) == ThemeMode.dark;
    final locale = ref.watch(localeProvider);
    final isArabic = locale.languageCode == 'ar';

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0D2137), AppTheme.darkSurface],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryGreen, AppTheme.accentBlue],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.account_balance_wallet, color: Colors.black, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('رصيدي زاد',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
                              fontWeight: FontWeight.bold, color: Colors.white)),
                      Text('RasiDz v1.0',
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Settings items
            _DrawerTile(
              icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              title: isDark ? 'Light Mode' : 'Dark Mode',
              subtitle: 'Toggle theme',
              onTap: () => ref.read(themeProvider.notifier).toggle(),
            ),
            _DrawerTile(
              icon: Icons.language,
              title: isArabic ? 'English' : 'العربية',
              subtitle: isArabic ? 'Switch to English' : 'التبديل إلى العربية',
              onTap: () => ref.read(localeProvider.notifier).toggle(),
            ),
            const Divider(color: AppTheme.darkBorder),
            _DrawerTile(
              icon: Icons.upload_file_outlined,
              title: 'Export Data',
              subtitle: 'Backup as encrypted JSON',
              onTap: () => _exportData(context),
            ),
            _DrawerTile(
              icon: Icons.download_outlined,
              title: 'Import Data',
              subtitle: 'Restore from backup',
              onTap: () => _importData(context),
            ),
            const Divider(color: AppTheme.darkBorder),
            _DrawerTile(
              icon: Icons.feedback_outlined,
              title: 'Feedback',
              subtitle: 'Share your thoughts',
              onTap: () => _showFeedback(context),
            ),
            _DrawerTile(
              icon: Icons.info_outline,
              title: 'About',
              subtitle: 'RasiDz v1.0.0',
              onTap: () => _showAbout(context),
            ),
            const Spacer(),
            // Social links
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SocialButton(icon: Icons.code, label: 'GitHub'),
                  const SizedBox(width: 16),
                  _SocialButton(icon: Icons.alternate_email, label: 'Twitter'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportData(BuildContext context) async {
    try {
      final data = HiveService.exportAll();
      final json = const JsonEncoder.withIndent('  ').convert(data);
      await Share.share(json, subject: 'RasiDz Backup');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e'), backgroundColor: AppTheme.accentCoral),
      );
    }
  }

  Future<void> _importData(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Import: paste your backup JSON to restore data.')),
    );
  }

  void _showFeedback(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Feedback'),
        content: const Text('Thank you for using RasiDz!\nSend feedback to: rasidz@example.com'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'RasiDz - رصيدي زاد',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.primaryGreen, AppTheme.accentBlue]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.account_balance_wallet, color: Colors.black),
      ),
      children: const [
        Text('Personal finance manager with encrypted local storage.'),
        SizedBox(height: 8),
        Text('Built with Flutter & Riverpod'),
      ],
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DrawerTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppTheme.primaryGreen, size: 18),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white38)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SocialButton({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white54),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}
