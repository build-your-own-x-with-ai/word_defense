import 'dart:math' as math;

import '../models.dart';

/// Battlefield rules, copied from the web game's constants.
const lanes = 4;
const cols = 8;
const col0 = 7.0;
const cw = 8.8;
const endX = 4.0;
const baseHp = 10;
const dmgOk = 6;
const rageTime = 2.0;
const rageSpeed = 1.8;
const wiltAfter = 2;
const cartX = 4.0;
const hintMax = 3;
const hintIdle = 6.0;
const hintWrong = 2;
const range = cw * 4;
const cardExtra = <double>[6, 4, 3, 2];
const fireCd = 1.5;
const peaSpeed = 55.0;
const eatTime = 3.0;
const wrongEat = 0.5;
const waves = <int>[3, 5, 7, 9];

const _skins = <int>[
  0xFF9CCC65,
  0xFFAED581,
  0xFF8BC34A,
  0xFFA5C78A,
  0xFFB2C99A,
];
const _clothes = <int>[
  0xFF5D7FA3,
  0xFF7B6A58,
  0xFF6D5F8D,
  0xFF4F7A6A,
  0xFF8A5A4A,
];

class GameSpeed {
  const GameSpeed(this.name, this.cross, this.gap, this.card, this.belt);

  final String name;
  final double cross;
  final double gap;
  final double card;
  final double belt;
}

const gameSpeeds = <GameSpeed>[
  GameSpeed('🐢 慢慢来', 70, 11, 3.4, 16),
  GameSpeed('🐇 正常', 52, 8.5, 3.0, 13),
  GameSpeed('🚀 挑战', 38, 6.5, 2.6, 10),
];

enum Phase { playing, won, lost }

class Cell {
  const Cell(this.lane, this.col);

  final int lane;
  final int col;

  @override
  bool operator ==(Object other) =>
      other is Cell && other.lane == lane && other.col == col;

  @override
  int get hashCode => Object.hash(lane, col);
}

class BeltCard {
  BeltCard({
    required this.uid,
    required this.word,
    required this.x,
    required this.born,
  });

  final int uid;
  Word word;
  double x;
  double born;
  bool gone = false;
  bool dying = false;
  double hintUntil = 0;
  bool hintEdge = false;
}

class Plant {
  Plant({
    required this.uid,
    required this.lane,
    required this.col,
    required this.x,
    required this.word,
    required this.cd,
    required this.hp,
  });

  final int uid;
  final int lane;
  final int col;
  final double x;
  final Word word;
  double cd;
  double hp;
  int miss = 0;
  bool proven = false;
  bool chewed = false;
  double fireUntil = 0;
  String? fade;
  double fadeStart = -1;
}

class Zombie {
  Zombie({
    required this.uid,
    required this.word,
    required this.lane,
    required this.x,
    required this.maxHp,
    required this.hp,
    required this.speed,
    required this.skin,
    required this.cloth,
    required this.armored,
  });

  final int uid;
  final Word word;
  final int lane;
  double x;
  final int maxHp;
  int hp;
  final double speed;
  final int skin;
  final int cloth;
  final bool armored;
  bool dead = false;
  Plant? eating;
  double stun = 0;
  double chew = 0;
  double rage = 0;
  bool waiting = false;
  bool hurt = false;
  bool squash = false;
  bool flee = false;
  double deadAt = -1;
  double hitUntil = 0;
  bool hitOk = false;
  double hintUntil = 0;
  double bob = 0;
  bool walking = false;
}

class Pea {
  Pea({
    required this.lane,
    required this.x,
    required this.from,
    required this.word,
    required this.plant,
    required this.only,
  });

  final int lane;
  double x;
  final double from;
  final Word word;
  final Plant plant;
  final bool only;
  bool done = false;
}

class Cart {
  Cart({required this.lane, required this.x});

  int lane;
  double x;
  String state = 'ready';
  double delay = 0;
}

class Floater {
  Floater(this.x, this.y, this.text, this.kind, this.size, this.born);

  final double x;
  final double y;
  final String text;
  final String kind;
  final double size;
  final double born;
}

/// Plants-vs-zombies word match. Positions are percentages of the field width,
/// matching the web engine so the same numbers decide hits, range and carts.
class GameEngine {
  GameEngine({
    required this.level,
    required int speedIndex,
    math.Random? random,
    this.onSfx,
    this.onWord,
    this.onPhrase,
  }) : rules = gameSpeeds[speedIndex.clamp(0, gameSpeeds.length - 1)],
       rng = random ?? math.Random();

  final Level level;
  final GameSpeed rules;
  final math.Random rng;
  final void Function(String name)? onSfx;
  final void Function(Word word)? onWord;
  final void Function(String name)? onPhrase;

  double fieldW = 800;
  double fieldH = 400;
  double beltW = 800;
  double beltH = 100;

  late List<Word> words;
  var wave = 0;
  var spawned = 0;
  var killed = 0;
  final zombies = <Zombie>[];
  final plants = <Plant>[];
  final fading = <Plant>[];
  final peas = <Pea>[];
  final cards = <BeltCard>[];
  final floaters = <Floater>[];
  late List<List<Plant?>> grid;
  late List<Cart> carts;
  var t = 0.0;
  var paused = false;
  var phase = Phase.playing;
  var endReady = false;
  var endAt = 0.0;
  var stars = 0;
  var bag = <Word>[];
  var lastLane = -1;
  var spawnAt = 5.0;
  var cardAt = 0.2;
  var sinceNeed = 0;
  var shovel = false;
  var hints = 0;
  var idle = 0.0;
  var wrongStreak = 0;
  Zombie? hintWant;
  Word? forceWord;
  BeltCard? heldCard;
  var picking = false;
  Word? pendingWord;
  var pendingWordAt = 0.0;
  String? pendingPhrase;
  var pendingPhraseAt = 0.0;
  var lastSay = -10.0;
  var banner = '';
  var bannerUntil = 0.0;
  var _seq = 1;

  int get total => waves.fold(0, (sum, count) => sum + count);
  double get lh => fieldH / lanes;
  double get cardSize => beltH * 0.82;
  double get shooterEm => math.min(lh * 0.49, fieldW * 0.075);
  double get badgeSize => math.min(
    math.max(18.0, shooterEm * 0.45),
    math.min(lh * 0.24, fieldW * cw / 100 * 0.65),
  );
  double get zombieSize =>
      math.min(math.min(lh * 1.15, fieldW * 0.13), lh * 0.88);
  double get cartEm => math.min(lh * 0.5, fieldW * 0.05);
  List<Zombie> get alive => zombies.where((zombie) => !zombie.dead).toList();
  int get cartsLeft => carts.where((cart) => cart.state == 'ready').length;

  void start() {
    words = [...level.battleWords];
    wave = 0;
    spawned = 0;
    killed = 0;
    zombies.clear();
    plants.clear();
    fading.clear();
    peas.clear();
    cards.clear();
    floaters.clear();
    grid = List.generate(lanes, (_) => List<Plant?>.filled(cols, null));
    carts = List.generate(lanes, (lane) => Cart(lane: lane, x: cartX));
    t = 0;
    paused = false;
    phase = Phase.playing;
    endReady = false;
    endAt = 0;
    stars = 0;
    bag = [];
    lastLane = -1;
    spawnAt = 5;
    cardAt = 0.2;
    sinceNeed = 0;
    shovel = false;
    hints = 0;
    idle = 0;
    wrongStreak = 0;
    hintWant = null;
    forceWord = null;
    heldCard = null;
    picking = false;
    pendingWord = null;
    pendingWordAt = 1e9;
    pendingPhrase = 'go';
    pendingPhraseAt = 0.3;
    lastSay = -10;
    banner = '僵尸要来了！';
    bannerUntil = 1.6;
    onSfx?.call('wave');
  }

  void step(double dt) {
    if (paused) return;
    t += dt;
    _flushCues();
    if (phase == Phase.lost) {
      _flee(dt);
      _cleanup();
      if (t >= endAt) endReady = true;
      return;
    }
    if (phase == Phase.won) {
      _cleanup();
      if (t >= endAt) endReady = true;
      return;
    }
    _stepBelt(dt);
    if (wave < waves.length) {
      if (spawned < waves[wave] && t >= spawnAt && alive.length < 6) {
        final pair =
            wave >= 1 && spawned == waves[wave] ~/ 2 && alive.length <= 4;
        spawn();
        spawned++;
        if (pair && spawned < waves[wave]) {
          spawn();
          spawned++;
        }
        spawnAt =
            t + rules.gap * (0.95 + rng.nextDouble() * 0.1) * (1 - 0.13 * wave);
      }
      if (spawned >= waves[wave] && alive.isEmpty) {
        wave++;
        spawned = 0;
        if (wave < waves.length) {
          showBanner(
            wave == waves.length - 1 ? '最后一波！' : '第 ${wave + 1} 波',
            1.6,
          );
          onSfx?.call('wave');
          spawnAt = t + 4;
        } else {
          win();
          return;
        }
      }
    }
    for (final plant in List<Plant>.of(plants)) {
      plant.cd -= dt;
      final canFire = zombies.any(
        (zombie) =>
            !zombie.dead &&
            zombie.lane == plant.lane &&
            zombie.x > plant.x &&
            zombie.x - plant.x <= range &&
            zombie.x < 101 &&
            (!plant.proven || zombie.word.group == plant.word.group),
      );
      if (plant.cd <= 0 && canFire) {
        fire(plant);
        plant.cd = fireCd;
      }
    }
    _stepPeas(dt);
    _stepHint(dt);
    for (final plant in plants) {
      plant.chewed = false;
    }
    for (final zombie in List<Zombie>.of(zombies)) {
      if (zombie.dead) continue;
      zombie.walking = false;
      if (zombie.rage > 0) zombie.rage -= dt;
      if (zombie.stun > 0) {
        zombie.stun -= dt;
      } else if (zombie.eating != null &&
          zombie.eating!.proven &&
          zombie.eating!.word.group != zombie.word.group) {
        zombie.eating = null;
      } else if (zombie.eating != null) {
        final plant = zombie.eating!;
        if (!plants.contains(plant)) {
          zombie.eating = null;
        } else {
          final rate =
              (zombie.rage > 0 ? rageSpeed : 1.0) *
              (plant.word.group == zombie.word.group ? 1 : eatTime / wrongEat);
          plant.hp -= dt * rate;
          plant.chewed = true;
          zombie.chew -= dt;
          if (zombie.chew <= 0) {
            onSfx?.call('eat');
            zombie.chew = 0.45;
          }
          if (plant.hp <= 0) {
            removePlant(plant);
            zombie.eating = null;
          }
        }
      } else if (!zombie.waiting) {
        Plant? blocker;
        for (final plant in plants) {
          if (plant.lane == zombie.lane &&
              plant.x < zombie.x &&
              zombie.x - plant.x < 4 &&
              !(plant.proven && plant.word.group != zombie.word.group)) {
            blocker = plant;
            break;
          }
        }
        if (blocker != null) {
          zombie.eating = blocker;
        } else {
          zombie.x -= zombie.speed * (zombie.rage > 0 ? rageSpeed : 1) * dt;
          zombie.walking = true;
          zombie.bob += dt * (zombie.rage > 0 ? 2.6 : 1);
        }
        if (zombie.x <= endX) {
          zombie.x = endX;
          breach(zombie);
        }
      }
    }
    _stepCarts(dt);
    _cleanup();
  }

  void showBanner(String text, double seconds) {
    banner = text;
    bannerUntil = t + seconds;
  }

  Cell? cellAt(double dx, double dy) {
    if (fieldW <= 0 || fieldH <= 0) return null;
    if (dx < 0 || dy < 0 || dx > fieldW || dy > fieldH) return null;
    final lane = (dy / (fieldH / lanes)).floor();
    final col = ((dx / fieldW * 100 - col0) / cw).floor();
    if (lane < 0 || lane >= lanes || col < 0 || col >= cols) return null;
    return Cell(lane, col);
  }

  bool plantAt(int lane, int col, BeltCard card) {
    if (lane < 0 || col < 0 || lane >= lanes || col >= cols) return false;
    if (grid[lane][col] != null) return false;
    cards.remove(card);
    final plant = Plant(
      uid: _seq++,
      lane: lane,
      col: col,
      x: col0 + cw * (col + 0.5),
      word: card.word,
      cd: 0.5,
      hp: eatTime,
    );
    plants.add(plant);
    grid[lane][col] = plant;
    onSfx?.call('plant');
    final useful = alive.any(
      (zombie) =>
          zombie.lane == plant.lane &&
          zombie.word.group == plant.word.group &&
          zombie.x > plant.x,
    );
    if (useful) {
      idle = 0;
      wrongStreak = 0;
    } else if (++wrongStreak >= hintWrong) {
      final urgent = _urgent();
      if (urgent.isNotEmpty) giveHint(urgent.first);
    }
    return true;
  }

  void removePlant(Plant plant, {bool byShovel = false}) {
    plants.remove(plant);
    if (grid[plant.lane][plant.col] == plant) {
      grid[plant.lane][plant.col] = null;
    }
    for (final zombie in zombies) {
      if (zombie.eating == plant) zombie.eating = null;
    }
    plant.fade = 'pop';
    plant.fadeStart = t;
    fading.add(plant);
    if (byShovel) onSfx?.call('pick');
  }

  void wilt(Plant plant) {
    plants.remove(plant);
    if (grid[plant.lane][plant.col] == plant) {
      grid[plant.lane][plant.col] = null;
    }
    for (final zombie in zombies) {
      if (zombie.eating == plant) zombie.eating = null;
    }
    plant.fade = 'wilt';
    plant.fadeStart = t;
    fading.add(plant);
  }

  void setProven(Plant plant) {
    if (plant.proven) return;
    plant.proven = true;
    plant.miss = 0;
  }

  void fire(Plant plant) {
    plant.fireUntil = t + 0.22;
    peas.add(
      Pea(
        lane: plant.lane,
        x: plant.x + 3.2,
        from: plant.x,
        word: plant.word,
        plant: plant,
        only: plant.proven,
      ),
    );
    onSfx?.call('shoot');
  }

  void hitZombie(Zombie zombie, Pea pea) {
    final matched = pea.word.group == zombie.word.group;
    if (matched) {
      if (plants.contains(pea.plant)) setProven(pea.plant);
      zombie.hp -= dmgOk;
      zombie.hurt = true;
    }
    zombie.hitUntil = t + 0.45;
    zombie.hitOk = matched;
    final px = zombie.x / 100 * fieldW;
    if (matched) {
      onSfx?.call('ok');
      floaters.add(
        Floater(px, (zombie.lane + 0.3) * lh, '✓', 'ok', lh * 0.42, t),
      );
      floaters.add(
        Floater(px, (zombie.lane + 0.45) * lh, '', 'ring', lh * 0.7, t),
      );
      zombie.x = math.min(104, zombie.x + 1.8);
      zombie.stun = 0.7;
    } else {
      onSfx?.call('bad');
      floaters.add(
        Floater(
          px - zombieSize * 0.25,
          (zombie.lane + 0.4) * lh,
          '当！',
          'bad',
          lh * 0.22,
          t,
        ),
      );
      floaters.add(
        Floater(
          px + zombieSize * 0.15,
          (zombie.lane + 0.05) * lh,
          '💢',
          'bad',
          lh * 0.3,
          t,
        ),
      );
      zombie.rage = rageTime;
      final plant = pea.plant;
      if (plants.contains(plant) &&
          !plant.proven &&
          ++plant.miss >= wiltAfter) {
        wilt(plant);
      }
    }
    if (zombie.hp <= 0) {
      killZombie(zombie);
      if (matched && plants.contains(pea.plant)) removePlant(pea.plant);
    }
  }

  void killZombie(Zombie zombie, {bool squash = false}) {
    if (zombie.dead) return;
    zombie.dead = true;
    zombie.squash = squash;
    zombie.deadAt = t;
    zombie.eating = null;
    killed++;
    onSfx?.call('kill');
    floaters.add(
      Floater(
        zombie.x / 100 * fieldW,
        (zombie.lane + 0.1) * lh,
        zombie.word.w,
        'word',
        lh * 0.3,
        t,
      ),
    );
    if (t - lastSay > 1.3 && !picking) {
      pendingWord = zombie.word;
      pendingWordAt = t + 0.25;
    }
  }

  void spawn() {
    final word = _pickWord();
    if (word == null) return;
    var lane = rng.nextInt(lanes);
    if (lane == lastLane) lane = (lane + 1 + rng.nextInt(lanes - 1)) % lanes;
    lastLane = lane;
    final spelling = word.w.toLowerCase();
    final letters = spelling.replaceAll(RegExp(r'[^a-z]'), '');
    final demanding =
        letters.length >= 8 ||
        RegExp(r'[a-z] [a-z]|ough|eigh|tch').hasMatch(spelling);
    final armored =
        demanding &&
        wave > 0 &&
        !alive.any((zombie) => zombie.maxHp > baseHp) &&
        rng.nextDouble() < 0.35;
    final maxHp = armored ? dmgOk * 3 : baseHp;
    zombies.add(
      Zombie(
        uid: _seq++,
        word: word,
        lane: lane,
        x: 104,
        maxHp: maxHp,
        hp: maxHp,
        speed: (100 - endX) / rules.cross * (0.9 + rng.nextDouble() * 0.2),
        skin: _skins[rng.nextInt(_skins.length)],
        cloth: _clothes[rng.nextInt(_clothes.length)],
        armored: armored,
      ),
    );
  }

  void breach(Zombie zombie) {
    zombie.waiting = true;
    final busy = carts.any(
      (cart) =>
          cart.lane == zombie.lane &&
          (cart.state == 'coming' ||
              (cart.state == 'go' && cart.x < zombie.x + 4)),
    );
    if (busy) return;
    final ready = carts.where((cart) => cart.state == 'ready').toList();
    if (ready.isEmpty) {
      lose(zombie);
      return;
    }
    ready.sort(
      (a, b) =>
          (a.lane - zombie.lane).abs().compareTo((b.lane - zombie.lane).abs()),
    );
    final cart = ready.first;
    if (cart.lane == zombie.lane) {
      launch(cart);
    } else {
      cart.state = 'coming';
      cart.delay = 0.45;
      cart.lane = zombie.lane;
    }
  }

  void launch(Cart cart) {
    cart.state = 'go';
    onSfx?.call('cart');
  }

  void win() {
    if (phase != Phase.playing) return;
    phase = Phase.won;
    final left = cartsLeft;
    stars = left >= 4
        ? 3
        : left >= 2
        ? 2
        : 1;
    endAt = t + 0.8;
  }

  void lose(Zombie zombie) {
    if (phase != Phase.playing) return;
    phase = Phase.lost;
    zombie.flee = true;
    endAt = t + 1.3;
  }

  void giveHint(Zombie zombie) {
    idle = 0;
    wrongStreak = 0;
    if (hints >= hintMax || hintWant != null) return;
    final matching =
        cards.where((card) => card.word.group == zombie.word.group).toList()
          ..sort((a, b) => _mid(a).compareTo(_mid(b)));
    if (matching.isNotEmpty) {
      _showHint(matching.first, zombie);
      return;
    }
    final free =
        cards
            .where(
              (card) => card != heldCard && card.x < beltW - cardSize * 0.5,
            )
            .toList()
          ..sort((a, b) => _mid(a).compareTo(_mid(b)));
    if (free.isNotEmpty) {
      final card = free.first;
      card.word = zombie.word;
      card.born = t;
      card.dying = false;
      _showHint(card, zombie);
    } else {
      hintWant = zombie;
      forceWord = zombie.word;
      cardAt = math.min(cardAt, t);
    }
  }

  List<Word> neededWords() {
    final ordered = alive..sort((a, b) => a.x.compareTo(b.x));
    return [
      for (final zombie in ordered)
        if (!plants.any(
              (plant) =>
                  plant.lane == zombie.lane &&
                  plant.word.group == zombie.word.group &&
                  plant.x < zombie.x,
            ) &&
            !cards.any((card) => card.word.group == zombie.word.group))
          zombie.word,
    ];
  }

  void _showHint(BeltCard card, Zombie zombie) {
    hints++;
    hintWant = null;
    idle = 0;
    card.hintUntil = t + 4.5;
    card.hintEdge = card.x < 16 || card.x + cardSize > beltW - 16;
    zombie.hintUntil = t + 4.5;
    onWord?.call(zombie.word);
    lastSay = t;
  }

  void _stepHint(double dt) {
    final waiting = hintWant;
    if (waiting != null) {
      if (waiting.dead || hints >= hintMax) {
        hintWant = null;
      } else {
        for (final card in cards) {
          if (card.word.group == waiting.word.group) {
            _showHint(card, waiting);
            break;
          }
        }
      }
      return;
    }
    if (hints >= hintMax) return;
    final urgent = _urgent();
    if (urgent.isEmpty) {
      idle = 0;
      return;
    }
    idle += dt;
    if (idle >= hintIdle) giveHint(urgent.first);
  }

  List<Zombie> _urgent() {
    final list = alive.where((zombie) {
      if (zombie.x >= 100) return false;
      return !plants.any(
        (plant) =>
            plant.lane == zombie.lane &&
            plant.word.group == zombie.word.group &&
            plant.x < zombie.x,
      );
    }).toList()..sort((a, b) => a.x.compareTo(b.x));
    return list;
  }

  double _mid(BeltCard card) => (card.x + cardSize / 2 - beltW / 2).abs();

  void _stepBelt(double dt) {
    if (beltW < 10 || words.isEmpty) return;
    final pace = 1 + 0.2 * math.min(wave, waves.length - 1);
    final velocity = beltW * pace / rules.belt;
    const gap = 12.0;
    cards.sort((a, b) => a.x.compareTo(b.x));
    var minX = 10.0;
    for (final card in cards) {
      card.x = math.max(minX, card.x - velocity * dt);
      minX = card.x + cardSize + gap;
      if (heldCard == card) continue;
      final life = rules.belt + cardExtra[math.min(wave, cardExtra.length - 1)];
      final age = t - card.born;
      if (age > life) {
        card.gone = true;
      } else {
        card.dying = age > life - 2;
      }
    }
    cards.removeWhere((card) => card.gone);
    final lastX = cards.isEmpty ? -1e9 : cards.last.x;
    if (t >= cardAt &&
        lastX < beltW - cardSize - gap &&
        cards.length * (cardSize + gap) < beltW - cardSize) {
      _makeCard();
      cardAt = t + rules.card / pace;
    }
  }

  void _makeCard() {
    if (words.isEmpty) return;
    final need = neededWords();
    final forced = forceWord;
    forceWord = null;
    final Word word;
    if (forced != null &&
        !cards.any((card) => card.word.group == forced.group)) {
      word = forced;
      sinceNeed = 0;
    } else if (need.isNotEmpty && (sinceNeed >= 2 || rng.nextDouble() < 0.35)) {
      word = need.first;
      sinceNeed = 0;
    } else {
      final onBelt = cards.map((card) => card.word.group).toSet();
      final pool = words.where((item) => !onBelt.contains(item.group)).toList();
      final source = pool.isNotEmpty ? pool : words;
      word = source[rng.nextInt(source.length)];
      sinceNeed++;
    }
    cards.add(BeltCard(uid: _seq++, word: word, x: beltW + 4, born: t));
  }

  void _stepPeas(double dt) {
    for (final pea in peas) {
      pea.x += peaSpeed * dt;
      final ahead = zombies.where((zombie) {
        if (zombie.dead || zombie.lane != pea.lane) return false;
        if (zombie.x <= pea.from) return false;
        if (zombie.x - 1.5 <= pea.x - 2.2) return false;
        if (pea.only && zombie.word.group != pea.word.group) return false;
        return true;
      }).toList();
      final hasMatch = ahead.any(
        (zombie) => zombie.word.group == pea.word.group,
      );
      Zombie? hit;
      for (final zombie in ahead) {
        final close = (zombie.x - 1.5 - pea.x).abs() < 2.2;
        if (close && (!hasMatch || zombie.word.group == pea.word.group)) {
          hit = zombie;
          break;
        }
      }
      if (hit != null) {
        pea.done = true;
        hitZombie(hit, pea);
      } else if (pea.x > 104) {
        pea.done = true;
      }
    }
    peas.removeWhere((pea) => pea.done);
  }

  void _stepCarts(double dt) {
    for (final cart in carts) {
      if (cart.state == 'coming') {
        cart.delay -= dt;
        if (cart.delay <= 0) launch(cart);
        continue;
      }
      if (cart.state != 'go') continue;
      cart.x += 60 * dt;
      for (final zombie in zombies) {
        if (!zombie.dead &&
            zombie.lane == cart.lane &&
            zombie.x <= cart.x + 4) {
          zombie.dead = true;
          zombie.squash = true;
          zombie.deadAt = t;
          zombie.eating = null;
          killed++;
        }
      }
      if (cart.x > 106) {
        cart.state = 'gone';
        for (final zombie in zombies) {
          if (zombie.lane == cart.lane) zombie.waiting = false;
        }
      }
    }
  }

  void _flee(double dt) {
    for (final zombie in zombies) {
      if (zombie.flee) zombie.x -= 14 / 1.2 * dt;
    }
  }

  void _cleanup() {
    zombies.removeWhere(
      (zombie) =>
          zombie.dead &&
          zombie.deadAt >= 0 &&
          t - zombie.deadAt > (zombie.squash ? 0.45 : 0.55),
    );
    floaters.removeWhere((floater) {
      final dur = switch (floater.kind) {
        'word' => 1.1,
        'ring' => 0.4,
        'bad' => 0.5,
        _ => 0.6,
      };
      return t - floater.born > dur;
    });
    fading.removeWhere(
      (plant) =>
          plant.fadeStart >= 0 &&
          t - plant.fadeStart > (plant.fade == 'wilt' ? 0.9 : 0.26),
    );
  }

  void _flushCues() {
    if (pendingPhrase != null && t >= pendingPhraseAt) {
      final name = pendingPhrase!;
      pendingPhrase = null;
      onPhrase?.call(name);
    }
    if (pendingWord != null && t >= pendingWordAt && !picking) {
      final word = pendingWord!;
      pendingWord = null;
      onWord?.call(word);
      lastSay = t;
    }
  }

  Word? _pickWord() {
    if (words.isEmpty) return null;
    final onScreen = alive.map((zombie) => zombie.word.group).toSet();
    for (var tries = 0; tries < 2; tries++) {
      if (bag.isEmpty) bag = _shuffle(words);
      final index = bag.indexWhere((word) => !onScreen.contains(word.group));
      if (index >= 0) return bag.removeAt(index);
      bag = [];
    }
    return words[rng.nextInt(words.length)];
  }

  List<Word> _shuffle(List<Word> source) {
    final copy = [...source];
    for (var i = copy.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }
}
