import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'services/depo.dart';
import 'screens/splash_ekrani.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.load();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(OyunSahnesiApp(depo: Depo()));
}

class OyunSahnesiApp extends StatefulWidget {
  final Depo depo;
  const OyunSahnesiApp({super.key, required this.depo});

  @override
  State<OyunSahnesiApp> createState() => _OyunSahnesiAppState();
}

class _OyunSahnesiAppState extends State<OyunSahnesiApp> {
  @override
  void initState() {
    super.initState();
    AppSettings.darkMode.addListener(_settingsChanged);
    AppSettings.localeCode.addListener(_settingsChanged);
  }

  @override
  void dispose() {
    AppSettings.darkMode.removeListener(_settingsChanged);
    AppSettings.localeCode.removeListener(_settingsChanged);
    super.dispose();
  }

  void _settingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StoryHunt',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: AppSettings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: SplashEkrani(depo: widget.depo),
    );
  }
}
