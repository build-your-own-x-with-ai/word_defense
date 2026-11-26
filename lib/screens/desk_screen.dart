import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../catalog.dart';
import '../models.dart';
import '../nav.dart';
import '../progress.dart';
import '../ui.dart';
import 'level_screen.dart';

class DeskScreen extends StatefulWidget {
  const DeskScreen({super.key});

  @override
  State<DeskScreen> createState() => _DeskScreenState();
}

class _DeskScreenState extends State<DeskScreen> {
  Edition? _edition;

  @override
  void initState() {
    super.initState();
    DeskIntent.instance.addListener(_onIntent);
  }

  @override
  void dispose() {
    DeskIntent.instance.removeListener(_onIntent);
    super.dispose();
  }

  void _onIntent() {
    final editionId = DeskIntent.instance.editionId;
    final bookId = DeskIntent.instance.bookId;
    if (editionId == null || bookId == null) return;
    DeskIntent.instance.editionId = null;
    DeskIntent.instance.bookId = null;
    final edition = Catalog.editions
        .where((item) => item.id == editionId)
        .firstOrNull;
    final book = Catalog.findBook(editionId, bookId);
    if (edition == null) return;
    setState(() => _edition = edition);
    if (book == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openBook(book);
    });
  }

  Future<void> _selectEdition(Edition edition) async {
    if (Catalog.unitCount(edition.id) == 0) return;
    await ProgressStore.instance.setLastEdition(edition.id);
    if (!mounted) return;
    setState(() => _edition = edition);
  }

  void _openBook(Book book) {
    final edition = _edition;
    if (edition == null) return;
    showDialog<void>(
      context: context,
      builder: (context) => _BookDialog(edition: edition, book: book),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edition = _edition;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFBFE8FF),
              Color(0xFFDFF4FF),
              Color(0xFF9FDC7C),
              Color(0xFF7CC95A),
            ],
            stops: [0, 0.42, 0.42, 1],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (edition != null)
                          TextButton(
                            onPressed: () => setState(() => _edition = null),
                            child: const Text(
                              '换教材版本',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          edition == null ? '小学英语 · 单词对战' : edition.fullName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2A5D86),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '单词保卫战',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [
                          Shadow(color: lawnDark, offset: Offset(0, 4)),
                          Shadow(color: lawnDark, offset: Offset(2, 0)),
                          Shadow(color: lawnDark, offset: Offset(-2, 0)),
                        ],
                      ),
                    ),
                    Text(
                      edition == null ? '请先选择教材版本' : '选一本课本翻开，再挑一个单元',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A5D86),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: edition == null
                          ? _EditionPicker(onSelect: _selectEdition)
                          : _BookShelf(edition: edition, onBook: _openBook),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      edition == null
                          ? '人教 PEP · 冀教版 · 北师大版（三至六年级）'
                          : '${edition.name} · 三至六年级 · ${Catalog.readyBookCount(edition.id)} 册 ${Catalog.unitCount(edition.id)} 个单元',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F4D22),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '非商业使用 · 保留署名 · 念念微课',
                      style: TextStyle(fontSize: 12, color: Color(0xFF1F4D22)),
                    ),
                  ],
                ),
              ),
              const Positioned(right: 12, bottom: 12, child: PeaGuide()),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditionPicker extends StatelessWidget {
  const _EditionPicker({required this.onSelect});

  final ValueChanged<Edition> onSelect;

  @override
  Widget build(BuildContext context) {
    final last = ProgressStore.instance.lastEdition;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 860;
        return GridView.count(
          crossAxisCount: wide ? 3 : 1,
          childAspectRatio: wide ? 1.15 : 2.4,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: [
            for (final edition in Catalog.editions)
              _EditionCard(
                edition: edition,
                units: Catalog.unitCount(edition.id),
                books: Catalog.readyBookCount(edition.id),
                lastUsed: last == edition.id,
                onTap: () => onSelect(edition),
              ),
          ],
        );
      },
    );
  }
}

class _EditionCard extends StatelessWidget {
  const _EditionCard({
    required this.edition,
    required this.units,
    required this.books,
    required this.lastUsed,
    required this.onTap,
  });

  final Edition edition;
  final int units;
  final int books;
  final bool lastUsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ready = units > 0;
    final color = Color(edition.accent);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: ready ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border(top: BorderSide(color: color, width: 8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'English · 3–6',
                    style: TextStyle(fontWeight: FontWeight.w700, color: muted),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ready
                          ? color.withValues(alpha: 0.12)
                          : const Color(0xFFEEF2F7),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      !ready
                          ? '筹备中'
                          : lastUsed
                          ? '上次使用 · 续接进度'
                          : '$units 单元',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: ready ? color : muted,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                edition.name,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ready
                    ? '三至六年级 · $books 册 $units 个单元'
                    : '${edition.desc} · 即将上线',
                style: const TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ready ? '进入选课本 →' : '制作中',
                style: TextStyle(fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shelf {
  const _Shelf(
    this.label,
    this.digit,
    this.upperId,
    this.lowerId,
    this.upper,
    this.lower,
  );

  final String label;
  final String digit;
  final String upperId;
  final String lowerId;
  final int upper;
  final int lower;
}

const _shelves = <_Shelf>[
  _Shelf('三年级', '3', 'g3a', 'g3b', 0xFF327160, 0xFF386153),
  _Shelf('四年级', '4', 'g4a', 'g4b', 0xFF416883, 0xFF36546E),
  _Shelf('五年级', '5', 'g5a', 'g5b', 0xFFA9603F, 0xFF854B36),
  _Shelf('六年级', '6', 'g6a', 'g6b', 0xFF745780, 0xFF544363),
];

class _BookShelf extends StatelessWidget {
  const _BookShelf({required this.edition, required this.onBook});

  final Edition edition;
  final ValueChanged<Book> onBook;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 760;
        final books = Catalog.booksOf(edition.id);
        Book? byId(String id) {
          for (final book in books) {
            if (book.id == id) return book;
          }
          return null;
        }

        final shelves = [
          for (final shelf in _shelves)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BookFace(
                  digit: shelf.digit,
                  term: '上册',
                  color: Color(shelf.upper),
                  series: edition.bookSeries,
                  empty: (byId(shelf.upperId)?.units.isEmpty ?? true),
                  onTap: () {
                    final book = byId(shelf.upperId);
                    if (book != null) onBook(book);
                  },
                ),
                const SizedBox(height: 8),
                _BookFace(
                  digit: shelf.digit,
                  term: '下册',
                  color: Color(shelf.lower),
                  series: edition.bookSeries,
                  empty: (byId(shelf.lowerId)?.units.isEmpty ?? true),
                  onTap: () {
                    final book = byId(shelf.lowerId);
                    if (book != null) onBook(book);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  shelf.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
        ];
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: shelves,
          );
        }
        return GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          children: shelves,
        );
      },
    );
  }
}

class _BookFace extends StatelessWidget {
  const _BookFace({
    required this.digit,
    required this.term,
    required this.color,
    required this.series,
    required this.empty,
    required this.onTap,
  });

  final String digit;
  final String term;
  final Color color;
  final String series;
  final bool empty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: empty ? 0.45 : 1,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(8),
        elevation: 4,
        child: InkWell(
          onTap: empty ? null : onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 132,
            height: 86,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    series,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'English',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Text(
                        digit,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        term,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookDialog extends StatelessWidget {
  const _BookDialog({required this.edition, required this.book});

  final Edition edition;
  final Book book;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${edition.name} · ${book.name}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(
                book.units.isEmpty
                    ? (book.note.isEmpty ? '筹备中' : book.note)
                    : '${book.note.isEmpty ? '' : '${book.note} · '}${book.units.length} 个单元已就绪',
                style: const TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              if (book.units.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('这一册正在整理中，很快上线。', textAlign: TextAlign.center),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final unit in book.units)
                        _UnitLink(edition: edition, book: book, unit: unit),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          final navigator = Navigator.of(context);
                          navigator.pop();
                          navigator.push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  LevelScreen(edition: edition, book: book),
                            ),
                          );
                        },
                        child: const Text('整册版：选全部单元 + 全册大混战'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnitLink extends StatelessWidget {
  const _UnitLink({
    required this.edition,
    required this.book,
    required this.unit,
  });

  final Edition edition;
  final Book book;
  final UnitInfo unit;

  @override
  Widget build(BuildContext context) {
    final battle = unit.words.where((word) => !word.learnOnly).length;
    final extra = unit.words.length - battle;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: lawn,
          child: Text(
            '${unit.no}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        title: Text(
          'Unit ${unit.no}  ${unit.en}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${unit.zh} · $battle 个词${extra > 0 ? ' + $extra 个认读词' : ''}',
        ),
        trailing: const Text(
          '开始 ▶',
          style: TextStyle(fontWeight: FontWeight.w800, color: lawnDark),
        ),
        onTap: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          navigator.push(
            MaterialPageRoute(
              builder: (_) =>
                  LevelScreen(edition: edition, book: book, unitNo: unit.no),
            ),
          );
        },
      ),
    );
  }
}

class _Cue {
  const _Cue(this.at, this.letters, this.line);
  final double at;
  final String letters;
  final String line;
}

const _cues = <_Cue>[
  _Cue(0, 'ABC', '你好呀，我是小豌豆！选一本英语课本，再挑一个单元。'),
  _Cue(6.23, 'APPLE', '僵尸举着英文单词走来了！'),
  _Cue(9.13, 'APPLE', '点传送带上的图片卡，听听单词怎么读。'),
  _Cue(13.92, 'APPLE', '找到对应的图片卡，拖到僵尸那一行的空地上。'),
  _Cue(20.81, 'MATCH', '射手会自动开火。单词对上，两枪打倒僵尸！'),
  _Cue(26.33, 'OOPS', '选错会让僵尸加速。每行的小车只能救急一次。'),
  _Cue(32.46, 'GO', '小车用完后，再有僵尸冲进来，这局就输了。'),
  _Cue(37.21, 'GO', '准备好了？选个单元开始吧！'),
];

class PeaGuide extends StatefulWidget {
  const PeaGuide({super.key});

  @override
  State<PeaGuide> createState() => _PeaGuideState();
}

class _PeaGuideState extends State<PeaGuide> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<void>? _completeSub;
  var _open = false;
  var _seconds = 0.0;
  var _playing = false;
  var _ended = false;

  @override
  void initState() {
    super.initState();
    _positionSub = _player.onPositionChanged.listen((position) {
      if (!mounted) return;
      setState(() => _seconds = position.inMilliseconds / 1000);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _ended = true;
      });
    });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  _Cue get _cue {
    var cue = _cues.first;
    for (final item in _cues) {
      if (_seconds >= item.at) cue = item;
    }
    return cue;
  }

  Future<void> _toggleBubble() async {
    if (_open) {
      await _player.pause();
      setState(() {
        _open = false;
        _playing = false;
      });
      return;
    }
    setState(() => _open = true);
    await _restart();
  }

  Future<void> _restart() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/pea-guide.mp3'));
      setState(() {
        _playing = true;
        _ended = false;
        _seconds = 0;
      });
    } catch (_) {
      if (mounted) setState(() => _playing = false);
    }
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      await _player.pause();
      setState(() => _playing = false);
      return;
    }
    if (_ended) {
      await _restart();
      return;
    }
    await _player.resume();
    setState(() => _playing = true);
  }

  @override
  Widget build(BuildContext context) {
    final cue = _cue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_open)
          Container(
            width: 280,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(color: Color(0x33000000), blurRadius: 16),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '小豌豆',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _toggleBubble,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(
                  cue.letters,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: lawnDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  cue.line,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _togglePlay,
                  child: Text(
                    _playing
                        ? '暂停'
                        : _ended
                        ? '再听一遍'
                        : '继续',
                  ),
                ),
              ],
            ),
          ),
        FloatingActionButton.small(
          heroTag: 'pea',
          backgroundColor: const Color(0xFF5CC23C),
          onPressed: _toggleBubble,
          child: const Text(
            '豆',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ),
      ],
    );
  }
}
