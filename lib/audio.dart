import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'catalog.dart';
import 'models.dart';

const phrases = <String, String>{
  'go': 'Ready? Go!',
  'great': 'Great!',
  'super': 'Super!',
  'wow': 'Wow!',
  'win': 'You win!',
  'lose': 'Good try! Play again!',
  'blueWin': 'Blue team wins!',
  'orangeWin': 'Orange team wins!',
};

String audioKeyFor(String word) =>
    'w-${word.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';

class GameAudio {
  GameAudio._();

  static final instance = GameAudio._();

  final FlutterTts _tts = FlutterTts();
  late final AudioPlayer _voice = AudioPlayer();
  late final List<AudioPlayer> _pool = List.generate(4, (_) => AudioPlayer());
  var _poolIndex = 0;
  var _ready = false;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.42);
    } catch (_) {}
  }

  void sayWord(Word word) {
    unawaited(_speak(audioKeyFor(word.w), word.w));
  }

  void phrase(String name) {
    unawaited(_speak('p-$name', phrases[name] ?? name));
  }

  void sfx(String name) {
    final player = _pool[_poolIndex++ % _pool.length];
    unawaited(() async {
      try {
        await player.stop();
        await player.play(AssetSource('sfx/$name.wav'));
      } catch (_) {}
    }());
  }

  Future<void> stopVoice() async {
    try {
      await _voice.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> _speak(String key, String fallback) async {
    try {
      await _tts.stop();
      if (Catalog.audioKeys.contains(key)) {
        await _voice.stop();
        await _voice.play(AssetSource('audio/$key.mp3'));
      } else {
        await _voice.stop();
        await _tts.speak(fallback);
      }
    } catch (_) {}
  }
}
