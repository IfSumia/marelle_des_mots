import 'dart:async';
import 'dart:math';

import '../logic/edibles.dart';
import '../logic/progress.dart';
import '../services/sfx.dart';
import '../widgets/fx_layer.dart';
import 'mascot_controller.dart';

/// Scripted scenes: feeding (with the occasional fart) and feather tickling.
class Director {
  Director({
    required this.mascot,
    required this.fx,
    required this.progress,
    required this.sfx,
  });

  final MascotController mascot;
  final FxController fx;
  final Progress progress;
  final Sfx sfx;

  static const tickleSeconds = 10;

  final _rng = Random();
  bool _feeding = false;
  bool _disposed = false;
  Timer? _tickleTimer;
  Timer? _hahaTimer;

  bool get busy => _feeding || fx.tickling;

  Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  // ---- feeding ----

  /// Eats one [food]. Returns false if there is none left or he is busy.
  Future<bool> feed(Food food) async {
    if (busy) return false;
    final result = progress.eat(food);
    if (!result.ok) return false;
    return eat(edibles[food]!, fart: result.fart);
  }

  /// Generic scene for any [Edible]: sticker in front of him, one chomp (or slurp)
  /// per step with a bite gone each time, then a reaction.
  Future<bool> eat(Edible e, {bool fart = false}) async {
    _feeding = true;
    mascot.hold();
    try {
      fx.show(food: e.sticker);
      await _wait(500);
      for (var i = 1; i <= e.steps; i++) {
        if (_disposed) return true;
        if (!e.longSound || i == 1) sfx.play(e.sound);
        fx.chomp(
          bites: e.mode == EatMode.bite ? i : 0,
          drain: e.mode == EatMode.drain ? i / e.steps : 0,
          pulse: true,
        );
        await _wait(110);
        if (_disposed) return true;
        fx.chomp(pulse: false);
        await _wait(300);
      }
      fx.show(clearFood: true);

      if (fart) {
        fx.show(fart: 'fart_rumble');
        sfx.play('rumble');
        mascot.play('poke_');
        await _wait(900);
        if (_disposed) return true;
        fx.show(fart: 'fart_phoot');
        sfx.play('fart${1 + _rng.nextInt(4)}');
        mascot.play('know_');
        await _wait(1100);
        if (_disposed) return true;
        fx.show(fart: 'fart_fade');
        await _wait(700);
        fx.show(clearFart: true);
      } else {
        final r = _rng.nextDouble();
        if (r < 0.45) {
          sfx.play('burp');
          mascot.play('know_');
          await _wait(1000);
        } else if (r < 0.8) {
          sfx.play('sigh');
          await _wait(1200);
        } else {
          sfx.play('burp');
          mascot.play('know_');
          await _wait(1000);
        }
      }
      return true;
    } finally {
      _feeding = false;
      if (!_disposed) {
        fx.show(clearFood: true, clearFart: true);
        mascot.release();
      }
    }
  }

  // ---- tickling ----

  /// Spends a feather and starts tickle mode. False if none left or busy.
  bool startTickle() {
    if (busy || !progress.useFeather()) return false;
    mascot.hold();
    fx.onTouchMascot = _touch;
    fx.setTickling(true);
    _tickleTimer?.cancel();
    _tickleTimer = Timer(const Duration(seconds: tickleSeconds), stopTickle);
    return true;
  }

  void stopTickle() {
    if (!fx.tickling) return;
    _tickleTimer?.cancel();
    _hahaTimer?.cancel();
    fx.onTouchMascot = null;
    fx.show(haha: false);
    fx.setTickling(false);
    mascot.release();
  }

  void _touch() {
    if (!mascot.giggle()) return;
    fx.show(haha: true);
    _hahaTimer?.cancel();
    _hahaTimer = Timer(const Duration(milliseconds: 900), () => fx.show(haha: false));
  }

  void dispose() {
    _disposed = true;
    _tickleTimer?.cancel();
    _hahaTimer?.cancel();
  }
}
