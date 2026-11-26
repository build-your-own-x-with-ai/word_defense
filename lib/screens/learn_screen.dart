import 'package:flutter/material.dart';

import '../audio.dart';
import '../models.dart';
import '../ui.dart';
import '../word_art.dart';

const _kin = {'uncle', 'aunt', 'cousin'};

class LearnScreen extends StatefulWidget {
  const LearnScreen({
    super.key,
    required this.edition,
    required this.level,
    this.advancing = false,
  });

  final Edition edition;
  final Level level;
  final bool advancing;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  var _touched = false;

  bool _isKin(Word word) => _kin.contains(word.w.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final words = widget.level.words;
    final kin = [
      for (final word in words)
        if (_isKin(word)) word,
    ];
    final rest = [
      for (final word in words)
        if (!_isKin(word)) word,
    ];
    final hasLearnOnly = words.any((word) => word.learnOnly);
    final goLabel = widget.advancing && !_touched ? '跳过，直接开始' : '▶ 开始守卫';
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: Text(widget.advancing ? '下一关 · 先认一认' : '先认一认'),
        backgroundColor: Colors.white,
        foregroundColor: ink,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                '看单词、看图、点一下听读音${hasLearnOnly ? '（灰标的词只认读，不上战场）' : ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _TileGrid(
                    words: rest,
                    onTap: (word) {
                      setState(() => _touched = true);
                      GameAudio.instance.sayWord(word);
                    },
                  ),
                  if (kin.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEA),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            '看家谱认亲戚',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '金圈 = 这个词    红虚线圈 = 我',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF5D4A1A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _TileGrid(
                            words: kin,
                            onTap: (word) {
                              setState(() => _touched = true);
                              GameAudio.instance.sayWord(word);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: PillButton(
                      label: '返回',
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PillButton(
                      label: goLabel,
                      primary: true,
                      onPressed: () => Navigator.pop(context, true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.words, required this.onTap});

  final List<Word> words;
  final ValueChanged<Word> onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: words.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        mainAxisExtent: 132,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final word = words[index];
        return Material(
          color: const Color(0xFFF4F8FF),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onTap(word),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Expanded(
                    child: Center(child: WordArt(word: word, size: 52)),
                  ),
                  Text(
                    word.w,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    word.zh,
                    style: const TextStyle(color: muted, fontSize: 12),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (word.learnOnly)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF90A4AE),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        '认读',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
