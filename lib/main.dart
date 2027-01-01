import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/launcher_icon.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:smiley_toothy/screens/splash_screen/dart/splash_screen.dart';
import 'package:smiley_toothy/screens/loading_screen/bloc_loading_screen/loading_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HivService.init();
  localization.init();
  runApp(const MyApp());

  // New players see the guide before the system asks about reminders.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (!HivService.isRegistered()) return;
    try {
      await Notifications.startForProfile();
    } catch (error, stack) {
      debugPrint('Could not start reminders: $error\n$stack');
    }
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _launcher = LauncherIconSync();

  @override
  void initState() {
    super.initState();
    localization.addListener(_onLanguageChanged);
    _launcher.start();
  }

  @override
  void dispose() {
    _launcher.dispose();
    localization.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() async {
    setState(() {});
    if (!HivService.isRegistered()) return;
    try {
      await Notifications.refreshLanguage();
    } catch (error) {
      debugPrint('Could not refresh reminder language: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseFont =
        localization.currentLanguage == 'en'
            ? const TextStyle(fontFamily: 'Poppins')
            : localization.textStyle();

    return MaterialApp(
      locale: Locale(localization.currentLanguage),
      supportedLocales: const [Locale('en'), Locale('si'), Locale('ta')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      title: localization.t('app_name'),
      theme: ThemeData(
        textTheme: TextTheme(
          headlineLarge: baseFont.copyWith(fontWeight: FontWeight.bold),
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
