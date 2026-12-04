import 'package:flutter/material.dart';

import '../logic/progress.dart';
import '../theme.dart';

/// What is floating around the mascot right now: food, fart cloud, "HA HA",
/// and the tickle feather following the finger. Set by [Director].
class FxController extends ChangeNotifier {
  bool _gone = false;

  @override
  void notifyListeners() {
    if (!_gone) super.notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }

  /// asset id in assets/items (for example `can_open`), or null
  String? food;
  String? fart;
  bool haha = false;
  int bites = 0;
  double drain = 0;
  bool pulse = false;

  /// Tickle mode: feather follows the finger, touching the otter makes him giggle.
  bool tickling = false;
  Offset? feather;

  /// Called (often) while the feather is over the otter.
  VoidCallback? onTouchMascot;

  void show({String? food, String? fart, bool? haha, bool clearFood = false, bool clearFart = false}) {
    if (clearFood) {
      this.food = null;
      bites = 0;
      drain = 0;
      pulse = false;
    }
    if (food != null) this.food = food;
    if (clearFart) this.fart = null;
    if (fart != null) this.fart = fart;
    if (haha != null) this.haha = haha;
    notifyListeners();
  }

  void chomp({int? bites, double? drain, bool? pulse}) {
    if (bites != null) this.bites = bites;
    if (drain != null) this.drain = drain;
    if (pulse != null) this.pulse = pulse;
    notifyListeners();
  }

  void setTickling(bool on) {
    tickling = on;
    if (!on) feather = null;
    notifyListeners();
  }

  void moveFeather(Offset? p) {
    feather = p;
    notifyListeners();
  }

  void clear() {
    food = null;
    fart = null;
    haha = false;
    tickling = false;
    feather = null;
    notifyListeners();
  }
}

Widget _item(String id, {required double width}) => Image.asset(
      'assets/items/$id.png',
      width: width,
      fit: BoxFit.fitWidth,
      filterQuality: FilterQuality.low,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );

/// Sits in the stage stack over the strip above the card where the mascot stands.
class FxLayer extends StatelessWidget {
  const FxLayer({super.key, required this.fx, required this.size});

  final FxController fx;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: size,
      child: ListenableBuilder(
        listenable: fx,
        builder: (context, _) {
          final layer = LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final mid = w / 2;
              final feather = fx.feather;
              final otter = Rect.fromCenter(
                center: Offset(mid, size * 0.58),
                width: size * 0.75,
                height: size * 0.85,
              );
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  if (fx.food != null)
                    Positioned(
                      left: mid - size * 0.18,
                      bottom: 0,
                      width: size * 0.42,
                      child: AnimatedScale(
                        scale: fx.pulse ? 0.88 : 1,
                        duration: const Duration(milliseconds: 100),
                        child: ClipPath(
                          clipper: _BiteClipper(fx.bites, fx.drain),
                          child: _item(fx.food!, width: size * 0.42),
                        ),
                      ),
                    ),
                  if (fx.fart != null)
                    Positioned(
                      left: mid - size * (fx.fart == 'fart_rumble' ? 0.62 : 0.95),
                      bottom: size * (fx.fart == 'fart_rumble' ? 0.02 : 0.0),
                      width: size * (fx.fart == 'fart_rumble' ? 0.3 : 0.78),
                      child: _item(fx.fart!, width: size * 0.78),
                    ),
                  if (fx.haha)
                    Positioned(
                      left: mid + size * 0.12,
                      top: -size * 0.02,
                      width: size * 0.55,
                      child: _item('haha', width: size * 0.55),
                    ),
                  if (feather != null)
                    Positioned(
                      left: feather.dx - size * 0.5,
                      top: feather.dy - size * 0.02,
                      width: size * 0.6,
                      child: IgnorePointer(child: _item('feather', width: size * 0.6)),
                    ),
                  if (fx.tickling && feather == null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: size * 0.1,
                      child: IgnorePointer(
                        child: Text(
                          'Passe la plume sur lui !',
                          textAlign: TextAlign.center,
                          style: Candy.display(15, color: Candy.berry, weight: FontWeight.w700),
                        ),
                      ),
                    ),
                  if (fx.tickling)
                    Positioned.fill(
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) => _move(e.localPosition, otter),
                        onPointerMove: (e) => _move(e.localPosition, otter),
                        onPointerUp: (_) => fx.moveFeather(null),
                        onPointerCancel: (_) => fx.moveFeather(null),
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              );
            },
          );
          // food and clouds never block taps; only tickle mode does
          return fx.tickling ? layer : IgnorePointer(child: layer);
        },
      ),
    );
  }

  void _move(Offset p, Rect otter) {
    fx.moveFeather(p);
    if (otter.contains(p)) fx.onTouchMascot?.call();
  }
}

/// Accessories drawn on the otter. [behind] picks the layer under the sprite
/// (backpack) or over it (everything else). Positions come from [Accessory].
class AccessoryLayer extends StatelessWidget {
  const AccessoryLayer({
    super.key,
    required this.items,
    required this.size,
    required this.pixelScale,
    required this.frameWidth,
    required this.behind,
  });

  final List<Accessory> items;
  final double size;

  /// Screen points per source pixel (same value the sprite uses).
  final double pixelScale;

  /// Width in source pixels of the idle frame.
  final double frameWidth;
  final bool behind;

  @override
  Widget build(BuildContext context) {
    final left = (size - frameWidth * pixelScale) / 2;
    final shown = items.where((a) => a.behind == behind).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final a in shown)
            Positioned(
              left: left + (a.cx - a.width / 2) * pixelScale,
              bottom: size - a.bottom * pixelScale,
              width: a.width * pixelScale,
              child: _item(a.id, width: a.width * pixelScale),
            ),
        ],
      ),
    );
  }
}

/// Cuts bites out of the food sticker (bites) or empties it from the top (drain).
class _BiteClipper extends CustomClipper<Path> {
  _BiteClipper(this.bites, this.drain);

  final int bites;
  final double drain;

  static const _notches = [
    (0.95, 0.1, 0.3),
    (0.05, 0.35, 0.3),
    (0.9, 0.75, 0.32),
    (0.1, 0.9, 0.32),
    (0.5, 0.5, 0.4),
  ];

  @override
  Path getClip(Size s) {
    var p = Path()..addRect(Rect.fromLTWH(0, s.height * drain, s.width, s.height * (1 - drain)));
    for (var i = 0; i < bites && i < _notches.length; i++) {
      final n = _notches[i];
      final c = Path()
        ..addOval(Rect.fromCircle(center: Offset(s.width * n.$1, s.height * n.$2), radius: s.width * n.$3));
      p = Path.combine(PathOperation.difference, p, c);
    }
    return p;
  }

  @override
  bool shouldReclip(_BiteClipper o) => o.bites != bites || o.drain != drain;
}
