import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../theme/app_theme.dart';
import 'password_setup_screen.dart';
import 'password_login_screen.dart';
import 'home_screen.dart';

class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(builder: (ctx, auth, _) {
      switch (auth.status) {
        case AuthStatus.loading:
          return const _SplashScreen();
        case AuthStatus.uninitialized:
          return const PasswordSetupScreen();
        case AuthStatus.locked:
          return const PasswordLoginScreen();
        case AuthStatus.unlocked:
          return const HomeScreen();
      }
    });
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.vaultBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 64, color: AppColors.accentPrimary),
            SizedBox(height: 16),
            CircularProgressIndicator(color: AppColors.accentPrimary),
          ],
        ),
      ),
    );
  }
}
