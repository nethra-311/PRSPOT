import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants/app_constants.dart';
import 'providers/auth_provider.dart';
import 'providers/parking_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/parking_repository.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/storage_service.dart';
import 'themes/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);

  final authProvider = AuthProvider(AuthRepository(storage));
  final parkingProvider = ParkingProvider(ParkingRepository(storage));

  await Future.wait([
    authProvider.initialize(),
    parkingProvider.initialize(),
  ]);

  runApp(
    ParkSpotApp(
      authProvider: authProvider,
      parkingProvider: parkingProvider,
    ),
  );
}

/// Root widget wiring Material 3 themes, providers, and auth gate.
class ParkSpotApp extends StatelessWidget {
  const ParkSpotApp({
    super.key,
    required this.authProvider,
    required this.parkingProvider,
  });

  final AuthProvider authProvider;
  final ParkingProvider parkingProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<ParkingProvider>.value(value: parkingProvider),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return auth.isLoggedIn ? const HomeShell() : const LoginScreen();
  }
}
