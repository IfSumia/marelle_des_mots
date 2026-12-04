import 'progress.dart';

/// bite: notches disappear. drain: emptied from the top (cans, drinks).
enum EatMode { bite, drain }

/// One row per thing he can eat or drink. New food = new PNG in assets/items,
/// a value in the [Food] enum (progress.dart) and a row here.
class Edible {
  const Edible({
    required this.icon,
    required this.label,
    required this.gift,
    required this.sticker,
    required this.mode,
    required this.steps,
    this.sound = 'chomp',
    this.longSound = false,
  });

  /// picture in the food sheet
  final String icon;
  final String label;

  /// "Cadeau : <gift> !"
  final String gift;

  /// picture held in front of him
  final String sticker;
  final EatMode mode;
  final int steps;
  final String sound;

  /// play the sound once for the whole scene (slurp) instead of once per step
  final bool longSound;
}

const edibles = <Food, Edible>{
  Food.beans: Edible(icon: 'can_closed', label: 'Haricots', gift: 'des haricots', sticker: 'can_open', mode: EatMode.drain, steps: 4),
  Food.pizza: Edible(icon: 'pizza_whole', label: 'Pizza', gift: 'une pizza', sticker: 'pizza_whole', mode: EatMode.bite, steps: 4),
  Food.dumpling: Edible(icon: 'dumpling', label: 'Dumpling', gift: 'un dumpling', sticker: 'dumpling', mode: EatMode.bite, steps: 3),
  Food.boba: Edible(icon: 'drink_boba', label: 'Boba', gift: 'un boba', sticker: 'drink_boba', mode: EatMode.drain, steps: 4, sound: 'slurp', longSound: true),
  Food.hotchoco: Edible(icon: 'drink_hotchoco', label: 'Chocolat', gift: 'un chocolat chaud', sticker: 'drink_hotchoco', mode: EatMode.drain, steps: 4, sound: 'slurp', longSound: true),
  Food.matcha: Edible(icon: 'drink_matcha', label: 'Matcha', gift: 'un matcha', sticker: 'drink_matcha', mode: EatMode.drain, steps: 4, sound: 'slurp', longSound: true),
};
