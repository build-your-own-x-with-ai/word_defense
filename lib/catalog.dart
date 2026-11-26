import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

class Catalog {
  static const editions = <Edition>[
    Edition(
      id: 'pep',
      name: '人教 PEP',
      fullName: '人教 PEP · 小学英语',
      bookSeries: '小学英语 · PEP',
      desc: '三至六年级 · 8 册',
      accent: 0xFF327160,
    ),
    Edition(
      id: 'jj',
      name: '冀教版',
      fullName: '冀教版 · 小学英语（三年级起点）',
      bookSeries: '小学英语 · 冀教版',
      desc: '三至六年级 · 8 册',
      accent: 0xFF39627E,
    ),
    Edition(
      id: 'bnup',
      name: '北师大版',
      fullName: '北师大版 · 小学英语（三年级起点）',
      bookSeries: '小学英语 · 北师大版',
      desc: '三至六年级 · 8 册',
      accent: 0xFF8A5241,
    ),
  ];

  static final books = <String, List<Book>>{};
  static Map<String, String> icons = {};
  static Set<String> audioKeys = {};

  static Future<void> load() async {
    for (final edition in editions) {
      final raw = jsonDecode(
        await rootBundle.loadString('assets/data/${edition.id}.json'),
      ) as List;
      books[edition.id] = [
        for (final item in raw) Book.fromJson(item as Map<String, dynamic>),
      ];
    }
    final iconRaw = jsonDecode(
      await rootBundle.loadString('assets/data/icons.json'),
    ) as Map;
    icons = iconRaw.map((key, value) => MapEntry('$key', value as String));
    final keys = jsonDecode(
      await rootBundle.loadString('assets/data/audio_keys.json'),
    ) as List;
    audioKeys = keys.cast<String>().toSet();
  }

  static List<Book> booksOf(String editionId) => books[editionId] ?? const [];

  static Book? findBook(String editionId, String bookId) {
    for (final book in booksOf(editionId)) {
      if (book.id == bookId) return book;
    }
    return null;
  }

  static int unitCount(String editionId) {
    return booksOf(editionId).fold(0, (sum, book) => sum + book.units.length);
  }

  static int readyBookCount(String editionId) {
    return booksOf(editionId).where((book) => book.units.isNotEmpty).length;
  }
}
