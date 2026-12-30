import 'package:flutter/material.dart';

import 'linkora_shell.dart';

class LinkoraApp extends StatelessWidget {
  const LinkoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF17233D);
    return MaterialApp(
      title: 'Linkora',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
          surface: const Color(0xFFF8F9FC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F9FC),
          foregroundColor: Color(0xFF17233D),
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE9ECF4),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? const Color(0xFF17233D)
                  : const Color(0xFF7B8292),
            );
          }),
        ),
        dividerColor: const Color(0xFFE9ECF1),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const LinkoraShell(),
    );
  }
}
