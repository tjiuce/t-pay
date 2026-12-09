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

  // Render the UI immediately so desktop windows appear without waiting
  // on async SQLite initialization.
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
    const bgBlack = Color(0xFF09090B);
    const surfaceDark = Color(0xFF131317);
    const surfaceHigh = Color(0xFF1E1E24);
    const borderZinc = Color(0xFF27272A);
    const textPrimary = Color(0xFFFAFAFA);
    const textMuted = Color(0xFFA1A1AA);

    const colorScheme = ColorScheme.dark(
      primary: Colors.white,
      onPrimary: Color(0xFF09090B),
      secondary: Color(0xFFE4E4E7),
      onSecondary: Color(0xFF09090B),
      surface: bgBlack,
      onSurface: textPrimary,
      surfaceContainerLow: surfaceDark,
      surfaceContainerHighest: surfaceHigh,
      onSurfaceVariant: textMuted,
      outline: Color(0xFF3F3F46),
      outlineVariant: borderZinc,
      error: Color(0xFFEF4444),
      onError: Colors.white,
      errorContainer: Color(0xFF2A1215),
      onErrorContainer: Color(0xFFFCA5A5),
    );

    return MaterialApp(
      title: 't-pay',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgBlack,
        colorScheme: colorScheme,
        dividerColor: borderZinc,
        appBarTheme: const AppBarTheme(
          backgroundColor: bgBlack,
          foregroundColor: textPrimary,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: surfaceDark,
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: surfaceDark,
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF0C0C0F),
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
                  ? Colors.white
                  : surfaceDark;
            }),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? bgBlack
                  : textMuted;
            }),
            side: WidgetStateProperty.all(
              const BorderSide(color: borderZinc),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceDark,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderZinc),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderZinc),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.white, width: 1.5),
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
