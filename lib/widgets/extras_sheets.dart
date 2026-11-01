import 'package:flutter/material.dart';

import '../logic/progress.dart';
import '../theme.dart';

Future<void> _sheet(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: Candy.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: builder,
    );

/// Wardrobe: tap an accessory to put it on or take it off.
Future<void> showWardrobe(BuildContext context, Progress progress) {
  return _sheet(
    context,
    (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: ListenableBuilder(
          listenable: progress,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Garde-robe', style: Candy.display(24)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final a in accessories)
                    _Tile(
                      asset: a.id,
                      label: a.label,
                      locked: !progress.owned.contains(a.id),
                      lockedLabel: 'Niv. ${progress.levelFor(a.id) ?? '?'}',
                      on: progress.worn[a.slot.name] == a.id,
                      onTap: () => progress.toggle(a.id),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Food: tap to feed. Calls [onFeed] and closes.
Future<void> showFood(BuildContext context, Progress progress, void Function(Food) onFeed) {
  return _sheet(
    context,
    (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: ListenableBuilder(
          listenable: progress,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('À manger', style: Candy.display(24)),
              const SizedBox(height: 4),
              Text(
                'Attention : trop manger, ça fait des bruits…',
                style: Candy.body(13, color: Candy.textA(0.6)),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Tile(
                    asset: 'can_closed',
                    label: 'Haricots',
                    badge: progress.beans,
                    locked: progress.beans == 0,
                    lockedLabel: '0',
                    on: false,
                    onTap: () {
                      Navigator.of(context).pop();
                      onFeed(Food.beans);
                    },
                  ),
                  _Tile(
                    asset: 'pizza_whole',
                    label: 'Pizza',
                    badge: progress.pizzas,
                    locked: progress.pizzas == 0,
                    lockedLabel: '0',
                    on: false,
                    onTap: () {
                      Navigator.of(context).pop();
                      onFeed(Food.pizza);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.asset,
    required this.label,
    required this.locked,
    required this.lockedLabel,
    required this.on,
    required this.onTap,
    this.badge,
  });

  final String asset;
  final String label;
  final bool locked;
  final String lockedLabel;
  final bool on;
  final int? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: locked ? null : onTap,
      child: Opacity(
        opacity: locked ? 0.4 : 1,
        child: Container(
          width: 84,
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          decoration: Candy.sticker(fill: on ? Candy.yellow : Candy.card, radius: 14, lift: 2),
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Image.asset(
                  'assets/items/$asset.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.low,
                  color: locked ? Candy.text : null,
                  colorBlendMode: locked ? BlendMode.srcATop : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                locked ? lockedLabel : (badge == null ? label : '$label  ×$badge'),
                textAlign: TextAlign.center,
                style: Candy.body(11, weight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
