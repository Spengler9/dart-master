import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/x01/x01_setup_screen.dart';
import 'screens/cricket/cricket_setup_screen.dart';
import 'screens/raid_boss/raid_boss_setup_screen.dart';
import 'screens/rpg/rpg_setup_screen.dart';
import 'screens/player_management_screen.dart';
import 'services/player_service.dart';
import 'utils/platform_utils.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // PlayerService initialisieren
  try {
    await PlayerService.init();
  } catch (e) {
    debugPrint('Fehler beim Initialisieren von PlayerService: $e');
  }

  // Nur auf Android: Portrait-Only
  if (PlatformUtils.isAndroid) {
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } catch (e) {
      debugPrint('Fehler beim Setzen der Orientierung: $e');
    }
  }

  runApp(const DartMasterApp());
}

class DartMasterApp extends StatelessWidget {
  const DartMasterApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dart Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF4A6FA5),
        scaffoldBackgroundColor: const Color(0xFF0A1628),
        cardTheme: const CardThemeData(
          color: Color(0xFF1A2C42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4A6FA5),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: const HomeScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/x01-setup': (context) => const X01SetupScreen(),
        '/cricket-setup': (context) => const CricketSetupScreen(),
        '/raid-boss-setup': (context) => const RaidBossSetupScreen(),
        '/rpg-setup': (context) => const RPGSetupScreen(),
        '/players': (context) => const PlayerManagementScreen(),
      },
    );
  }
}
