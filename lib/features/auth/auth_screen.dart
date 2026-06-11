import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';

class AuthService {
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> isDeviceSecure() async {
    return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
  }

  static Future<bool> authenticate(BuildContext context) async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Authenticate to access RasiDz',
        options: const AuthenticationOptions(
          biometricOnly: false,
          useErrorDialogs: true,
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    }
  }
}

class AuthScreen extends ConsumerStatefulWidget {
  final Widget child;
  const AuthScreen({super.key, required this.child});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> with SingleTickerProviderStateMixin {
  bool _authenticated = false;
  bool _loading = true;
  bool _usePIN = false;
  String _enteredPIN = '';
  String _savedPIN = '';
  bool _isSettingPIN = false;
  String _confirmPIN = '';
  bool _pinStep2 = false;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 24)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController);
    _initAuth();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _initAuth() async {
    final prefs = await SharedPreferences.getInstance();
    _savedPIN = prefs.getString('app_pin') ?? '';

    if (_savedPIN.isEmpty) {
      // Force PIN setup on very first launch as a fallback
      setState(() {
        _usePIN = true;
        _isSettingPIN = true;
        _loading = false;
      });
      return;
    }

    // On subsequent launches, try biometric first
    final didAuth = await AuthService.authenticate(context);
    if (didAuth) {
      setState(() { _authenticated = true; _loading = false; });
    } else {
      setState(() { _usePIN = true; _loading = false; });
    }
  }

  void _onPINDigit(String digit) {
    if (_enteredPIN.length >= 6) return;
    setState(() => _enteredPIN += digit);

    if (_enteredPIN.length == 6) {
      _verifyPIN();
    }
  }

  void _deletePINDigit() {
    if (_enteredPIN.isEmpty) return;
    setState(() => _enteredPIN = _enteredPIN.substring(0, _enteredPIN.length - 1));
  }

  Future<void> _verifyPIN() async {
    if (_isSettingPIN) {
      if (!_pinStep2) {
        setState(() {
          _confirmPIN = _enteredPIN;
          _enteredPIN = '';
          _pinStep2 = true;
        });
      } else {
        if (_enteredPIN == _confirmPIN) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('app_pin', _enteredPIN);
          setState(() { _authenticated = true; });
        } else {
          _shakeController.forward(from: 0);
          setState(() {
            _enteredPIN = '';
            _pinStep2 = false;
            _confirmPIN = '';
          });
        }
      }
    } else {
      if (_enteredPIN == _savedPIN) {
        setState(() { _authenticated = true; });
      } else {
        _shakeController.forward(from: 0);
        await Future.delayed(const Duration(milliseconds: 300));
        setState(() => _enteredPIN = '');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.darkBackground,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
      );
    }

    if (_authenticated) return widget.child;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.darkBackground : AppTheme.lightBackground;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryGreen, AppTheme.accentBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.account_balance_wallet, size: 40, color: Colors.black),
              ),
              const SizedBox(height: 24),
              Text(
                'رصيدي زاد',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontFamily: 'Cairo',
                  foreground: Paint()
                    ..shader = const LinearGradient(
                      colors: [AppTheme.primaryGreen, AppTheme.accentBlue],
                    ).createShader(const Rect.fromLTWH(0, 0, 200, 70)),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _isSettingPIN
                    ? (_pinStep2 ? 'Confirm your PIN' : 'Create a 6-digit PIN')
                    : 'Enter your PIN to continue',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white54),
              ),
              const SizedBox(height: 48),
              AnimatedBuilder(
                animation: _shakeAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(_shakeAnimation.value * ((_shakeController.value * 2).floor().isEven ? 1 : -1), 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (i) {
                    final filled = i < _enteredPIN.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? AppTheme.primaryGreen : Colors.transparent,
                        border: Border.all(
                          color: filled ? AppTheme.primaryGreen : Colors.white30,
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 48),
              // PIN Keypad
              ..._buildKeypad(),
              if (!_isSettingPIN) ...[
                const SizedBox(height: 24),
                TextButton.icon(
                  onPressed: () async {
                    final didAuth = await AuthService.authenticate(context);
                    if (didAuth) setState(() => _authenticated = true);
                  },
                  icon: const Icon(Icons.fingerprint, color: AppTheme.primaryGreen),
                  label: const Text('Use biometrics', style: TextStyle(color: AppTheme.primaryGreen)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildKeypad() {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];

    return keys.map((row) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: row.map((key) {
            if (key.isEmpty) return const SizedBox(width: 80, height: 70);
            return GestureDetector(
              onTap: () {
                if (key == '⌫') {
                  _deletePINDigit();
                } else {
                  _onPINDigit(key);
                }
              },
              child: Container(
                width: 80,
                height: 70,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.darkBorder),
                ),
                child: Center(
                  child: key == '⌫'
                      ? const Icon(Icons.backspace_outlined, color: Colors.white70)
                      : Text(
                          key,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24),
                        ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }).toList();
  }
}
