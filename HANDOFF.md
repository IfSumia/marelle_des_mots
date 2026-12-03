# La Marelle des Mots: handoff

Flutter iOS flash-card reading app for a 6 year old (French). Word or phrase on a card, tap or swipe,
otter mascot reacts. Local folder `~/Coding/marelle_des_mots`, private GitHub repo `marelle_des_mots`.

To continue with Claude in a new chat: attach this file and say what you want to change.

## Identity

| Thing | Value |
| --- | --- |
| App name (App Store Connect) | La Marelle des Mots (changeable until release) |
| Bundle ID | `com.biobrix.marelle` (permanent) |
| SKU (UGS) | `marelle-des-mots-1` (permanent) |
| Apple team | Biobrix, Team ID `U245ZMWSNZ` (paid). `8BWC9DRLZC` is the free Personal Team: never use it |
| Version | `pubspec.yaml` `version: 0.3.0+1` (name+build number) |

## What the app does

- Deck is built from the lessons chosen in settings (gear, top right). Default: cumulative up to lesson 3.
- Tap card or swipe right = known. Trail of 10 squares fills, one marimba note per square (rising scale).
- Swipe left = "encore": soft bubble sound, word comes back 3 to 6 cards later, streak resets.
- 10 known words = round complete overlay, then continue.
- Stats: words read, current streak, best streak (best is saved on the phone).
- Mascot (otter) hides behind the card, peeks out at random, reacts to every swipe, can be poked.
- Background music loops, on by default, switch in settings. Pauses when app is backgrounded.
- Pink gingham background, cream sticker-style cards.

## File map

```
lib/main.dart                   startup: loads data, audio, sprites, music, then runApp
lib/theme.dart                  Candy palette, text styles (Baloo 2, Nunito via google_fonts), sticker()
lib/data/lessons.dart           reads assets/data/lessons.json
lib/logic/deck_settings.dart    which lessons are selected (saved as JSON)
lib/logic/word_pool.dart        builds the word list (cumulative + dedupe rule)
lib/logic/game_controller.dart  rules: deal, known(), again(), rounds, events stream to the mascot
lib/mascot/sprite_library.dart  loads every assets/sprites/*_N.png strip
lib/mascot/mascot_controller.dart  mascot behaviour: peek, react, poke, blink
lib/widgets/swipe_card.dart     the card: tap, drag, fly-out, dust burst
lib/widgets/mascot_view.dart    positions the mascot behind the card
lib/widgets/sprite_player.dart  plays one strip frame by frame (timer, paused in background)
lib/widgets/gingham.dart        background painter
lib/widgets/marelle_trail.dart  the 10 hopscotch squares
lib/widgets/settings_sheet.dart settings bottom sheet
lib/services/sfx.dart           sound effects (one low latency player per file)
lib/services/music.dart         background music
lib/services/store.dart         saved values: best, settings, music, progress
lib/logic/progress.dart         levels, accessories table, feathers, food, fart rule, saved progress
lib/mascot/director.dart        scenes: feeding (with fart), feather tickle
lib/widgets/fx_layer.dart       food, fart cloud, HA HA, feather, and accessories drawn on the otter
lib/widgets/tray.dart           level bar + feather / food / wardrobe buttons
lib/widgets/extras_sheets.dart  wardrobe and food sheets
tool/*.py                       asset scripts (see below)
tool/sheets/                    source art sheets for tool/slice_items.py
assets/items/                   item art (accessories, food, fart, feather), one PNG each
test/                           12 logic tests, run with flutter test
```

## Word lists

`assets/data/lessons.json`. Lessons 3 to 16. Each entry:

```json
{ "id": "lecture17", "number": 17, "title": "Lecture 17",
  "words": ["syllable", "word", "la phrase"], "sentences": [], "text": [] }
```

- `words` are the cards (syllables + words and phrases). Add an entry and a chip appears in settings. No code change.
- `sentences` and `text` are stored but unused (too long for a card). Idea: a reading mode.
- Bulk import from the `syllables / words_and_phrases / sentences / text` format:
  `python3 tool/import_lessons.py new_lessons.txt`. Same lesson number replaces the old one.
- Cumulative rule: a word already in an earlier selected lesson is not added again. Repeats inside one lesson are kept. "Il" and "il" are different words.
- Possible typos in source data left as is: `pér`, `për` (lecture 10), "Siam frappe à appelé Kit" (lecture 14 text).

## Mascot: adding animations

Drop a PNG in `assets/sprites/`. No code change for most things.

**File format**
- Name: `clipname_N.png` where N is the frame count. Example `know_3_dance_8.png` = clip `know_3_dance`, 8 frames.
- One horizontal strip, equal width frames, transparent background.
- Feet on the bottom edge of every frame, character centred. Taller frames (jumps) extend upward, that is fine.
- Keep the character at the same drawn size as the `idle` strip: every clip is scaled using the `idle` frame height as reference.
- Files not ending in `_<number>.png` (for example `idle_6_anchors.png`) are ignored.

**What triggers what (by name prefix)**

| Name starts with | Plays when |
| --- | --- |
| `idle` | resting loop (4 fps) |
| `idle_blink` | random blink every 3 to 6 s while visible |
| `know_` | swipe right or tap. Random, never one of the last two used |
| `again_` | swipe left. Keep these encouraging, never sad |
| `poke_` | tap on the mascot |
| `poke_3_dizzy` | 5 pokes within 3 s (if the file exists) |
| `streak_cheer` | every 5 known in a row, and round complete (if it exists) |

Other names load fine but nothing plays them yet. Loop flags already exist in `sprite_library.dart` for `peek_hold`, `drag_dangle`, `sleep`, `tickle_*`. Frame rate is 10 fps, 4 for `idle` and `sleep` (`fpsFor`).

**Current art**: cut from the otter sheet by `tool/slice_otter_sheet.py`: `idle_4`, `idle_blink_4`, `know_1_jump_10`, `know_2_woohoo_10`, `again_1_cheer_5`, `poke_1_wiggle_7`. Replace with your own whenever.

**Behaviour lives in `mascot_controller.dart`**: presence (hidden, peeking at 55% height, up = standing on the card edge), random peek every 6 to 12 s, hide after 1.5 to 4 s. To make a new event play a clip, add a case in `onGameEvent` or a method like `poke()`.

**Not built yet** (designed in the Docs brief "Mascot sprite sheet brief"): drag and drop, feather tickle (`tickle_head/belly/feet`), yawn/sleep/wake after 15 s idle, levels and accessories (anchor dots), `ear_listen`, rare egg animations, peek strips with front hands.

After adding sprites or sounds, stop `flutter run` and start it again (new assets need a rebuild, hot reload is not enough).

## Levels, accessories, food, tickle (v0.3)

- Known words (lifetime, saved) give levels at 10, 25, 45, 70, 100, 140, 190 (`levelThresholds` in `progress.dart`).
- Each level: one accessory (auto worn), +1 beans, +1 pizza. Rewards in `levelRewards`.
- One feather per 10 known words (max 5). Feather button: 10 s tickle mode, drag a finger over the otter, he giggles, "HA HA" bubble.
- Food button: beans (can closed, open, spoon, empty) or pizza (whole, half, crusts). The `eat_*` clip plays. 3 meals in a row (or 40% on the 2nd) ends with rumble, PHOOT, cloud fades.
- Wardrobe button: tap to wear or remove (one per slot).
- Accessory positions: table `accessories` in `progress.dart` (cx, bottom, width in idle frame pixels, 94 x 104). Tune by eye.
- Accessories are hidden during clips with a different canvas height than `idle` (jumps) and during `eat_*`.
- Add an accessory: drop `assets/items/<id>.png`, add a row in `accessories`, add its id to `levelRewards` (or any new rule).
- Re-cut item art from the sheets: `python3 tool/slice_items.py --preview out.png` (cell boxes at the top of the script).
- Sounds added: munch, giggle, rumble, phoot, levelup (`tool/make_sounds.py`).
- Known art gaps: eating strip otter wears the blue hat and is a different (brown) otter than `idle`; unused cut art: `pizza_bite/chew/last`, `tickle_*` hands, `cool_set`, `jacket_glasses`.

## Sounds and music

- `tool/make_sounds.py` regenerates `assets/audio/*.wav`: `note0` to `note9` (marimba, pentatonic), `again`, `boing` (poke), `fanfare`, `cheer`.
- To use your own sound, replace the wav with the same name. New sound names must be added to `AudioSfx.names` in `sfx.dart`.
- Music file: `assets/audio/bg_music_game.m4a`. Volume in `music.dart` (`volume = 0.25`).
- Your source sounds: `/Users/macbook/Life/audios/` (bubblepop, doublebubblepop, bubblerise, ...). Unused so far.

## Theme

Colours in `lib/theme.dart` (`Candy`). Gingham tile size and stripe opacity in `lib/widgets/gingham.dart`. Card look in `swipe_card.dart` (`_buildCard`).

## Run and test

```bash
cd ~/Coding/marelle_des_mots
flutter pub get
flutter test
flutter run
```

In the `flutter run` terminal: `r` hot reload, `R` hot restart, `q` quit. Do not put `# comments` after commands in zsh (they get passed as arguments).

First install on a phone: Settings, General, VPN & Device Management, trust the developer. Developer Mode must be on.

If Claude sends a zip of changes: `unzip -o ~/Downloads/marelle_update.zip` from the project folder. It does not touch `ios/`.

## Release to TestFlight

1. Bump the build number in `pubspec.yaml`: `0.3.0+1` becomes `0.3.0+2`. Every upload needs a new build number.
2. Build and upload:

```bash
cd ~/Coding/marelle_des_mots
flutter build ipa --release
xcrun altool --upload-app -f build/ios/ipa/*.ipa -t ios -u APPLE_ID_EMAIL -p APP_SPECIFIC_PASSWORD
```

3. App Store Connect, app, TestFlight tab: wait 10 to 30 min for processing, then add the build to an internal group.
4. iPhone: TestFlight app, Install or Update.

Alternative to altool: drag `build/ios/ipa/*.ipa` into the Transporter app.

**App-specific password**: account.apple.com, Sign-In and Security, App-Specific Passwords. Not your Apple ID password. Store it in a password manager, never in the repo. Optional keychain storage so you never type it again:

```bash
xcrun altool --store-password-in-keychain-item AC_PASSWORD -u APPLE_ID_EMAIL -p APP_SPECIFIC_PASSWORD
xcrun altool --upload-app -f build/ios/ipa/*.ipa -t ios -u APPLE_ID_EMAIL -p @keychain:AC_PASSWORD
```

**External testers (friends)**: need Beta App Review (about a day). Provide a short test description, contact email, privacy policy URL (the app collects nothing). Then share the public TestFlight link.

**Public App Store**: needs icon (1024 px, no transparency), screenshots, privacy answers, age rating. Consider the Kids category: no third-party analytics or ads (there are none), and any outside link needs a parental gate.

## Gotchas we hit

- Signing with the free Personal Team registers the bundle ID there and blocks the paid account. Project must use team `U245ZMWSNZ`.
- `ios/Runner/Info.plist` has `ITSAppUsesNonExemptEncryption = false` to skip the export compliance question.
- `ValueListenable` needed `import 'package:flutter/foundation.dart'`.
- `num.clamp` needs `.toDouble()` where a double is expected.
- Mac disk full breaks builds: `rm -rf ~/Library/Developer/Xcode/DerivedData`, `flutter clean`, `brew cleanup`.
- Fonts (Baloo 2, Nunito) are downloaded on first online launch by `google_fonts`. Bundle them before sharing widely.
- App icon is still the default Flutter one. Replace before any public release.

## Ideas, not started

- Rename the app after the mascot (check the App Store for free names). Icon label can differ from the store name (`CFBundleDisplayName` in Info.plist).
- Drag, feather tickle, sleep, levels and accessories (see Docs brief).
- Reading mode for `sentences` and `text`.
- Spoken audio per word (record or generate one file per card).
- Bundle fonts, proper app icon, privacy policy page.

## Next session: backlog (from playing v0.3 on the phone)

Status: v0.3.0 committed and pushed (`2fda1ae`), uploaded to TestFlight. Works on the phone.

1. **Accessories look bad.** Necklace art is a blob, glasses sit too high, others rough. Redraw the art, then tune the position table `accessories` in `lib/logic/progress.dart`.
2. **Accessories vanish during jumps and flips.** Today they are hidden on any clip whose canvas differs from `idle`. Fix: per-clip, per-frame anchor points (head, face, neck, body, back, hand, plus optional rotation) stored in a JSON file next to each strip, read by `AccessoryLayer`. Needs the anchor editor (item 6).
3. **Eating strip does not match the otter.** It is a brown otter with a baked-in blue hat; the idle otter is cream. Redraw the eating frames with the same otter, no hat, and let the accessory layer add the hat.
4. **Tap the trail squares to go back to a word.** Keep a history of the words shown this round; tapping square N shows that word again (view only, no score change), then return to the current word. Left swipe stays "encore".
5. **Replace the "Bravo" full-screen stop at 10 words.** Make it non-blocking: trail squares sparkle, otter cheers, small auto-dismissing banner near the top (about 1.5 s), trail resets with an animation. No overlay, no tap needed. Open question: also make the level-up card lighter?
6. **Animation tool.** Small local HTML page (no install): load a strip, fixed-size window, scrub frames with arrow keys, drag anchor dots per frame, nudge positions, preview playing, export the anchors JSON. Existing options for drawing frames: Aseprite (paid, exports sheets + JSON), LibreSprite (free), Pixelorama (free), Piskel (free, in browser).
7. **Small:** raise iOS deployment target from 13.0 to 15.0 before April 2027 (Apple warning 90068), app icon, bundle fonts, privacy policy for external testers.
