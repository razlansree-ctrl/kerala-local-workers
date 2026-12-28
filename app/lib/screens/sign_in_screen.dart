import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.languageCode});

  final String languageCode;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final AuthService _auth = AuthService();
  String? _busyLabel;
  String? _error;

  Future<void> _signIn(String action) async {
    if (_busyLabel != null) return;
    setState(() {
      _busyLabel = action;
      _error = null;
    });
    try {
      await _auth.signInWithGoogle();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busyLabel = null);
      }
    }
  }

  void _explore(String code) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t(code, 'signInHint'))));
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/login_hero.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0E3F42), Color(0xFF1B6668), Color(0xFF2C8A8D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xCC0E3F42), Color(0x880E3F42), Color(0x000E3F42)],
                stops: [0.0, 0.45, 0.75],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 54),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(Icons.home_repair_service_rounded, color: AppColors.neon, size: 46),
                    const SizedBox(width: 8),
                    Text(
                      'KLW',
                      style: TextStyle(
                        color: AppColors.neon,
                        fontSize: 50,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        height: 1,
                        shadows: [
                          Shadow(color: AppColors.ink.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 4)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(
                    t(code, 'tagline'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      height: 1.3,
                      shadows: [
                        Shadow(color: AppColors.ink.withValues(alpha: 0.5), blurRadius: 10, offset: const Offset(0, 2)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kerala Local Workers',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const Spacer(),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(22, 22, 22, bottomInset + 18),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                    boxShadow: [
                      BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -6)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.neon,
                            foregroundColor: AppColors.ink,
                            disabledBackgroundColor: AppColors.neon.withValues(alpha: 0.55),
                            disabledForegroundColor: AppColors.ink,
                            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _busyLabel == null ? () => _signIn('register') : null,
                          child: _busyLabel == 'register'
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink),
                                )
                              : Text(t(code, 'register')),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.ink,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF8A9693),
                            disabledForegroundColor: Colors.white,
                            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _busyLabel == null ? () => _signIn('login') : null,
                          child: _busyLabel == 'login'
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                                )
                              : Text(t(code, 'login')),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: _busyLabel == null ? () => _explore(code) : null,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textMuted,
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          child: Text(t(code, 'exploreBeforeRegister')),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: AppColors.danger, fontSize: 13.5),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              t(code, 'signInHint'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
