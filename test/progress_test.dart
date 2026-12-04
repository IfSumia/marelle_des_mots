import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:marelle_des_mots/logic/progress.dart';
import 'package:marelle_des_mots/services/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Fixed implements Random {
  _Fixed(this.value);
  final double value;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => 0;
}

Future<Progress> _progress({double roll = 0.99}) async {
  SharedPreferences.setMockInitialValues({});
  final store = await Store.open();
  return Progress(store: store, random: _Fixed(roll));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('level 1 at 10 known words: accessory, food and a feather', () async {
    final p = await _progress();
    var events = <ProgressEvent>[];
    for (var i = 0; i < 10; i++) {
      events = p.onKnown();
    }
    expect(p.level, 1);
    expect(events.whereType<LevelUp>().single.accessoryId, 'hat_bucket');
    expect(events.whereType<FeatherEarned>(), hasLength(1));
    expect(p.owned, {'hat_bucket'});
    expect(p.worn['head'], 'hat_bucket');
    expect(p.feathers, 1);
    expect(p.beans, 3); // starter food only: level-ups give accessories, not food
    expect(p.pizzas, 3);
  });

  test('levelFraction and nextAt', () async {
    final p = await _progress();
    expect(p.nextAt, 10);
    for (var i = 0; i < 5; i++) {
      p.onKnown();
    }
    expect(p.levelFraction, 0.5);
    for (var i = 0; i < 5; i++) {
      p.onKnown();
    }
    expect(p.nextAt, 25);
    expect(p.levelFraction, 0);
  });

  test('feathers cap at the maximum and can be spent', () async {
    final p = await _progress();
    for (var i = 0; i < 100; i++) {
      p.onKnown();
    }
    expect(p.feathers, maxFeathers);
    expect(p.useFeather(), isTrue);
    expect(p.feathers, maxFeathers - 1);
    p.feathers = 0;
    expect(p.useFeather(), isFalse);
  });

  test('toggle swaps within a slot and takes off when worn', () async {
    final p = await _progress();
    p.owned.addAll({'hat_bucket', 'hat_party'});
    p.toggle('hat_bucket');
    expect(p.worn['head'], 'hat_bucket');
    p.toggle('hat_party');
    expect(p.worn['head'], 'hat_party');
    p.toggle('hat_party');
    expect(p.worn.containsKey('head'), isFalse);
    p.toggle('glasses'); // not owned
    expect(p.worn.containsKey('face'), isFalse);
  });

  test('eating needs stock, and three meals in a row end with a fart', () async {
    final p = await _progress();
    p.stockOf.clear();
    expect(p.eat(Food.beans).ok, isFalse);
    p.stockOf['beans'] = 2;
    p.stockOf['pizza'] = 2;
    expect(p.eat(Food.beans).fart, isFalse);
    expect(p.eat(Food.pizza).fart, isFalse); // roll 0.99: no early fart
    final third = p.eat(Food.beans);
    expect(third.ok, isTrue);
    expect(third.fart, isTrue);
    expect(p.meals, 0);
    expect(p.beans, 0);
    expect(p.pizzas, 1);
  });

  test('a lucky roll makes the second meal a fart', () async {
    final p = await _progress(roll: 0.0);
    p.stockOf.clear();
    p.stockOf['pizza'] = 2;
    expect(p.eat(Food.pizza).fart, isFalse);
    expect(p.eat(Food.pizza).fart, isTrue);
  });

  test('progress survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await Store.open();
    final a = Progress(store: store);
    for (var i = 0; i < 25; i++) {
      a.onKnown();
    }
    a.toggle('hat_bucket');
    final b = Progress(store: store);
    expect(b.known, 25);
    expect(b.level, 2);
    expect(b.owned, {'hat_bucket', 'glasses'});
    expect(b.worn.containsKey('head'), isFalse);
    expect(b.worn['face'], 'glasses');
    expect(b.beans, greaterThanOrEqualTo(3)); // starter food kept
    expect(Food.values.fold<int>(0, (t, f) => t + b.stock(f)), a.stockOf.values.fold<int>(0, (t, v) => t + v));
  });
}
