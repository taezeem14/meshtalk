import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Root MeshTalk application shell (Phase 0 showcases the Design System Gallery).
class MeshTalkApp extends StatefulWidget {
  const MeshTalkApp({
    this.initialThemeMode = ThemeMode.dark,
    this.initialLocale = const Locale('en'),
    super.key,
  });

  final ThemeMode initialThemeMode;
  final Locale initialLocale;

  @override
  State<MeshTalkApp> createState() => _MeshTalkAppState();
}

class _MeshTalkAppState extends State<MeshTalkApp> {
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
    Locale('hi'),
    Locale('ar'),
  ];

  late ThemeMode _themeMode;
  late Locale _locale;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
    _locale = widget.initialLocale;
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  void _cycleLocale() {
    final idx = supportedLocales.indexOf(_locale);
    final next = supportedLocales[(idx + 1) % supportedLocales.length];
    setState(() => _locale = next);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MeshTalk',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: MeshTheme.light(locale: _locale),
      darkTheme: MeshTheme.dark(locale: _locale),
      locale: _locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: DesignSystemGalleryScreen(
        currentThemeMode: _themeMode,
        currentLocale: _locale,
        onToggleThemeMode: _toggleTheme,
        onToggleLocale: _cycleLocale,
      ),
    );
  }
}
