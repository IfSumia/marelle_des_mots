import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../services/store.dart';

/// Where an accessory sits on the otter.
enum Slot { head, face, neck, back, body, hand }

/// Draw anchors are in the 94 x 104 idle frame (pixels): [cx] centre x,
/// [bottom] y of the item's bottom edge, [width] drawn width.
/// Tweak these numbers to line art up with the otter.
class Accessory {
  const Accessory({
    required this.id,
    required this.label,
    required this.slot,
    required this.cx,
    required this.bottom,
    required this.width,
    this.behind = false,
  });

  final String id;
  final String label;
  final Slot slot;
  final double cx;
  final double bottom;
  final double width;

  /// Drawn under the otter (backpack).
  final bool behind;

  String get asset => 'assets/items/$id.png';
}

const accessories = <Accessory>[
  Accessory(id: 'hat_bucket', label: 'Chapeau', slot: Slot.head, cx: 49.3, bottom: 30.3, width: 71),
  Accessory(id: 'glasses', label: 'Lunettes', slot: Slot.face, cx: 58.3, bottom: 45.8, width: 48),
  Accessory(id: 'hat_party', label: 'Chapeau de fête', slot: Slot.head, cx: 50.6, bottom: 23.9, width: 41),
  Accessory(id: 'backpack', label: 'Sac à dos', slot: Slot.back, cx: 48, bottom: 92, width: 74, behind: true),
  Accessory(id: 'flower', label: 'Fleur', slot: Slot.hand, cx: 82.9, bottom: 82.4, width: 28, behind: true),
];

Accessory? accessoryById(String id) {
  for (final a in accessories) {
    if (a.id == id) return a;
  }
  return null;
}

enum Food { beans, pizza, dumpling, boba, hotchoco, matcha }

/// Known words needed for levels 1, 2, 3...
const levelThresholds = [10, 25, 45, 70, 100];

/// Accessory unlocked by each level (same order as [levelThresholds]).
const levelRewards = [
  'hat_bucket',
  'glasses',
  'hat_party',
  'backpack',
  'flower',
];

/// One feather per this many known words.
const wordsPerFeather = 10;
const maxFeathers = 5;

/// One random gift per this many known words, for life.
const wordsPerGift = 20;

sealed class ProgressEvent {
  const ProgressEvent();
}

class LevelUp extends ProgressEvent {
  const LevelUp(this.level, this.accessoryId);
  final int level;
  final String accessoryId;
}

class FeatherEarned extends ProgressEvent {
  const FeatherEarned();
}

class GiftEarned extends ProgressEvent {
  const GiftEarned(this.food);
  final Food food;
}

class EatResult {
  const EatResult({required this.ok, this.fart = false});
  final bool ok;
  final bool fart;
}

/// Lifetime progress: known words, level, rewards, what the otter wears.
/// Saved on the phone after every change.
class Progress extends ChangeNotifier {
  Progress({required this.store, Random? random}) : _random = random ?? Random() {
    final raw = store.progressJson;
    if (raw != null) _load(raw);
    if (!starter2) {
      starter2 = true;
      for (final f in [Food.dumpling, Food.boba, Food.hotchoco, Food.matcha]) {
        add(f, 2);
      }
      _save();
    }
    if (!starterFood) {
      starterFood = true;
      add(Food.beans, 3);
      add(Food.pizza, 3);
      _save();
    }
  }

  final Store store;
  final Random _random;

  int known = 0;
  int feathers = 0;
  final Map<String, int> stockOf = {};
  bool starter2 = false;

  int get beans => stock(Food.beans);
  int get pizzas => stock(Food.pizza);

  void add(Food f, [int n = 1]) => stockOf[f.name] = stock(f) + n;
  bool starterFood = false;
  final Set<String> owned = {};

  /// slot name -> accessory id
  final Map<String, String> worn = {};

  /// Meals since the last fart. Not saved: a fresh launch starts with an empty tummy.
  int meals = 0;

  int get level => levelThresholds.where((t) => known >= t).length;

  /// Known words needed for the next level, or null at the top.
  int? get nextAt => level >= levelThresholds.length ? null : levelThresholds[level];

  /// 0 to 1 progress towards the next level.
  double get levelFraction {
    final next = nextAt;
    if (next == null) return 1;
    final start = level == 0 ? 0 : levelThresholds[level - 1];
    return ((known - start) / (next - start)).clamp(0.0, 1.0).toDouble();
  }

  int stock(Food food) => stockOf[food.name] ?? 0;

  /// Level needed to own [id], or null if it is not a level reward.
  int? levelFor(String id) {
    final i = levelRewards.indexOf(id);
    return i < 0 ? null : i + 1;
  }

  /// Call once per known word.
  List<ProgressEvent> onKnown() {
    final before = level;
    known++;
    final events = <ProgressEvent>[];
    if (known % wordsPerFeather == 0 && feathers < maxFeathers) {
      feathers++;
      events.add(const FeatherEarned());
    }
    if (known % wordsPerGift == 0) {
      final f = Food.values[_random.nextInt(Food.values.length)];
      add(f);
      events.add(GiftEarned(f));
    }
    for (var lv = before + 1; lv <= level; lv++) {
      final id = levelRewards[lv - 1];
      owned.add(id);
      wear(id, save: false);
      events.add(LevelUp(lv, id));
    }
    _save();
    notifyListeners();
    return events;
  }

  /// Spends a feather. False if there is none.
  bool useFeather() {
    if (feathers <= 0) return false;
    feathers--;
    _save();
    notifyListeners();
    return true;
  }

  /// Eats one [food]. Eating a lot in a row ends with a fart.
  EatResult eat(Food food) {
    if (stock(food) <= 0) return const EatResult(ok: false);
    stockOf[food.name] = stock(food) - 1;
    meals++;
    final fart = meals >= 3 || (meals == 2 && _random.nextDouble() < 0.4);
    if (fart) meals = 0;
    _save();
    notifyListeners();
    return EatResult(ok: true, fart: fart);
  }

  /// Puts [id] on (replacing what is in the same slot), or takes it off if worn.
  void toggle(String id) {
    final a = accessoryById(id);
    if (a == null || !owned.contains(id)) return;
    if (worn[a.slot.name] == id) {
      worn.remove(a.slot.name);
    } else {
      worn[a.slot.name] = id;
    }
    _save();
    notifyListeners();
  }

  void wear(String id, {bool save = true}) {
    final a = accessoryById(id);
    if (a == null) return;
    worn[a.slot.name] = id;
    if (save) {
      _save();
      notifyListeners();
    }
  }

  List<Accessory> get wornAccessories => [
        for (final id in worn.values)
          if (accessoryById(id) != null) accessoryById(id)!,
      ];

  // ---- saving ----

  void _save() => store.saveProgressJson(jsonEncode({
        'known': known,
        'feathers': feathers,
        'stock': stockOf,
        'starter': starterFood,
        'starter2': starter2,
        'owned': owned.toList(),
        'worn': worn,
      }));

  void _load(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      known = (m['known'] as num?)?.toInt() ?? 0;
      feathers = (m['feathers'] as num?)?.toInt() ?? 0;
      stockOf['beans'] = (m['beans'] as num?)?.toInt() ?? 0;
      stockOf['pizza'] = (m['pizzas'] as num?)?.toInt() ?? 0;
      ((m['stock'] as Map?) ?? const {}).forEach((k, v) => stockOf[k as String] = (v as num).toInt());
      starter2 = m['starter2'] == true;
      starterFood = m['starter'] == true;
      owned.addAll(((m['owned'] as List?) ?? const []).cast<String>());
      worn.addAll(((m['worn'] as Map?) ?? const {}).cast<String, String>());
    } catch (_) {
      // corrupt save: start fresh rather than crash
    }
  }
}
