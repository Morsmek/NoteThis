import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/auth_provider.dart';
import 'services/notes_provider.dart';
import 'screens/root_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final auth = AuthProvider();
  await auth.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => NotesProvider()),
      ],
      child: const SecureNotesApp(),
    ),
  );
}

class SecureNotesApp extends StatelessWidget {
  const SecureNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SecureNotes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const _AppRoot(),
    );
  }
}

/// Sits INSIDE MaterialApp so Navigator.push works without getting wiped.
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  DateTime _lastActivityPing = DateTime.fromMillisecondsSinceEpoch(0);

  void _onUserActivity(AuthProvider auth) {
    if (auth.status != AuthStatus.unlocked) return;
    final now = DateTime.now();
    // Throttle: a fling generates hundreds of pointer events; refreshing the
    // auto-lock timer every 15s of activity is enough.
    if (now.difference(_lastActivityPing).inSeconds < 15) return;
    _lastActivityPing = now;
    auth.updateActivity();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // React to auth state changes without rebuilding MaterialApp
    if (auth.status == AuthStatus.unlocked && auth.encryptionKey != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final np = context.read<NotesProvider>();
        if (np.notes.isEmpty && !np.isLoading) {
          np.loadNotes(auth.encryptionKey!);
        }
      });
    } else if (auth.status == AuthStatus.locked ||
        auth.status == AuthStatus.uninitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<NotesProvider>().clear();
      });
    }

    // Listen for touch/scroll activity so auto-lock behaves as an *idle*
    // timeout (as advertised in Settings) instead of locking 5 minutes after
    // unlock while the user is actively working.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onUserActivity(auth),
      onPointerSignal: (_) => _onUserActivity(auth),
      child: const RootScreen(),
    );
  }
}
