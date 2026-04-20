import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/encryption_service.dart';
import '../theme/app_theme.dart';

class PasswordSetupScreen extends StatefulWidget {
  const PasswordSetupScreen({super.key});

  @override
  State<PasswordSetupScreen> createState() => _PasswordSetupScreenState();
}

class _PasswordSetupScreenState extends State<PasswordSetupScreen> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showPassword = false;
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _strength;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _onPasswordChanged(String val) {
    setState(() {
      _strength = EncryptionService.checkPasswordStrength(val);
      _error = null;
    });
  }

  Future<void> _setup() async {
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;

    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'Passwords do not match');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final auth = context.read<AuthProvider>();
    final success = await auth.setupPassword(password);
    if (!success && mounted) {
      setState(() {
        _isLoading = false;
        _error = 'Setup failed. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = _strength;
    return Scaffold(
      backgroundColor: AppColors.vaultBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              // Icon + Title
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.accentPrimary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.shield_outlined,
                          size: 40, color: AppColors.accentPrimary),
                    ),
                    const SizedBox(height: 20),
                    const Text('Secure Notes',
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    const Text('Create a master password to encrypt your notes',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Password field
              const Text('Master Password',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordCtrl,
                obscureText: !_showPassword,
                onChanged: _onPasswordChanged,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Enter password',
                  suffixIcon: IconButton(
                    icon: Icon(
                        _showPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: AppColors.textTertiary),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),

              // Strength indicator
              if (strength != null && _passwordCtrl.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                _StrengthIndicator(strength: strength),
              ],

              const SizedBox(height: 16),

              // Confirm password
              const Text('Confirm Password',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmCtrl,
                obscureText: !_showPassword,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration:
                    const InputDecoration(hintText: 'Confirm password'),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(
                        color: AppColors.statusDanger, fontSize: 13)),
              ],

              const SizedBox(height: 32),

              // Setup button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _setup,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white)))
                      : const Text('Create Vault',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),

              const SizedBox(height: 24),

              // Security info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.vaultSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.vaultBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.lock_outline,
                          size: 16, color: AppColors.accentPrimary),
                      const SizedBox(width: 8),
                      const Text('End-to-End Encrypted',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                    ]),
                    const SizedBox(height: 8),
                    const Text(
                        'Your notes are encrypted with AES-256. '
                        'If you forget your password, data cannot be recovered.',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textTertiary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StrengthIndicator extends StatelessWidget {
  final Map<String, dynamic> strength;
  const _StrengthIndicator({required this.strength});

  @override
  Widget build(BuildContext context) {
    final label = strength['label'] as String;
    final score = (strength['score'] as int).clamp(0, 10);
    final feedback = strength['feedback'] as List<String>;

    Color color;
    if (label == 'weak') {
      color = AppColors.statusDanger;
    } else if (label == 'medium') {
      color = AppColors.statusWarning;
    } else {
      color = AppColors.statusSuccess;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score / 10.0,
                backgroundColor: AppColors.vaultElevated,
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(label.toUpperCase(),
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                  letterSpacing: 0.5)),
        ]),
        if (feedback.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(feedback.first,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textTertiary)),
        ],
      ],
    );
  }
}
