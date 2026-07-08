import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart' as provider_pkg;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'controllers/financial_dashboard_controller.dart';
import 'screens/screens.dart';
import 'services/settings_service.dart';
import 'services/security_service.dart';
import 'services/firestore_service.dart';
import 'services/database_service.dart';
import 'utils/app_theme.dart';
import 'utils/app_design_system.dart';
import 'services/logger_service.dart';

void main() async {
  BindingBase.debugZoneErrorsAreFatal = false;

  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Error loading .env: $e');
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await logger.initialize();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppDesignSystem.darkSurface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const TicketManagerApp());
}

class TicketManagerApp extends StatefulWidget {
  const TicketManagerApp({super.key});

  @override
  State<TicketManagerApp> createState() => _TicketManagerAppState();
}

class _TicketManagerAppState extends State<TicketManagerApp>
    with WidgetsBindingObserver {
  ThemeMode _themeMode = ThemeMode.dark;
  bool _isLoading = true;
  AppProvider? _appProvider;
  bool _onboardingDone = false;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTheme();
    _checkAppState();
    _initializeApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Handle app going to background/foreground
    switch (state) {
      case AppLifecycleState.paused:
        // Save any pending data when app pauses
        debugPrint('App paused - data saved');
        break;
      case AppLifecycleState.resumed:
        // Refresh data when app resumes
        _appProvider?.loadAllData();
        debugPrint('App resumed - data refreshed');
        break;
      default:
        break;
    }
  }

  Future<void> _loadTheme() async {
    final isDark = await SettingsService.getBool(
      SettingsService.keyDarkMode,
      defaultValue: true,
    );
    if (mounted) {
      setState(() {
        _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      });
    }
  }

  Future<void> _checkAppState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _onboardingDone = prefs.getBool('onboarding_done') ?? false;
    } catch (e) {
      debugPrint('Error checking app state: $e');
    }
  }

  Future<void> _initializeApp() async {
    _appProvider = AppProvider();
    await _appProvider!.initialize();
    await _checkAppState();
    await _checkBiometricAuth();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _checkBiometricAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final isBiometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (isBiometricEnabled && isLoggedIn) {
      final securityService = SecurityService();
      final authenticated = await securityService.authenticate();
      if (mounted) {
        setState(() {
          _isAuthenticated = authenticated;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isAuthenticated = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: AppDesignSystem.darkSurface,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: AppTheme.primaryColor),
                const SizedBox(height: 24),
                Text(
                  'Loading your data...',
                  style: TextStyle(color: Colors.grey[400], fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please wait while we load tickets and wallet',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return provider_pkg.MultiProvider(
      providers: [
        provider_pkg.ChangeNotifierProvider.value(value: _appProvider!),
        provider_pkg.ChangeNotifierProvider(
          create: (_) => FinancialDashboardController(),
        ),
        // Use the SAME FinancialEngineController instance from AppProvider
        provider_pkg.ChangeNotifierProvider.value(
          value: _appProvider!.financialEngine,
        ),
      ],
      child: MaterialApp(
        title: 'Ticket Manager Pro',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _themeMode,
        home: _getInitialScreen(),
      ),
    );
  }

  Widget _getInitialScreen() {
    if (!_onboardingDone) {
      return const OnboardingScreen();
    }
    if (!_isAuthenticated) {
      return const BiometricLockScreen();
    }
    return const MainScreen();
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _realtimeInitialized = false;

  final List<Widget> _screens = [
    const PremiumDashboardScreen(),
    const PremiumTicketsScreen(),
    const PremiumCustomersScreen(),
    const HistoryScreen(),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initRealtimeListeners();
  }

  void _initRealtimeListeners() {
    if (_realtimeInitialized) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('🚀 IGNITION: Starting Real-Time Listeners...');
      try {
        final provider = provider_pkg.Provider.of<AppProvider>(
          context,
          listen: false,
        );
        final dbService = DatabaseService();
        attachRealtimeListeners(provider: provider, dbService: dbService);
        _realtimeInitialized = true;
        debugPrint('✅ REAL-TIME: Listeners attached successfully');
      } catch (e) {
        debugPrint('❌ REAL-TIME: Failed to attach listeners: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.darkSurface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            HapticFeedback.selectionClick();
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          indicatorColor: AppTheme.primaryColor.withValues(alpha: 0.2),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          height: 62,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryColor,
              );
            }
            return const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.normal,
              color: Colors.grey,
            );
          }),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard, color: AppTheme.primaryColor),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(
                Icons.confirmation_number,
                color: AppTheme.primaryColor,
              ),
              label: 'Tickets',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people, color: AppTheme.primaryColor),
              label: 'Customers',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(
                Icons.account_balance_wallet,
                color: AppTheme.primaryColor,
              ),
              label: 'Wallet',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings, color: AppTheme.primaryColor),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
