import 'dart:ui';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/repositories/bank_repository.dart';
import 'ui/core/theme.dart';
import 'ui/features/splash/splash_screen.dart';
import 'ui/view_models/bank_view_model.dart';

class AzuraApp extends StatelessWidget {
  const AzuraApp({super.key, this.preview = false, this.home});

  final bool preview;

  /// Écran de départ, remplaçable dans les tests.
  final Widget? home;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => BankViewModel(BankRepository()),
    child: MaterialApp(
      title: 'Azura',
      debugShowCheckedModeBanner: false,
      theme: AzTheme.light(),
      locale: preview ? DevicePreview.locale(context) : null,
      builder: preview ? DevicePreview.appBuilder : null,
      // Permet de faire glisser les listes à la souris sur ordinateur et web.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      home: home ?? const SplashScreen(),
    ),
  );
}
