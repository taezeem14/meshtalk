import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/features/navigation/app_router.dart';
import 'package:meshtalk/features/security/app_lock_screen.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Root MeshTalk application widget.
///
/// When [controller] is provided (production & full UI flow tests), mounts the
/// GoRouter shell with live offline mesh state. When omitted (Design System
/// gallery unit tests), renders [DesignSystemGalleryScreen] standalone.
class MeshTalkApp extends StatefulWidget {
  const MeshTalkApp({
    this.controller,
    this.initialThemeMode = ThemeMode.dark,
    this.initialLocale = const Locale('en'),
    this.enableCameraScanner = true,
    super.key,
  });

  final MeshAppController? controller;
  final ThemeMode initialThemeMode;
  final Locale initialLocale;
  final bool enableCameraScanner;

  @override
  State<MeshTalkApp> createState() => _MeshTalkAppState();
}

class _MeshTalkAppState extends State<MeshTalkApp> with WidgetsBindingObserver {
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
    Locale('hi'),
    Locale('ar'),
  ];

  late ThemeMode _standaloneThemeMode;
  late Locale _standaloneLocale;
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _standaloneThemeMode = widget.initialThemeMode;
    _standaloneLocale = widget.initialLocale;
    final ctrl = widget.controller;
    if (ctrl != null) {
      _router = buildMeshTalkRouter(
        ctrl,
        enableCameraScanner: widget.enableCameraScanner,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = widget.controller;
    if (ctrl == null) return;
    unawaited(
      ctrl.setAppForeground(isForeground: state == AppLifecycleState.resumed),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.dispose();
    super.dispose();
  }

  void _toggleTheme() {
    setState(() {
      _standaloneThemeMode = _standaloneThemeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  void _cycleLocale() {
    final idx = supportedLocales.indexOf(_standaloneLocale);
    final next = supportedLocales[(idx + 1) % supportedLocales.length];
    setState(() => _standaloneLocale = next);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    if (ctrl == null) {
      return MaterialApp(
        title: 'MeshTalk',
        debugShowCheckedModeBanner: false,
        themeMode: _standaloneThemeMode,
        theme: MeshTheme.light(locale: _standaloneLocale),
        darkTheme: MeshTheme.dark(locale: _standaloneLocale),
        locale: _standaloneLocale,
        supportedLocales: supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: DesignSystemGalleryScreen(
          currentThemeMode: _standaloneThemeMode,
          currentLocale: _standaloneLocale,
          onToggleThemeMode: _toggleTheme,
          onToggleLocale: _cycleLocale,
        ),
      );
    }

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final state = ctrl.state;
        final locale = state.effectiveLocale;
        return MaterialApp.router(
          title: 'MeshTalk',
          debugShowCheckedModeBanner: false,
          themeMode: state.themeMode,
          theme: MeshTheme.light(locale: locale),
          darkTheme: MeshTheme.dark(locale: locale),
          locale: locale,
          supportedLocales: supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
          builder: (context, child) {
            if (state.isLocked) {
              return AppLockScreen(controller: ctrl);
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
