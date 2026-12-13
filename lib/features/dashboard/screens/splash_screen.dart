import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/widgets/finlog_logo.dart';
import 'package:finlog/features/auth/providers/auth_providers.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';

/// Animated startup loading screen that seamlessly continues from the native
/// Android/iOS launch screen while warming up the local SQLite database.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.minDuration = const Duration(milliseconds: 1100),
    this.maxWaitDuration = const Duration(milliseconds: 2800),
  });

  final VoidCallback onFinished;
  final Duration minDuration;
  final Duration maxWaitDuration;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;

  Timer? _minTimer;
  Timer? _maxTimer;
  bool _minDurationElapsed = false;
  bool _dataReady = false;
  bool _didFinish = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );

    _logoScale = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.9, curve: Curves.easeOut),
      ),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();

    _minTimer = Timer(widget.minDuration, () {
      _minDurationElapsed = true;
      _tryFinish();
    });

    _maxTimer = Timer(widget.maxWaitDuration, () {
      _complete();
    });
  }

  void _tryFinish() {
    if (_minDurationElapsed && _dataReady) {
      _complete();
    }
  }

  void _complete() {
    if (_didFinish || !mounted) return;
    _didFinish = true;
    _minTimer?.cancel();
    _maxTimer?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _minTimer?.cancel();
    _maxTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCloud = ref.watch(supabaseInitializedProvider);
    final user = ref.watch(currentUserProvider);
    final awaitingAuth = isCloud && user == null;

    if (awaitingAuth) {
      if (!_dataReady) {
        _dataReady = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tryFinish();
        });
      }
    } else {
      final financeState = ref.watch(financeControllerProvider);
      if (!financeState.isLoading && !_dataReady) {
        _dataReady = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tryFinish();
        });
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: FinLogLogo.bgBottom,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        key: const Key('finlog_splash_screen'),
        backgroundColor: FinLogLogo.bgTop,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                FinLogLogo.bgTop,
                FinLogLogo.bgBottom,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _logoOpacity.value.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: FinLogLogo.walletTopRight.withValues(
                            alpha: 0.24,
                          ),
                          blurRadius: 36,
                          spreadRadius: 2,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const FinLogLogo(
                      size: 132,
                      showBackground: true,
                      borderRadius: 32,
                      markScale: 1.12,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _textOpacity,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      children: [
                        const Text(
                          'FinLog',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Catat keuangan sekilat chat',
                          style: TextStyle(
                            color: FinLogLogo.claspColor.withValues(alpha: 0.85),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 3),
                FadeTransition(
                  opacity: _textOpacity,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 36),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 136,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 3.5,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.12,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                FinLogLogo.arrowColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Menyiapkan dompetmu...',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.56),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
