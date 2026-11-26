class Word {
  const Word({
    required this.w,
    required this.zh,
    required this.pic,
    required this.id,
    required this.group,
    required this.learnOnly,
  });

  final String w;
  final String zh;
  final String pic;
  final String id;
  final String group;
  final bool learnOnly;

  factory Word.fromJson(Map<String, dynamic> json) {
    return Word(
      w: json['w'] as String,
      zh: json['zh'] as String? ?? '',
      pic: json['pic'] as String? ?? '📘',
      id: json['id'] as String,
      group: json['group'] as String,
      learnOnly: json['learnOnly'] == true,
    );
  }
}

class UnitInfo {
  const UnitInfo({
    required this.no,
    required this.en,
    required this.zh,
    required this.words,
  });

  final int no;
  final String en;
  final String zh;
  final List<Word> words;

  factory UnitInfo.fromJson(Map<String, dynamic> json) {
    return UnitInfo(
      no: (json['no'] as num).toInt(),
      en: json['en'] as String? ?? '',
      zh: json['zh'] as String? ?? '',
      words: [
        for (final item in json['words'] as List)
          Word.fromJson(item as Map<String, dynamic>),
      ],
    );
  }
}

class Book {
  const Book({
    required this.id,
    required this.name,
    required this.note,
    required this.units,
  });

  final String id;
  final String name;
  final String note;
  final List<UnitInfo> units;

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      note: json['note'] as String? ?? '',
      units: [
        for (final item in json['units'] as List)
          UnitInfo.fromJson(item as Map<String, dynamic>),
      ],
    );
  }
}

class Edition {
  const Edition({
    required this.id,
    required this.name,
    required this.fullName,
    required this.bookSeries,
    required this.desc,
    required this.accent,
  });

  final String id;
  final String name;
  final String fullName;
  final String bookSeries;
  final String desc;
  final int accent;
}

/// One playable entry: a unit, or the whole-book mix.
class Level {
  const Level({
    required this.id,
    required this.noLabel,
    required this.en,
    required this.zh,
    required this.words,
    required this.book,
  });

  final String id;
  final String noLabel;
  final String en;
  final String zh;
  final List<Word> words;
  final Book book;

  bool get isAll => id == 'all';

  List<Word> get battleWords => words.where((word) => !word.learnOnly).toList();

  int get learnOnlyCount => words.length - battleWords.length;

  int? get unitNo => id.startsWith('u') ? int.tryParse(id.substring(1)) : null;

  List<Word> get uniqueBattle {
    final grouped = <String, Word>{};
    for (final word in battleWords) {
      grouped.putIfAbsent(word.group, () => word);
    }
    return grouped.values.toList();
  }

  static Level fromUnit(UnitInfo unit, Book book) {
    return Level(
      id: 'u${unit.no}',
      noLabel: '${unit.no}',
      en: unit.en,
      zh: unit.zh,
      words: unit.words,
      book: book,
    );
  }

  static Level allOf(Book book) {
    return Level(
      id: 'all',
      noLabel: '★',
      en: 'All units',
      zh: '全册大混战',
      words: [for (final unit in book.units) ...unit.words],
      book: book,
    );
  }

  static List<Level> forBook(Book book, {int? onlyUnit}) {
    if (onlyUnit != null) {
      return [
        for (final unit in book.units)
          if (unit.no == onlyUnit) Level.fromUnit(unit, book),
      ];
    }
    return [
      for (final unit in book.units) Level.fromUnit(unit, book),
      allOf(book),
    ];
  }

  Level? next({required bool singleUnit}) {
    if (singleUnit) {
      final number = unitNo;
      if (number == null) return null;
      final index = book.units.indexWhere((unit) => unit.no == number);
      if (index < 0 || index + 1 >= book.units.length) return null;
      return Level.fromUnit(book.units[index + 1], book);
    }
    final list = Level.forBook(book);
    final index = list.indexWhere((level) => level.id == id);
    if (index < 0 || index + 1 >= list.length) return null;
    return list[index + 1];
  }
}

/// What the battlefield asks the level screen to do after it closes.
class PlayAction {
  const PlayAction({
    required this.level,
    this.learn = false,
    this.advancing = false,
    this.switchToUnit,
  });

  final Level level;
  final bool learn;
  final bool advancing;
  final int? switchToUnit;
}
