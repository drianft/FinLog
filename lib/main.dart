import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:finlog/core/database/database_initializer.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/features/auth/providers/auth_providers.dart';
import 'package:finlog/features/auth/screens/auth_screen.dart';
import 'package:finlog/features/dashboard/screens/app_shell.dart';
import 'package:finlog/features/dashboard/screens/calendar_screen.dart';
import 'package:finlog/features/dashboard/screens/home_screen.dart';
import 'package:finlog/features/dashboard/screens/splash_screen.dart';
import 'package:finlog/features/dashboard/screens/summary_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initializeLocalDatabaseFactory();
  await initializeDateFormatting('id_ID');

  var supabaseInitialized = false;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.projectUrl,
        publishableKey: SupabaseConfig.anonKey.trim(),
      );
      supabaseInitialized = true;
    } catch (_) {
      supabaseInitialized = false;
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        supabaseInitializedProvider.overrideWithValue(supabaseInitialized),
      ],
      child: const FinLogApp(),
    ),
  );
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/summary',
                builder: (context, state) => const SummaryScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class FinLogApp extends ConsumerStatefulWidget {
  const FinLogApp({
    super.key,
    this.showSplash = true,
    this.splashMinDuration = const Duration(milliseconds: 1100),
  });

  final bool showSplash;
  final Duration splashMinDuration;

  @override
  ConsumerState<FinLogApp> createState() => _FinLogAppState();
}

class _FinLogAppState extends ConsumerState<FinLogApp> {
  late final GoRouter _router = createAppRouter();
  late bool _splashVisible = widget.showSplash;

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  void _handleSplashFinished() {
    if (!mounted || !_splashVisible) return;
    setState(() {
      _splashVisible = false;
    });
  }

  Widget _wrapWithSplash(Widget? child) {
    final content = child ?? const SizedBox.shrink();
    if (!widget.showSplash) {
      return content;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchOutCurve: Curves.easeOutCubic,
          child: _splashVisible
              ? SplashScreen(
                  key: const ValueKey('splash_overlay'),
                  minDuration: widget.splashMinDuration,
                  onFinished: _handleSplashFinished,
                )
              : const SizedBox.shrink(key: ValueKey('splash_done')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCloud = ref.watch(supabaseInitializedProvider);
    final user = ref.watch(currentUserProvider);

    if (isCloud && user == null) {
      return MaterialApp(
        title: 'FinLog',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AuthScreen(),
        builder: (context, child) => _wrapWithSplash(child),
      );
    }

    return MaterialApp.router(
      title: 'FinLog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
      builder: (context, child) => _wrapWithSplash(child),
    );
  }
}
