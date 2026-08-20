# Lucky Spark

A neon arcade survival runner built with Flutter for Android. You steer a golden
coin down a three-lane neon track, dodge obstacles, collect coins and special
symbols, fill the **Lucky Charge** bar and unleash **Lucky Burst**.

- **Package / application id:** `com.luckyspark.luckysparkgame`
- **Language:** English only
- **Orientation:** portrait everywhere; the loading screen also supports
  landscape
- **Connectivity:** the entire game runs offline

## Running the project

```bash
flutter pub get
flutter run
```

Launcher icons are generated from `assets/icon/` with:

```bash
dart run flutter_launcher_icons
```

## Gameplay

| System | Behaviour |
| --- | --- |
| Movement | The coin runs forward automatically. Swipe left/right or tap the left/right half of the screen to change lane. |
| Lucky Charge | Coins, clovers, stars, fruit, berries and crystals fill the bar. Crystals give the largest boost. |
| Lucky Burst | A full bar triggers invincibility, a coin magnet, doubled coin value and shattering of weak obstacles for ~5s (extendable via upgrades). |
| Spark Streak | Grows when dodging obstacles, passing energy rings and collecting pickups; a crash resets it. It multiplies the end-of-run reward. |
| R symbol | Grants a shield that absorbs one collision. |
| Power-ups | Magnet, Shield, Spark Boost, Golden Rush and Slow Pulse, each on its own timer. |
| Zones | Neon Garden → Ruby Circuit (500 m) → Star District (1500 m) → Golden Core (3000 m), each faster and denser. |
| Progression | Coins buy seven permanent upgrades plus a cosmetic coin skin. Everything is stored locally. |

## Project layout

```
lib/
  main.dart                 App entry, theme, orientation policy
  core/
    theme.dart              Neon palette, buttons, panels
    game_data.dart          Persistence, upgrades, zones, achievements
    sprites.dart            Sprite registry and down-scaled image decoding
    audio.dart              Pooled low-latency sound effects
  game/
    engine.dart             Simulation: spawning, collisions, charge, burst
    painter.dart            2.5D perspective renderer (CustomPainter)
  screens/
    loading_screen.dart     Real-progress loader (portrait + landscape)
    main_menu_screen.dart   Hub with profile, balance and navigation
    zone_select_screen.dart Zone picker with unlock requirements
    game_screen.dart        Game loop host, HUD, pause and result overlays
    shop_screen.dart        Permanent upgrades
    cosmetics_screen.dart   Coin skins
    achievements_screen.dart Stats and awards
    profile_screen.dart     Player name and avatar (camera or gallery)
    settings_screen.dart    Sound, links, progress reset
    tutorial_screen.dart    How to play
    info_screen.dart        Privacy Policy / Support WebView
    offline_pages.dart      Bundled offline copies of those two pages
  widgets/common.dart       Shared background, header, avatar, coin balance
```

## Implementation notes

**Loading is honest.** The progress bar is driven by the actual initialization
pipeline — preferences, the audio engine, decoding every sprite, and warming up
the menu images. Each stage reports real progress, the bar only advances toward
values that have already been reached, and 100% is pinned explicitly once every
task has returned, so it cannot stall just short of the finish.

**The WebView is informational only.** It is used exclusively for the Privacy
Policy and Support pages. The live pages are loaded when a connection exists;
on any main-frame error, HTTP error or an 8 second timeout the bundled offline
copy in `offline_pages.dart` is rendered instead. Both variants are forced to
black text on a white background via injected CSS, and a retry button reloads
the online version.

**Rendering and memory.** Sprites are decoded once at start-up at reduced
resolutions (sets 512 px, single objects 340 px, backgrounds 640 px) to keep
texture memory reasonable on low-end devices. The renderer draws the required
sub-rectangle of each multi-object "set" asset rather than shipping duplicate
files.

**Profile photos** are picked with `image_picker` from the camera or the
gallery, copied into the app's documents directory and referenced by path. They
never leave the device and can be removed from the profile screen.

## Assets

Artwork and audio live in `assets/`:

- `Lucky_Spark_gameplay_assets/` — characters, collectibles, obstacles, effects,
  zone backgrounds
- `Lucky_Spark_sounds_assets/` — interface and gameplay sound effects
- `LS_Scene_Frames/` — brand logo and the loading / offline / notifications backdrops
- `icon/` — adaptive launcher icon foreground and background
