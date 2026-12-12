import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/features/dashboard/screens/app_shell.dart';
import 'package:finlog/features/dashboard/screens/home_screen.dart';
import 'package:finlog/features/dashboard/screens/splash_screen.dart';
import 'package:finlog/features/dashboard/screens/summary_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(const ProviderScope(child: FinLogApp()));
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

class FinLogApp extends StatefulWidget {
  const FinLogApp({
    super.key,
    this.showSplash = true,
    this.splashMinDuration = const Duration(milliseconds: 1100),
  });

  final bool showSplash;
  final Duration splashMinDuration;

  @override
  State<FinLogApp> createState() => _FinLogAppState();
}

class _FinLogAppState extends State<FinLogApp> {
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FinLog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
      builder: (context, child) {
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
      },
    );
  }
}
