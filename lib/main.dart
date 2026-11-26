import 'package:flutter/material.dart';

import 'audio.dart';
import 'catalog.dart';
import 'progress.dart';
import 'screens/desk_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProgressStore.instance.load();
  await Catalog.load();
  await GameAudio.instance.init();
  runApp(const WordDefenseApp());
}

class WordDefenseApp extends StatelessWidget {
  const WordDefenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '单词保卫战',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF43B047)),
        scaffoldBackgroundColor: const Color(0xFFDFF4FF),
      ),
      home: const DeskScreen(),
    );
  }
}
