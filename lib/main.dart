import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'pages/home_shell.dart';
import 'providers/stock_provider.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Hanya untuk desktop; Android/iOS tetap memakai sqflite biasa.
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => StockProvider()..init(),
      child: const StokFlowApp(),
    ),
  );
}

class StokFlowApp extends StatelessWidget {
  const StokFlowApp({super.key});
//test
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StokFlow',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(), // desain gelap
      themeMode: ThemeMode.dark,
      home: const HomeShell(),
    );
  }
}
