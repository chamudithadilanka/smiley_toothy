import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/screens/splash_screen/dart/splash_screen.dart';
import 'package:smiley_toothy/screens/loading_screen/bloc_loading_screen/loading_bloc.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HivService.init();
  localization.init();
  await Notifications.init();
  if (HivService.isRegistered()) {
    try {
      await Notifications.scheduleDailyReminders();
    } catch (error) {
      debugPrint('Could not refresh reminders at startup: $error');
    }
  }
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LoadingBloc()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    localization.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    localization.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    setState(() {});
  }

  TextStyle _getAppFont() {
    switch (localization.currentLanguage) {
      case 'si':
        return GoogleFonts.notoSansSinhala();
      case 'ta':
        return GoogleFonts.notoSansTamil();
      default:
        return GoogleFonts.poppins();
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseFont = _getAppFont();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: localization.t('app_name'),
      theme: ThemeData(
        textTheme: TextTheme(
          headlineLarge: baseFont.copyWith(
            fontWeight: FontWeight.bold,
          ),
          bodyLarge: baseFont,
          bodyMedium: baseFont,
        ),
      ),
      home: BlocProvider(
        create: (_) => LoadingBloc(),
        child: const SplashScreen(),
      ),
    );
  }
}
