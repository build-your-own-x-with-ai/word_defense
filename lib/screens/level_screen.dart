import 'package:flutter/material.dart';

import '../game/engine.dart';
import '../models.dart';
import '../progress.dart';
import '../ui.dart';
import '../word_art.dart';
import 'game_screen.dart';
import 'learn_screen.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({
    super.key,
    required this.edition,
    required this.book,
    this.unitNo,
  });

  final Edition edition;
  final Book book;
  final int? unitNo;

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  late int? _unitNo = widget.unitNo;

  List<Level> get _levels => Level.forBook(widget.book, onlyUnit: _unitNo);

  Future<void> _openLearn(Level level, {bool advancing = false}) async {
    final start = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => LearnScreen(
          edition: widget.edition,
          level: level,
          advancing: advancing,
        ),
      ),
    );
    if (start == true && mounted) await _openGame(level);
  }

  Future<void> _openGame(Level level) async {
    final action = await Navigator.push<PlayAction>(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          edition: widget.edition,
          level: level,
          singleUnit: _unitNo != null,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      if (action?.switchToUnit != null) _unitNo = action!.switchToUnit;
    });
    if (action != null && action.learn) {
      await _openLearn(action.level, advancing: action.advancing);
    }
  }

  Future<void> _setSpeed(int index) async {
    await ProgressStore.instance.setSpeed(widget.edition.id, index);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final speed = ProgressStore.instance.speedOf(widget.edition.id);
    final single = _unitNo != null;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFD9F1FF), Color(0xFFEFF9F4), Color(0xFF9FDC7C)],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        '← 换一个单元',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${widget.edition.name} · ${widget.book.name}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2A5D86),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < gameSpeeds.length; i++)
                    ChoiceChip(
                      label: Text(gameSpeeds[i].name),
                      selected: speed == i,
                      onSelected: (_) => _setSpeed(i),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: single ? 640 : 420,
                    mainAxisExtent: single ? 280 : 210,
                  ),
                  itemCount: _levels.length,
                  itemBuilder: (context, index) {
                    return _LevelCard(
                      edition: widget.edition,
                      level: _levels[index],
                      showAllPics: single,
                      onLearn: () => _openLearn(_levels[index]),
                      onPlay: () => _openGame(_levels[index]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.edition,
    required this.level,
    required this.showAllPics,
    required this.onLearn,
    required this.onPlay,
  });

  final Edition edition;
  final Level level;
  final bool showAllPics;
  final VoidCallback onLearn;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final stars = ProgressStore.instance.starsOf(
      edition.id,
      level.book.id,
      level.id,
    );
    final pics = showAllPics
        ? level.uniqueBattle
        : level.uniqueBattle.take(9).toList();
    final battle = level.battleWords.length;
    final extra = level.learnOnlyCount;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: level.isAll ? sun : lawn,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    level.noLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level.isAll
                            ? level.en
                            : 'Unit ${level.noLabel} ${level.en}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${level.zh} · $battle 个词${extra > 0 ? ' + $extra 个认读词' : ''}',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                StarRow(value: stars, size: 18),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF7ED),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final word in pics)
                        WordArt(word: word, size: showAllPics ? 36 : 28),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: PillButton(label: '👂 先认一认', onPressed: onLearn),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PillButton(
                    label: '▶ 开始守卫',
                    primary: true,
                    onPressed: onPlay,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
