import 'dart:async';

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
    _feeding = true;
    mascot.hold();
    try {
      // (picture, otter eats now, milliseconds to stay on it)
      final steps = food == Food.beans
          ? const [
              ('can_closed', false, 500),
              ('can_open', false, 550),
              ('can_spoon', true, 1300),
              ('can_empty', false, 500),
            ]
          : const [
              ('pizza_whole', false, 500),
              ('pizza_half', true, 1300),
              ('pizza_crusts', true, 1300),
            ];
      for (final (picture, eats, ms) in steps) {
        if (_disposed) return true;
        fx.show(food: picture);
        if (eats) {
          mascot.play('eat_');
          sfx.play('munch');
          unawaited(_wait(550).then((_) {
            if (!_disposed) sfx.play('munch');
          }));
        }
        await _wait(ms);
      }
      fx.show(clearFood: true);

      if (result.fart) {
        fx.show(fart: 'fart_rumble');
        sfx.play('rumble');
        mascot.play('poke_');
        await _wait(900);
        if (_disposed) return true;
        fx.show(fart: 'fart_phoot');
        sfx.play('phoot');
        mascot.play('know_');
        await _wait(1100);
        if (_disposed) return true;
        fx.show(fart: 'fart_fade');
        await _wait(700);
        fx.show(clearFart: true);
      } else {
        sfx.play('cheer');
        mascot.play('know_');
        await _wait(900);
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
