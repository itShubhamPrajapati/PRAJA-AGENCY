import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_storage_service.dart';
import '../services/biometric_service.dart';
import '../main.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> with WidgetsBindingObserver {
  String _currentPin = '';
  final int _pinLength = 4;
  bool _isBiometricEnabled = false;
  bool _isAuthenticating = false;
  
  // Brute-force protection
  int _failedAttempts = 0;
  static const int _maxAttempts = 5;
  bool _isLockedOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkBiometric();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Lock app when going to background
      if (_currentPin.isNotEmpty) {
        setState(() => _currentPin = '');
      }
    }
  }

  Future<void> _checkBiometric() async {
    final enabled = await AuthStorageService().isBiometricEnabled();
    if (mounted) {
      setState(() {
        _isBiometricEnabled = enabled;
      });
    }

    if (enabled) {
      _triggerBiometric();
    }
  }

  Future<void> _triggerBiometric() async {
    if (_isAuthenticating) return;
    
    setState(() => _isAuthenticating = true);
    
    final success = await BiometricService().authenticateUser();
    
    if (mounted) {
      setState(() => _isAuthenticating = false);
      if (success) {
        _unlockApp();
      }
    }
  }

  void _onDigitPress(String digit) {
    if (_isLockedOut) {
      _showLockoutMessage();
      return;
    }
    if (_currentPin.length < _pinLength) {
      setState(() {
        _currentPin += digit;
      });

      if (_currentPin.length == _pinLength) {
        _verifyPin();
      }
    }
  }

  void _onDeletePress() {
    if (_currentPin.isNotEmpty) {
      setState(() {
        _currentPin = _currentPin.substring(0, _currentPin.length - 1);
      });
    }
  }

  Future<void> _verifyPin() async {
    if (_isLockedOut) {
      _showLockoutMessage();
      return;
    }
    
    final storedPin = await AuthStorageService().getPin();
    
    if (_currentPin == storedPin) {
      _failedAttempts = 0; // Reset counter on success
      _unlockApp();
    } else {
      _failedAttempts++;
      HapticFeedback.heavyImpact();
      
      if (_failedAttempts >= _maxAttempts) {
        _isLockedOut = true;
        _showLockoutMessage();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Incorrect PIN. ${_maxAttempts - _failedAttempts} attempts remaining'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        setState(() {
          _currentPin = '';
        });
      }
    }
  }

  void _showLockoutMessage() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Too many failed attempts. Locked for 2 minutes.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Clear PIN and auto-enable after timeout
      Future.delayed(const Duration(minutes: 2), () {
        if (mounted) {
          setState(() {
            _isLockedOut = false;
            _failedAttempts = 0;
            _currentPin = '';
          });
        }
      });
    }
    setState(() => _currentPin = '');
  }

  void _unlockApp() {
    // Navigate directly to MainScreen instead of named route
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const MainScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D253F),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const Icon(Icons.lock_outline, size: 70, color: Colors.white70),
            const SizedBox(height: 24),
            const Text(
              'Enter PIN',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 48),
            // PIN Dots Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pinLength, (index) {
                final isFilled = index < _currentPin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54, width: 2),
                    color: isFilled ? Colors.white : Colors.transparent,
                  ),
                );
              }),
            ),
            const Spacer(),
            // Numpad Area
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                childAspectRatio: 1.2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (int i = 1; i <= 9; i++) _buildKeyPadButton(i.toString()),
                  _buildBiometricButton(),
                  _buildKeyPadButton('0'),
                  _buildDeleteButton(),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyPadButton(String text) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onDigitPress(text),
        borderRadius: BorderRadius.circular(50),
        splashColor: const Color(0xFF4CAF50).withOpacity(0.3),
        highlightColor: Colors.white10,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.05),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBiometricButton() {
    return Material(
      color: Colors.transparent,
      child: _isBiometricEnabled
          ? InkWell(
              onTap: _triggerBiometric,
              borderRadius: BorderRadius.circular(50),
              child: const Icon(
                Icons.fingerprint,
                color: Colors.white70,
                size: 36,
              ),
            )
          : const SizedBox(),
    );
  }

  Widget _buildDeleteButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _onDeletePress,
        borderRadius: BorderRadius.circular(50),
        child: const Icon(
          Icons.backspace_outlined,
          color: Colors.white70,
          size: 28,
        ),
      ),
    );
  }
}
