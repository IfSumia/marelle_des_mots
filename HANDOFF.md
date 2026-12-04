# La Marelle des Mots: handoff

Flutter iOS flash-card reading app for a 6 year old (French). Word or phrase on a card, tap or swipe, otter mascot reacts, rewards (levels, accessories, food, drinks). Local folder `~/Coding/marelle_des_mots`, private GitHub repo `marelle_des_mots`.

To continue with Claude in a new chat: attach this file and say what you want to change.

**To build a second game on the same engine (for example the conjugation game):** see "Reuse for another game" below. Attach this file plus the new game's HTML.

## Identity

| Thing | Value |
| --- | --- |
| App name (App Store Connect) | La Marelle des Mots (changeable until release) |
| Bundle ID | `com.biobrix.marelle` (permanent) |
| SKU (UGS) | `marelle-des-mots-1` (permanent) |
| Apple team | Biobrix, Team ID `U245ZMWSNZ` (paid). `8BWC9DRLZC` is the free Personal Team: never use it |
| Version | `pubspec.yaml` `version: 0.3.0+2` (name+build number). Last commit with features: `f38ee95` |

## User preferences when working with Claude

- Terminal steps: one copy-paste block, ending with `2>&1 | tee >(pbcopy)`, no placeholders, no long explanation first.
- Terse. Discuss design before building. Token stingy.
- zsh on a French-locale Mac: force `LC_ALL=C` when a command formats decimals (awk printed `0,38` and broke ffmpeg). Quote globs. No `# comments` after commands.
- Python patch scripts: do not write `\$` in a normal Python string (Dart `n.$1` got mangled). Use plain `$`.
- Test on the phone by cable: `flutter run --release` (about 1 min), not TestFlight (30 min). Developer Mode must be on.

## What the app does

- Deck is built from the lessons chosen in settings (gear, top right). Default: cumulative up to lesson 3.
- Tap card or swipe right = known. Trail of 10 squares fills, one marimba note per square.
- Swipe left = "encore": soft bubble sound, word comes back 3 to 6 cards later, streak resets.
- 10 known words = round complete. No overlay: a small banner "10 mots lus !" (2 s, tap to dismiss), round continues by itself after 0.8 s.
- Stats: words read, streak, best streak (saved on the phone).
- Mascot (otter) hides behind the card, peeks, reacts to every swipe, can be poked.
- Background music loops, on by default, switch in settings.
- Pink gingham background, cream sticker-style cards. No emojis anywhere in the UI.

## Rewards (current rules)

- **Levels** (`levelThresholds` in `progress.dart`): 10, 25, 45, 70, 100 known words (lifetime, saved). Each level gives one accessory, auto worn. Levels stop at 5 for now.
- **Accessories** (5): `hat_bucket`, `glasses`, `hat_party`, `backpack` (behind), `flower` (behind). Jacket and necklace were removed (art was bad). Positions are in the `accessories` table in `progress.dart` (cx, bottom, width in idle frame pixels, 94 x 104), tuned with `tool/anchors.html`.
- **Gifts**: every 20 known words (`wordsPerGift`), forever, one random food or drink among all 6 (`GiftEarned` event, banner "Cadeau : ...").
- **Feather**: one per 10 known words (max 5). Feather button = 10 s tickle mode, he giggles, laugh sound, "HA HA" bubble.
- **Starter stock**: every install gets 3 beans + 3 pizzas once (`starter`), and 2 of each new item once (`starter2`). Remove those flags when you no longer want test food.
- Accessories are hidden during clips whose canvas differs from `idle` (jumps).

## Eat system (generic, no eating spritesheet)

`lib/logic/edibles.dart`: one row per item in `edibles` (`Food` enum is in `progress.dart`).

| Item | Sticker | Mode | Sound |
| --- | --- | --- | --- |
| beans | `can_open` | drain (empties from top) | chomp per step |
| pizza | `pizza_whole` | bite (circle notches) | chomp per step |
| dumpling | `dumpling` | bite | chomp per step |
| boba, hotchoco, matcha | `drink_*` | drain | one long `slurp` |

- `Director.eat(Edible)` holds the mascot, shows the sticker in front of him, one step per chomp (sticker pulses, bite disappears via `_BiteClipper` in `fx_layer.dart`), then a reaction: fart (rule below), or random burp / sigh.
- Fart rule: 3 meals in a row, or 40% on the 2nd. Rumble, then one of `fart1`..`fart4` at random, cloud image `fart_phoot.png` (mirrored so the cloud points away), fade.
- **Add a food**: PNG in `assets/items/` (transparent background), value in `Food` enum, row in `edibles`. The food sheet and gifts pick it up automatically. Stock is saved as a map (`stockOf`).
- `assets/sprites/eat_1_beans_12.png` is no longer used (wrong otter). Safe to delete.

## File map

```
lib/main.dart                   startup: loads data, audio, sprites, music, then runApp
lib/theme.dart                  Candy palette, text styles (Baloo 2, Nunito via google_fonts), sticker()
lib/screens/game_screen.dart    the game screen, banner, level-up card, header, stats
lib/data/lessons.dart           reads assets/data/lessons.json
lib/logic/deck_settings.dart    which lessons are selected (saved as JSON)
lib/logic/word_pool.dart        builds the word list (cumulative + dedupe rule)
lib/logic/game_controller.dart  rules: deal, known(), again(), rounds, events stream to the mascot
lib/logic/progress.dart         levels, accessories table, feathers, food stock, gifts, fart rule, saved progress
lib/logic/edibles.dart          the eat table (see above)
lib/mascot/sprite_library.dart  loads every assets/sprites/*_N.png strip
lib/mascot/mascot_controller.dart  mascot behaviour: peek, react, poke, blink, giggle
lib/mascot/director.dart        scenes: eating (any Edible), feather tickle
lib/widgets/swipe_card.dart     the card: tap, drag, fly-out, dust burst
lib/widgets/mascot_view.dart    positions the mascot behind the card, draws accessories
lib/widgets/sprite_player.dart  plays one strip frame by frame
lib/widgets/fx_layer.dart       food sticker with bites, fart cloud, HA HA, feather, AccessoryLayer
lib/widgets/tray.dart           level bar + feather / food / wardrobe buttons
lib/widgets/extras_sheets.dart  wardrobe and food sheets (food sheet lists all Food values)
lib/widgets/gingham.dart        background painter
lib/widgets/marelle_trail.dart  the 10 hopscotch squares
lib/widgets/settings_sheet.dart settings bottom sheet
lib/services/sfx.dart           sound effects (one low latency player per file; names list in AudioSfx.names)
lib/services/music.dart         background music
lib/services/store.dart         saved values: best, settings, music, progress
tool/*.py                       asset scripts
tool/anchors.html               drag accessories on the otter, prints numbers for the accessories table
tool/sheets/                    source art sheets for tool/slice_items.py
test/                           19 logic tests, run with flutter test
```

## Mascot sprites

Drop a PNG in `assets/sprites/`. No code change for most things.

- Name: `clipname_N.png`, N = frame count. One horizontal strip, equal frames, transparent background. Feet on the bottom edge, character centred. Keep the character the same drawn size as `idle` (every clip is scaled from the `idle` frame height).
- Files not ending in `_<number>.png` are ignored.

| Name starts with | Plays when |
| --- | --- |
| `idle` | resting loop (4 fps) |
| `idle_blink` | random blink every 3 to 6 s |
| `know_` | swipe right or tap (random, never one of the last two) |
| `again_` | swipe left (encouraging, never sad) |
| `poke_` | tap on the mascot |
| `poke_3_dizzy` | 5 pokes in 3 s (if it exists) |
| `streak_cheer` | every 5 known in a row, and round complete (if it exists) |

Current art: `idle_4`, `idle_blink_4`, `know_1_jump_10`, `know_2_woohoo_10`, `again_1_cheer_5`, `poke_1_wiggle_7`. Behaviour lives in `mascot_controller.dart`. After adding sprites or sounds, stop `flutter run` and start it again.

Not built yet: drag and drop, sleep (yawn, snore, wake by tickling; `snore.wav` already exists), per-frame accessory anchors, rare egg animations.

## Sounds

- Real sounds (mp3 from `/Users/macbook/Life/audios`) converted to wav in `assets/audio/` with ffmpeg: trim, silence cut at start, fade out 0.12 s, loudnorm, 22050 Hz mono. Caps: chomp 0.5, chompchomp 2.5, slurp 1.6, fart 1.6, giggle 1.3, sigh 2, burp 1.3, snore 3.5.
- Names in use: `chomp`, `slurp`, `fart1`..`fart4`, `burp`, `sigh`, `giggle` (tickle laugh), plus `note0`..`note9`, `again`, `boing`, `fanfare`, `cheer`, `levelup`, `rumble`, `munch`, `phoot` (old, unused).
- `chompchomp` and `snore` are registered but unused.
- New sound names must be added to `AudioSfx.names` in `sfx.dart`. Music: `assets/audio/bg_music_game.m4a`, volume in `music.dart`.
- Generated placeholder sounds: `tool/make_sounds.py`, `tool/make_sounds2.py` (superseded by the real ones for chomp, burp, sigh, slurp).

## Word lists

`assets/data/lessons.json`, lessons 3 to 16. Each entry:

```json
{ "id": "lecture17", "number": 17, "title": "Lecture 17",
  "words": ["syllable", "word", "la phrase"], "sentences": [], "text": [] }
```

- `words` are the cards. Add an entry and a chip appears in settings. Bulk import: `python3 tool/import_lessons.py new_lessons.txt`.
- Cumulative rule: a word already in an earlier selected lesson is not added again. "Il" and "il" are different words.

## Run, test, release

```bash
cd ~/Coding/marelle_des_mots
flutter pub get
flutter test
flutter run --release
```

`r` hot reload, `R` hot restart, `q` quit (only with plain `flutter run`).

**TestFlight upload** (current state: build `0.3.0+2` archived, upload in progress via Xcode Organizer):

1. Bump build number in `pubspec.yaml` (`+2` to `+3`). Every upload needs a new one.
2. `flutter build ipa --release`
3. Upload: `open build/ios/archive/Runner.xcarchive`, Xcode Organizer, Distribute App, App Store Connect, Upload, automatic signing. (Transporter is not installed; it is free in the Mac App Store and also works.)
4. App Store Connect, TestFlight: wait 10 to 30 min, add the build to a group.
5. External testers (friends, sister): External Testing group, add build, fill Test Information (contact email, privacy policy URL), Submit for Review (about a day the first time). Then they get an email invite, or use the Public Link.

**Public App Store**: needs a real app icon (still the default Flutter one), 6.9 inch screenshots, description, keywords, support URL, privacy policy URL, category, age rating, App Privacy "Data Not Collected". Kids category: no third-party analytics or ads, outside links need a parental gate.

## Gotchas we hit

- Free Personal Team registers the bundle ID and blocks the paid account. Use team `U245ZMWSNZ`.
- `exportArchive ... PLA Update available`: the Account Holder must accept the new agreement at developer.apple.com/account (and check App Store Connect Agreements). Until then no uploads and no distribution certificate. "No signing certificate iOS Distribution" went with it; Xcode creates it automatically afterwards.
- `Info.plist` has `ITSAppUsesNonExemptEncryption = false`.
- Mac disk full breaks builds: `rm -rf ~/Library/Developer/Xcode/DerivedData`, `flutter clean`, `brew cleanup`.
- Fonts (Baloo 2, Nunito) are downloaded on first online launch by `google_fonts`. Bundle them before a public release.
- JPG stickers have a white background: cut by flood fill from the borders (white above 232), then crop. Checkerboard-baked PNGs are cut with the same idea (low colour spread, light).
- Directional art (fart cloud) was mirrored by flipping the PNG file, not in code.

## To do

1. **Fix before April 2027 (App Store Connect warnings):** raise iOS deployment target 13.0 to 15.0 (`ios/Runner.xcodeproj` `IPHONEOS_DEPLOYMENT_TARGET` and `ios/Podfile` platform), and build with Xcode 27 / iOS 27 SDK once it is out.
2. App icon, privacy policy page (can live on sumiadiy.com), bundle fonts.
3. Mystery box (designed, not built, paused by choice): box button in the tray, shake, weighted outcome: 60% food or drink, 20% chili (fire from the mouth, red tint), 20% bomb (boom, soot face, spiky hair). Code overlays, no new otter art. Needs box, chili, bomb stickers and boom and fire sounds. Open question: replaces the 20-word gift or comes on top.
4. Sleep after about 20 s idle (yawn, snore, tickle to wake).
5. Tap the trail squares to revisit a word.
6. More accessories and a new necklace and jacket (needs good transparent art), more levels.
7. Redo the tickle art.

---

# Reuse for another game (for example the conjugation game)

Goal: new Flutter app, same mascot, same rewards, same look and sounds, different gameplay (converted from an HTML game).

## How to start (in a new chat)

1. Attach this `HANDOFF.md` and the game's single HTML file.
2. Say: "Build this HTML game as a Flutter iOS app, reusing the mascot and rewards engine from the handoff. Read the HTML first and propose the screen and rules before building."
3. Claude will need these files pasted (paste in one block with `cat`): `lib/logic/progress.dart`, `lib/logic/edibles.dart`, `lib/mascot/*.dart`, `lib/widgets/{fx_layer,tray,extras_sheets,mascot_view,sprite_player}.dart`, `lib/services/*.dart`, `lib/theme.dart`, `lib/main.dart`, `lib/screens/game_screen.dart`.

## Recommended approach: copy the project, then replace the game

```bash
cd ~/Coding && cp -R marelle_des_mots conjugaison && cd conjugaison && rm -rf .git build .dart_tool && git init
```

Then Claude renames the package (`pubspec.yaml` name, imports) and gives it its own bundle ID (new App Store Connect record, for example `com.biobrix.conjugaison`, never reuse `com.biobrix.marelle`). Assets (`assets/sprites`, `assets/items`, `assets/audio`) come along unchanged.

## What is reusable as is

- Mascot: `lib/mascot/*`, `sprite_library`, `sprite_player`, `mascot_view`, all `assets/sprites`.
- Rewards: `progress.dart` (known-count based levels, accessories, gifts, feathers, stock), `edibles.dart`, `tray.dart`, `extras_sheets.dart`, `fx_layer.dart`, all `assets/items`.
- Sound: `sfx.dart`, `music.dart`, all `assets/audio`.
- Look: `theme.dart` (Candy palette), `gingham.dart`, `marelle_trail.dart`, banner and level-up card in `game_screen.dart`.

## What is specific to the reading game (replace)

- `game_controller.dart`, `word_pool.dart`, `deck_settings.dart`, `data/lessons.dart`, `assets/data/lessons.json`, `swipe_card.dart`, `settings_sheet.dart` (lesson chips).

## The one hook the new game must call

The mascot and rewards react to game events, not to words. The new game controller only has to:

- emit the same `GameEvent` types (`known`, `again`, `roundComplete`) so `MascotController.onGameEvent` works;
- call `progress.onKnown()` once per correct answer (done in `game_screen.dart` `_onEvent`).

Everything else (levels, gifts, food, feathers, wardrobe, banner) then works unchanged. Map the HTML game's "correct answer" to `known` and "wrong answer" to `again`.

## Decisions to make with Claude in the new chat

- Is progress shared between the two apps (not possible across separate apps without extra work: keep it separate) or does each app start from zero? Recommended: separate, simple.
- Does the conjugation game keep the 10-square trail and rounds, or use its own structure?
- Should the starter food (3 beans + 3 pizzas) stay?
- Later option: move the shared engine into a local Flutter package used by both apps, so a fix lands in both. Only worth it once both apps are stable.
