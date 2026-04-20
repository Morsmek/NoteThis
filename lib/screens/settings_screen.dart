import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _showPasswordChange = false;
  bool _isLoading = false;

  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  String? _pwError;

  @override
  void dispose() {
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _handlePasswordChange() async {
    setState(() => _pwError = null);

    if (_newPwCtrl.text.length < 8) {
      setState(() => _pwError = 'New password must be at least 8 characters');
      return;
    }
    if (_newPwCtrl.text != _confirmPwCtrl.text) {
      setState(() => _pwError = 'Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);
    final auth = context.read<AuthProvider>();
    final success =
        await auth.changePassword(_currentPwCtrl.text, _newPwCtrl.text);
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Password changed successfully'),
        backgroundColor: AppColors.statusSuccess,
      ));
      setState(() {
        _showPasswordChange = false;
        _currentPwCtrl.clear();
        _newPwCtrl.clear();
        _confirmPwCtrl.clear();
      });
    } else {
      setState(() => _pwError = 'Current password is incorrect');
    }
  }

  Future<void> _handleClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.vaultSurface,
        title: const Text('Delete All Data?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
            'This will permanently delete all your notes, drawings, and attachments. This cannot be undone.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete Everything',
                  style: TextStyle(color: AppColors.statusDanger))),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    await context.read<AuthProvider>().clearAllData();
    if (mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.vaultBg,
      appBar: AppBar(
        backgroundColor: AppColors.vaultSurface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textSecondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Settings',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // === Security ===
            _SectionHeader(label: 'Security'),
            const SizedBox(height: 8),
            _Card(
              children: [
                _SettingsTile(
                  icon: Icons.key_outlined,
                  iconColor: AppColors.accentPrimary,
                  title: 'Change Password',
                  subtitle: 'Update your master password',
                  onTap: () =>
                      setState(() => _showPasswordChange = !_showPasswordChange),
                ),
                if (_showPasswordChange)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        const Divider(color: AppColors.vaultBorder),
                        const SizedBox(height: 8),
                        _PwField(ctrl: _currentPwCtrl, hint: 'Current password'),
                        const SizedBox(height: 8),
                        _PwField(ctrl: _newPwCtrl, hint: 'New password'),
                        const SizedBox(height: 8),
                        _PwField(
                            ctrl: _confirmPwCtrl, hint: 'Confirm new password'),
                        if (_pwError != null) ...[
                          const SizedBox(height: 8),
                          Text(_pwError!,
                              style: const TextStyle(
                                  color: AppColors.statusDanger, fontSize: 12)),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    setState(() => _showPasswordChange = false),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textSecondary,
                                  side: const BorderSide(
                                      color: AppColors.vaultBorder),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed:
                                    _isLoading ? null : _handlePasswordChange,
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation(
                                                Colors.white)))
                                    : const Text('Save'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // === About ===
            _SectionHeader(label: 'About'),
            const SizedBox(height: 8),
            _Card(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.accentPrimary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.shield_outlined,
                            size: 24, color: AppColors.accentPrimary),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SecureNotes',
                              style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600)),
                          Text('Version 1.0.0',
                              style: TextStyle(
                                  color: AppColors.textTertiary, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.vaultBorder, indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InfoRow(label: 'Algorithm', value: 'AES-256-CBC'),
                      const SizedBox(height: 6),
                      _InfoRow(label: 'Key Derivation', value: 'PBKDF2 (100k)'),
                      const SizedBox(height: 6),
                      _InfoRow(label: 'Storage', value: 'Hive (Local)'),
                      const SizedBox(height: 6),
                      _InfoRow(label: 'Auto-Lock', value: '5 minutes'),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // === Danger Zone ===
            _SectionHeader(label: 'Danger Zone', isDanger: true),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.vaultSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.statusDanger.withValues(alpha: 0.3)),
              ),
              child: _SettingsTile(
                icon: Icons.delete_forever_outlined,
                iconColor: AppColors.statusDanger,
                title: 'Clear All Data',
                subtitle: 'Permanently delete all notes and attachments',
                onTap: _handleClearAll,
                titleColor: AppColors.statusDanger,
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final bool isDanger;
  const _SectionHeader({required this.label, this.isDanger = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: isDanger ? AppColors.statusDanger : AppColors.textTertiary,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.vaultSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.vaultBorder),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? titleColor;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: titleColor ?? AppColors.textPrimary,
                          fontWeight: FontWeight.w500)),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppColors.textTertiary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _PwField extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  const _PwField({required this.ctrl, required this.hint});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      obscureText: true,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
      decoration: InputDecoration(hintText: hint),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textTertiary, fontSize: 12)),
        Text(value,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12)),
      ],
    );
  }
}
