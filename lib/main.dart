import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'data/app_database.dart';
import 'screens/home_shell.dart';
import 'state/tpay_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? desktopDbPath;
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final baseDir = Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['HOME'] ??
        Directory.systemTemp.path;
    final appDir = Directory(p.join(baseDir, 't-pay'));
    if (!appDir.existsSync()) {
      appDir.createSync(recursive: true);
    }
    desktopDbPath = p.join(appDir.path, 't_pay.db');
  }

  final database = AppDatabase(customDbPath: desktopDbPath);
  final controller = TPayController(database: database);

  runApp(TPayApp(controller: controller));
  unawaited(controller.initialize());
}

class TPayApp extends StatelessWidget {
  const TPayApp({
    super.key,
    required this.controller,
  });

  final TPayController controller;

  @override
  Widget build(BuildContext context) {
    const pitchBlack = Color(0xFF000000);
    const surfaceDark = Color(0xFF121214);
    const surfaceHigh = Color(0xFF1C1C20);
    const textPrimary = Color(0xFFFFFFFF);
    const textMuted = Color(0xFF9CA3AF);

    const colorScheme = ColorScheme.dark(
      primary: Colors.white,
      onPrimary: pitchBlack,
      secondary: Color(0xFFE5E7EB),
      onSecondary: pitchBlack,
      surface: pitchBlack,
      onSurface: textPrimary,
      surfaceContainerLow: surfaceDark,
      surfaceContainerHighest: surfaceHigh,
      onSurfaceVariant: textMuted,
      outline: Color(0xFF27272A),
      outlineVariant: Color(0xFF1F1F23),
      error: Color(0xFFEF4444),
      onError: Colors.white,
      errorContainer: Color(0xFF1F1214),
      onErrorContainer: Color(0xFFFCA5A5),
    );

    return MaterialApp(
      title: 't-pay',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: pitchBlack,
        colorScheme: colorScheme,
        dividerColor: Colors.white.withValues(alpha: 0.07),
        appBarTheme: const AppBarTheme(
          backgroundColor: pitchBlack,
          foregroundColor: textPrimary,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xF0141416),
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          indicatorColor: Colors.white.withValues(alpha: 0.14),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? Colors.white : textMuted,
            );
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : textMuted,
            );
          }),
        ),
        segmentedButtonTheme: SegmentedButtonThemeData(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.05);
            }),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? Colors.white
                  : textMuted;
            }),
            side: WidgetStateProperty.all(BorderSide.none),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.2,
            ),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: surfaceHigh,
          contentTextStyle: TextStyle(color: textPrimary),
          actionTextColor: Colors.white,
        ),
      ),
      home: HomeShell(controller: controller),
    );
  }
}
