import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:word_defense/catalog.dart';
import 'package:word_defense/game/engine.dart';
import 'package:word_defense/models.dart';

Word word(String spelling, {String? group, String? id}) {
  return Word(
    w: spelling,
    zh: spelling,
    pic: '📘',
    id: id ?? spelling,
    group: group ?? spelling,
    learnOnly: false,
  );
}

Level testLevel(List<Word> words) {
  const book = Book(id: 'g3a', name: '三年级上册', note: '', units: []);
  return Level(
    id: 'u1',
    noLabel: '1',
    en: 'Test',
    zh: '测试',
    words: words,
    book: book,
  );
}

GameEngine engineWith(List<Word> words) {
  final engine = GameEngine(
    level: testLevel(words),
    speedIndex: 1,
    random: math.Random(1),
  );
  engine.fieldW = 800;
  engine.fieldH = 400;
  engine.beltW = 800;
  engine.beltH = 100;
  engine.start();
  engine.spawnAt = 10000;
  engine.cardAt = 10000;
  return engine;
}

Zombie zombieAt(
  Word spelling, {
  required int lane,
  required double x,
  double speed = 0,
}) {
  return Zombie(
    uid: 99,
    word: spelling,
    lane: lane,
    x: x,
    maxHp: baseHp,
    hp: baseHp,
    speed: speed,
    skin: 0xFF9CCC65,
    cloth: 0xFF5D7FA3,
    armored: false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog keeps the three textbook editions', () async {
    await Catalog.load();
    expect(Catalog.books['pep'], hasLength(8));
    expect(Catalog.books['jj'], hasLength(8));
    expect(Catalog.books['bnup'], hasLength(8));
    expect(Catalog.unitCount('pep'), 46);
    expect(Catalog.unitCount('jj'), 44);
    expect(Catalog.unitCount('bnup'), 38);
    expect(Catalog.icons.length, greaterThan(900));
    expect(Catalog.audioKeys, contains('w-apple'));
    final mum = Catalog.books['pep']!
        .firstWhere((book) => book.id == 'g3a')
        .units
        .firstWhere((unit) => unit.no == 2)
        .words
        .firstWhere((item) => item.w == 'mother');
    expect(mum.group, 'mum');
    expect(mum.id, 'mum');
  });

  test('two matching hits defeat the zombie and remove the shooter', () {
    final apple = word('apple');
    final engine = engineWith([apple]);
    final card = BeltCard(uid: 1, word: apple, x: 0, born: 0);
    expect(engine.plantAt(0, 3, card), isTrue);
    final plant = engine.plants.single;
    final zombie = zombieAt(apple, lane: 0, x: plant.x + 10);
    engine.zombies.add(zombie);
    final pea = Pea(
      lane: 0,
      x: zombie.x,
      from: plant.x,
      word: apple,
      plant: plant,
      only: false,
    );
    engine.hitZombie(zombie, pea);
    expect(zombie.hp, 4);
    expect(plant.proven, isTrue);
    engine.hitZombie(zombie, pea);
    expect(zombie.dead, isTrue);
    expect(engine.plants, isEmpty);
    expect(engine.killed, 1);
  });

  test('synonym groups count as the same word', () {
    final mother = word('mother', group: 'mum', id: 'mum');
    final mum = word('mum', group: 'mum', id: 'mum');
    final engine = engineWith([mother, mum]);
    final card = BeltCard(uid: 1, word: mother, x: 0, born: 0);
    engine.plantAt(1, 2, card);
    final plant = engine.plants.single;
    final zombie = zombieAt(mum, lane: 1, x: plant.x + 12);
    engine.zombies.add(zombie);
    engine.hitZombie(
      zombie,
      Pea(
        lane: 1,
        x: zombie.x,
        from: plant.x,
        word: mother,
        plant: plant,
        only: false,
      ),
    );
    expect(zombie.hp, baseHp - dmgOk);
  });

  test('two misses wilt a shooter that has not scored', () {
    final dog = word('dog');
    final cat = word('cat');
    final engine = engineWith([dog, cat]);
    engine.plantAt(0, 2, BeltCard(uid: 1, word: dog, x: 0, born: 0));
    final plant = engine.plants.single;
    final zombie = zombieAt(cat, lane: 0, x: plant.x + 8);
    engine.zombies.add(zombie);
    final pea = Pea(
      lane: 0,
      x: zombie.x,
      from: plant.x,
      word: dog,
      plant: plant,
      only: false,
    );
    engine.hitZombie(zombie, pea);
    expect(plant.miss, 1);
    expect(zombie.hp, baseHp);
    expect(zombie.rage, greaterThan(0));
    engine.hitZombie(zombie, pea);
    expect(engine.plants, isEmpty);
    expect(engine.fading.single.fade, 'wilt');
  });

  test('a shooter that has scored does not wilt', () {
    final dog = word('dog');
    final cat = word('cat');
    final engine = engineWith([dog, cat]);
    engine.plantAt(0, 2, BeltCard(uid: 1, word: dog, x: 0, born: 0));
    final plant = engine.plants.single;
    plant.proven = true;
    final zombie = zombieAt(cat, lane: 0, x: plant.x + 8);
    engine.zombies.add(zombie);
    final pea = Pea(
      lane: 0,
      x: zombie.x,
      from: plant.x,
      word: dog,
      plant: plant,
      only: true,
    );
    engine.hitZombie(zombie, pea);
    engine.hitZombie(zombie, pea);
    expect(engine.plants, contains(plant));
  });

  test('a zombie at the lawn edge launches the cart in its lane', () {
    final apple = word('apple');
    final engine = engineWith([apple]);
    engine.zombies.add(zombieAt(apple, lane: 0, x: 5, speed: 100));
    engine.step(0.1);
    expect(engine.carts.first.state, 'go');
    expect(engine.phase, Phase.playing);
  });

  test('the lawn is lost when every cart is already gone', () {
    final apple = word('apple');
    final engine = engineWith([apple]);
    for (final cart in engine.carts) {
      cart.state = 'gone';
    }
    engine.zombies.add(zombieAt(apple, lane: 2, x: 5, speed: 100));
    engine.step(0.1);
    expect(engine.phase, Phase.lost);
  });
}
