import 'package:copper_app/theme/copper_app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Wraps [child] in a `MaterialApp` with the app's localization delegates and theme.
Widget buildTestApp(
  Widget child, {
  List<NavigatorObserver> navigatorObservers = const <NavigatorObserver>[],
  ThemeData? theme,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme ?? CopperAppTheme.lightTheme,
    darkTheme: CopperAppTheme.darkTheme,
    navigatorObservers: navigatorObservers,
    home: Scaffold(body: child),
  );
}
