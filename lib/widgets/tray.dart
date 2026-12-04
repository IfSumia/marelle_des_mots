import 'package:flutter/material.dart';

import '../logic/progress.dart';
import '../theme.dart';

/// Level bar plus the three buttons: feather, food, wardrobe.
class Tray extends StatelessWidget {
  const Tray({
    super.key,
    required this.progress,
    required this.onFeather,
    required this.onFood,
    required this.onWardrobe,
    required this.enabled,
  });

  final Progress progress;
  final VoidCallback onFeather;
  final VoidCallback onFood;
  final VoidCallback onWardrobe;

  /// false while a scene (feeding, tickling) or an overlay is running.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) {
        final food = Food.values.fold<int>(0, (a, f) => a + progress.stock(f));
        return Row(
          children: [
            Expanded(child: _LevelBar(progress: progress)),
            const SizedBox(width: 10),
            _TrayButton(
              asset: 'feather',
              count: progress.feathers,
              active: enabled && progress.feathers > 0,
              onTap: onFeather,
            ),
            const SizedBox(width: 8),
            _TrayButton(
              asset: 'can_closed',
              count: food,
              active: enabled && food > 0,
              onTap: onFood,
            ),
            const SizedBox(width: 8),
            _TrayButton(
              asset: 'hat_bucket',
              count: null,
              active: enabled,
              onTap: onWardrobe,
            ),
          ],
        );
      },
    );
  }
}

class _LevelBar extends StatelessWidget {
  const _LevelBar({required this.progress});

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final next = progress.nextAt;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: Candy.sticker(radius: 14, lift: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            next == null
                ? 'Niveau ${progress.level}'
                : 'Niveau ${progress.level}  ·  ${progress.known}/$next',
            style: Candy.display(14, color: Candy.ink, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: progress.levelFraction,
              minHeight: 8,
              backgroundColor: Candy.textA(0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(Candy.coral),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrayButton extends StatelessWidget {
  const _TrayButton({
    required this.asset,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String asset;
  final int? count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: active ? onTap : null,
      child: Opacity(
        opacity: active ? 1 : 0.45,
        child: SizedBox(
          width: 52,
          height: 56,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: Candy.sticker(radius: 14, lift: 2),
                  child: Image.asset(
                    'assets/items/$asset.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.low,
                  ),
                ),
              ),
              if (count != null)
                Positioned(
                  right: -4,
                  top: -6,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Candy.berry,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Candy.card, width: 2),
                    ),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: Candy.display(12, color: Candy.card, weight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
