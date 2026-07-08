import 'dart:io';
import 'package:flutter/material.dart' hide ThemeMode;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import '../services/auth_storage_service.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../services/security_service.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _biometricEnabled = false;
  bool _appLockEnabled = false;
  bool _masterNotifications = true;
  bool _paymentReminder = true;
  final LocalAuthentication _localAuth = LocalAuthentication();
  String _cachedUserName = 'Loading...';
  String _cachedUserEmail = '';

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadCachedProfile();
  }

  Future<void> _loadCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _cachedUserName = prefs.getString('userName') ?? 'Agency Admin';
      _cachedUserEmail = prefs.getString('userEmail') ?? '';
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
      _appLockEnabled = prefs.getBool('app_lock_enabled') ?? false;
      _masterNotifications = prefs.getBool('master_notifications') ?? true;
      _paymentReminder = prefs.getBool('payment_reminder') ?? true;
    });
  }

  Future<void> _saveBiometric(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', value);
    setState(() {
      _biometricEnabled = value;
    });
  }

  Future<void> _saveAppLock(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_lock_enabled', value);
    setState(() {
      _appLockEnabled = value;
    });
  }

  Future<void> _saveMasterNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('master_notifications', value);
    setState(() {
      _masterNotifications = value;
    });
  }

  Future<void> _savePaymentReminder(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('payment_reminder', value);
    setState(() {
      _paymentReminder = value;
    });
  }

  Future<bool> _checkBiometrics() async {
    try {
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheckBiometrics && isDeviceSupported;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _authenticateWithBiometrics() async {
    try {
      final canAuth = await _localAuth.authenticate(
        localizedReason: 'Authenticate to enable biometric unlock',
      );
      return canAuth;
    } catch (e) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121218),
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          _buildSectionHeader('ACCOUNT'),
          _buildGroupedCard(_buildAccountSection()),
          const SizedBox(height: 24),
          _buildSectionHeader('SECURITY'),
          _buildGroupedCard(_buildSecuritySection()),
          const SizedBox(height: 24),
          _buildSectionHeader('NOTIFICATIONS'),
          _buildGroupedCard(_buildNotificationsSection()),
          const SizedBox(height: 24),
          _buildSectionHeader('DATA MANAGEMENT'),
          _buildGroupedCard(_buildDataSection()),
          const SizedBox(height: 32),
          _buildLogoutButton(),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        onTap: _handleLogout,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFF3B30).withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFF3B30).withOpacity(0.3), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout, color: Color(0xFFFF3B30), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Logout',
                style: TextStyle(
                  color: Color(0xFFFF3B30),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF8E8E93),
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildGroupedCard(Widget content) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2C2C2E), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: content,
      ),
    );
  }

  Widget _buildAccountSection() {
    final initials = _cachedUserName.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase();
    
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E).withOpacity(0.8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF2C2C2E), width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5856D6), Color(0xFF007AFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _cachedUserName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _cachedUserEmail,
                      style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF5856D6).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF5856D6), width: 1),
                ),
                child: const Text(
                  'Admin',
                  style: TextStyle(
                    color: Color(0xFF5856D6),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleLogout() async {
    try {
      showDialog(
        context: context, 
        barrierDismissible: false, 
        builder: (_) => const Center(child: CircularProgressIndicator())
      );

      await FirebaseAuth.instance.signOut();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear(); 
      await DatabaseService().clearAllLocalData(); 

      if (!context.mounted) return;
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $e'), backgroundColor: Colors.redAccent)
      );
    }
  }

  Widget _buildProfileTile({
    required IconData icon,
    required Color iconBackgroundColor,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFF4F4F5),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFA1A1AA),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutTile({
    required IconData icon,
    required Color iconBackgroundColor,
    required String title,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showLogoutDialog(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFFF3B30),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Logout',
          style: TextStyle(color: Color(0xFFF4F4F5)),
        ),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Color(0xFFA1A1AA)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF8E8E93)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              print('Firebase Sign Out Triggered');
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Widget _buildSecuritySection() {
    return Column(
      children: [
        _buildSwitchTile(
          icon: Icons.fingerprint,
          iconBackgroundColor: const Color(0xFF4F46E5),
          title: 'Biometric Unlock',
          subtitle: 'Use Face/Fingerprint to unlock',
          value: _biometricEnabled,
          onChanged: (value) async {
            if (value) {
              final securityService = SecurityService();
              final hasBiometrics = await securityService.canCheckBiometrics();
              if (!hasBiometrics) {
                _showSnackBar('Biometrics not available on this device', Colors.red);
                return;
              }
              final authenticated = await securityService.authenticate();
              if (authenticated) {
                await securityService.setBiometricEnabled(true);
                setState(() => _biometricEnabled = true);
                _showSnackBar('Biometric unlock enabled', const Color(0xFF10B981));
              } else {
                setState(() => _biometricEnabled = false);
                _showSnackBar('Authentication failed', Colors.red);
              }
            } else {
              final securityService = SecurityService();
              await securityService.setBiometricEnabled(false);
              setState(() => _biometricEnabled = false);
            }
          },
        ),
        _buildDivider(),
        _buildSwitchTile(
          icon: Icons.pin,
          iconBackgroundColor: const Color(0xFF4F46E5),
          title: 'App Lock (PIN)',
          subtitle: 'Require PIN to open app',
          value: _appLockEnabled,
          onChanged: (value) async {
            if (value) {
              _showSetPinBottomSheet();
            } else {
              final securityService = SecurityService();
              await securityService.setAppLockEnabled(false);
              setState(() => _appLockEnabled = false);
            }
          },
        ),
      ],
    );
  }

  Widget _buildNotificationsSection() {
    return Column(
      children: [
        _buildSwitchTile(
          icon: Icons.notifications,
          iconBackgroundColor: const Color(0xFFF97316),
          title: 'Master Notifications',
          subtitle: 'Enable all notifications',
          value: _masterNotifications,
          onChanged: (value) async {
            await _saveMasterNotifications(value);
          },
        ),
        _buildDivider(),
        _buildSwitchTile(
          icon: Icons.payment,
          iconBackgroundColor: const Color(0xFFF97316),
          title: 'Payment Reminder',
          subtitle: 'Remind about pending payments',
          value: _paymentReminder,
          onChanged: (value) async {
            await _savePaymentReminder(value);
          },
        ),
      ],
    );
  }

  Widget _buildDataSection() {
    return Column(
      children: [
        _buildActionTile(
          icon: Icons.upload_file,
          iconBackgroundColor: const Color(0xFF10B981),
          title: 'Export Backup',
          subtitle: 'Save data to file',
          onTap: _exportBackup,
        ),
        _buildDivider(),
        _buildActionTile(
          icon: Icons.download,
          iconBackgroundColor: const Color(0xFF10B981),
          title: 'Import Backup',
          subtitle: 'Restore from backup file',
          onTap: _importBackup,
        ),
      ],
    );
  }

  Future<void> _exportBackup() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final hiveDir = Directory('${directory.path}/.hive');
      
      if (!await hiveDir.exists()) {
        _showSnackBar('No Hive data found', Colors.red);
        return;
      }

      final backupDir = Directory('${directory.path}/backups');
      
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final List<String> hiveFiles = [];
      
      if (await hiveDir.exists()) {
        final entities = hiveDir.listSync();
        for (int i = 0; i < entities.length; i++) {
          final entity = entities[i];
          if (entity is File && entity.path.endsWith('.hive')) {
            hiveFiles.add(entity.path);
          }
        }
      }

      if (hiveFiles.isEmpty) {
        _showSnackBar('No Hive data files found', Colors.red);
        return;
      }

      for (final hiveFile in hiveFiles) {
        final fileName = hiveFile.split(Platform.pathSeparator).last;
        await File(hiveFile).copy('${backupDir.path}/$fileName');
      }

      // ignore: deprecated_member_use
      await Share.shareXFiles(
        hiveFiles.map((f) => XFile(f)).toList(),
        text: 'Ticket Manager Backup',
      );

      if (mounted) {
        _showSnackBar('Backup exported to Downloads', const Color(0xFF10B981));
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Export failed: $e', Colors.red);
      }
    }
  }

  Future<void> _importBackup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Import Backup',
          style: TextStyle(color: Color(0xFF0F172A)),
        ),
        content: const Text(
          'This will replace all existing data. The app will need to restart. Continue?',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/backups');
      
      if (!await backupDir.exists()) {
        _showSnackBar('No backup folder found', Colors.red);
        return;
      }

      final files = await backupDir.list().toList();
      if (files.isEmpty) {
        _showSnackBar('No backup files found', Colors.red);
        return;
      }

      final hiveDir = Directory('${directory.path}/.hive');
      if (!await hiveDir.exists()) {
        await hiveDir.create(recursive: true);
      }

      for (final entity in files) {
        if (entity is File && entity.path.endsWith('.hive')) {
          final fileName = entity.path.split(Platform.pathSeparator).last;
          await entity.copy('${hiveDir.path}/$fileName');
        }
      }

      if (mounted) {
        _showSnackBar('Backup imported. Restart the app to apply.', const Color(0xFF10B981));
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Import failed: $e', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconBackgroundColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFF4F4F5),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFA1A1AA),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF10B981),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      indent: 66,
      color: Color(0xFF2C2C2E),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconBackgroundColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackgroundColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFFF4F4F5),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFFA1A1AA),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF8E8E93)),
          ],
        ),
      ),
    );
  }

  void _showSetPinBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PIN Setup Coming Soon',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'App lock with PIN will be available in a future update.',
              style: TextStyle(color: Color(0xFFA1A1AA)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}