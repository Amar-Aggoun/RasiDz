import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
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
    final updateFolder = ref.watch(updateFolderPathProvider);
    final backupFolder = ref.watch(backupFolderPathProvider);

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
              icon: Icons.folder_special_outlined,
              title: 'Set Backup Folder',
              subtitle: backupFolder ?? 'Required for Auto-Backup',
              onTap: () => _pickBackupFolder(context, ref),
            ),
            _DrawerTile(
              icon: Icons.backup_outlined,
              title: 'Backup Now',
              subtitle: 'Save snapshot manually',
              onTap: () => _manualBackup(context, ref),
            ),
            _DrawerTile(
              icon: Icons.restore,
              title: 'Restore Data',
              subtitle: 'Load from backup JSON',
              onTap: () => _restoreData(context, ref),
            ),
            const Divider(color: AppTheme.darkBorder),
            _DrawerTile(
              icon: Icons.folder_open,
              title: 'Set Update Folder',
              subtitle: updateFolder.isEmpty ? 'Not set' : updateFolder,
              onTap: () => _pickUpdateFolder(context, ref),
            ),
            _DrawerTile(
              icon: Icons.system_update,
              title: 'Check for Updates',
              subtitle: 'Install local APK',
              onTap: () => _checkForUpdates(context, ref, updateFolder),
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

  Future<void> _pickBackupFolder(BuildContext context, WidgetRef ref) async {
    final String? directoryPath = await FilePicker.platform.getDirectoryPath();
    if (directoryPath != null) {
      await ref.read(backupFolderPathProvider.notifier).setFolder(directoryPath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup folder set to: $directoryPath\nAn initial backup was created automatically.')),
      );
    }
  }

  Future<void> _manualBackup(BuildContext context, WidgetRef ref) async {
    final folder = ref.read(backupFolderPathProvider);
    if (folder == null || folder.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set a backup folder first.')),
      );
      return;
    }
    try {
      final data = HiveService.exportAll();
      final file = File('$folder/RasiDz_Backup.json');
      await file.writeAsString(jsonEncode(data));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup saved successfully to ${file.path}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $e'), backgroundColor: AppTheme.accentCoral),
      );
    }
  }

  Future<void> _restoreData(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final data = jsonDecode(jsonString) as Map<String, dynamic>;
        
        await HiveService.importAll(data);
        
        // Refresh UI state
        ref.read(walletProvider.notifier).refresh();
        ref.read(projectsProvider.notifier).refresh();
        ref.read(debtsProvider.notifier).refresh();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data restored successfully!')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $e'), backgroundColor: AppTheme.accentCoral),
      );
    }
  }

  Future<void> _pickUpdateFolder(BuildContext context, WidgetRef ref) async {
    final String? directoryPath = await FilePicker.platform.getDirectoryPath();
    if (directoryPath != null) {
      ref.read(updateFolderPathProvider.notifier).setPath(directoryPath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update folder set to: $directoryPath')),
      );
    }
  }

  Future<void> _checkForUpdates(BuildContext context, WidgetRef ref, String folderPath) async {
    if (folderPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set the update folder first.')),
      );
      return;
    }

    try {
      final dir = Directory(folderPath);
      if (!await dir.exists()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Folder does not exist: $folderPath')),
        );
        return;
      }

      final files = dir.listSync();
      final apkFiles = files.where((f) => f.path.toLowerCase().endsWith('.apk')).toList();

      if (apkFiles.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No .apk files found in the update folder.')),
        );
        return;
      }

      // Sort by modified date descending (newest first)
      apkFiles.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      final latestApk = apkFiles.first;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Found update: ${latestApk.path.split(Platform.pathSeparator).last}')),
      );

      final result = await OpenFilex.open(latestApk.path);
      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open APK: ${result.message}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error checking for updates: $e')),
      );
    }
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
