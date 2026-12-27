# Plan

Status: the first brief is done. Gameplay update 1 (`docs/SPEC_UPDATE1.md`) is in progress.

## Gameplay update 1

1. [x] Paddle bounce audit and fix, bounce overlay (F6).
2. [x] 20 block materials, intro cards, "Klocki" page, block test level, `docs/blocks.png`.
3. [x] Chain reactions, effects, labels, sandbox (F7). STOP for the user's test.
4. [x] Rework the 30 levels and the generator, largest chain of each level (`docs/LEVELS.md`), new contact sheet.
5. [x] Shrinking arena.
6. [x] Robot voice.
7. [x] Final checks and the gift build.

Decisions:

- Side hits: a ball whose centre is above the paddle's middle is saved and lifted onto the paddle, lower is a miss.
- A caught ball keeps the angle of the place where it was caught, even if the paddle changes size.
- The anti-loop nudge follows a fixed pattern instead of a random side.
- A radius of 30 px reaches 10 neighbours: one to each side, two up and down, four diagonal.
- One speed effect at a time for each ball. A new one replaces the old one, and it fades back in 1.5 s.
- Only blocks that react count for "Reakcja x5!". Blocks that are just damaged do not.
- Fire and water leave materials without a rule alone. Explosions destroy, everything else gives one hit.
- A bell takes a hit from blocks with at least two left, so it never destroys. Bells set off other bells.
- Some pictures changed places so that materials arrive gradually: snowman 9, cake 10, lighthouse 14, cat 16, mushroom 28.
- Endless levels: gummy, glass or balloons fill whole colour zones; one of seven reactive groups (fuse, pool, wood, ice,
  lights, rockets, beach) starts at a block that is open from below. Its chain clears at most 40%. At most 6 materials.
- Shrinking arena, changed after the user's test: sideways only, three steps to 55% width, each after 4 s without a hit, from
  20% of the blocks (at most 16). Starts when any block is outside the 8 middle columns; otherwise the old help covers it.
  Blocks keep their row. The old help waits until the last step. A lost life keeps the small arena, a new try restores it.
- After the user's test: balls 20 px/s faster on every difficulty; level 1 has bigger blocks, 7 bombs, 4 promised multi-balls and no
  gummy (it now starts in level 4). Bot on level 1: 224 s before, about 70 s now.
  Bot on 1000 generated levels: 210 s on average with the ball alone (slowest 1055 s), 191 s with shrinking (slowest 418 s).
- Menu, asked for by the user: level selector (a level opens when the one before is beaten), endless mode open from the start
  with its own progress and a random seed for each player, difficulty moved to the settings and "Klocki" to the selector.
  The endless mode starts at the speed of level 1. After level 30 the reward screen leads to it. Points are shared.
- Speed: the hidden photo was 70% of a frame. Its blur now reads 8 points instead of 32, which looks the same: 3.5 ms to 1.9 ms
  a frame on the development PC. Simulation (0.02 ms) and blocks (0.1 ms) are not worth optimizing.
- Simple graphics, after the first start on grandma's laptop (no working graphics driver, very slow): the photo is drawn small, only when
  it changes, and merged with the blocks. Drawn by the processor alone at 1080p: 98 ms a frame before, 17-19 ms now, chain
  reactions 22 ms (cloud machine, 4 cores). Menus and reward photo stay in full resolution, about 32 ms. Not yet measured on the laptop.
- Balance 2, after "too easy": 20-60% more hits for each level (more blocks, plated edges, concrete 4, gold 3), drop chance 0.16 to 0.12.
  Checked with three simulated players (`tests/players.gd`). Levels 22, 23 and 28 were softened, fun comes before balance.
- Family jokes, asked for by the user, as good power-ups with weight 2 from level 1: mahogany weather (only visual), three huge picture
  balls (radius 17, 15 s) and fat print. The face is invented, the window and folder are our own drawings inspired by the old icons.
- After the first test on a real AYN Thor: the game fills nearly square screens (its second screen, 1240x1080, showed 640x360 before)
  and menus are up to 25% larger there. Nine new bad power-ups. The share of bad capsules is unchanged. Ebony became mahogany.
- After the second Android test: bad capsules from level 1 on (75% of their share there) and more often, the new ones most of all. Drop chance
  0.12 to 0.15, so good ones stay about as frequent. A golden question mark turns into anything, half good, half bad. Everything bad is violet
  instead of red. Wide and narrow last until the end of the level, in steps. Simulated players win as many levels as before.
- Robot voice: eSpeak NG 1.52.0 (GPLv3, which does not cover its output), only on the development PC. The WAV files are
  in the repo. Light ring modulation, echo and coarse steps. Other sounds are 6 dB quieter during speech.
  "Wielka reakcja!" is said once, at the tenth reaction. The voice follows the main volume.
- Final check: all tests pass. 1000 generated and 30 handmade levels finished with the ball alone, none stuck. Eight generated
  ones took 10 to 15 minutes; with the shrinking arena the same eight took 2.5 to 8. Gift .exe: played, won and saved.
  Frame times at 1080p: 4.2 ms on average, 99% below 9.2 ms, and one frame of about 35 ms when a photo loads.
- Chain bonus: 10 points for the second reaction, 20 for the third, and so on up to 200.

## Decisions

| Topic | Decision | Why |
|---|---|---|
| Playfield | Whole 640x360 screen, 24 px HUD strip on top, 8 px side walls | The photo fills the screen, HUD stays out of the way |
| Bricks | 26x14 grid of 24x12 px cells (624x168) from y=32; paddle near y=336 | Big readable bricks, about 130 px of open space |
| Loop | Input events applied on arrival; simulation in `_process`, sub-stepped by distance | Lowest latency, same speed at any refresh rate |
| Collision | Swept circle against rounded boxes; only the earliest hit counts; inner brick seams ignored | No tunnelling, no double hits |
| Bounce | Paddle hit offset sets the angle, up to 60 degrees from vertical; a minimum vertical angle is always enforced | Predictable, no near-horizontal flight |
| Loops | After several seconds without a brick or paddle hit, nudge the angle slightly | No endless loops off indestructible bricks |
| Mouse | Captured mode, adding relative motion to the paddle; released in menus and on focus loss | Reversal is a sign flip, so no jump; no Windows acceleration |
| Saves | `%APPDATA%\ArkanoidBabcia`, written to a temp file, then swapped, with a backup | Survives moving or replacing the game folder |
| Photos in development | Exported game reads `zdjecia` beside the .exe; editor reads `dev_photos/` | Real photos are never touched |
| Photo loading | Worker thread: decode, EXIF, downscale, blurred sides; next photo preloaded during play | No stutter |
| Wallpaper | Tiny windowless C# helper built with the compiler included in Windows, calling SystemParametersInfo | No console flash, no .NET build of Godot |
| Wallpaper framing | Compose the full photo over its blurred copy at screen size | Faces are never cropped |
| Sounds | GDScript generator writes WAV files kept in the repo | Python is not installed, none needed |
| HEIC | PowerShell script using the Windows image codecs | HEIF and HEVC extensions are already installed here |
| Text font | Own pixel font made by `tools/make_font.gd`, for all texts of the game | In Pixelify Sans "Graj" read as "Braj"; ours has clear letters and all Polish ones |
| Tuning | Defaults and ranges in `core/tuning.gd`, saved overrides in `tuning.cfg` | Sliders build themselves, the file is readable |
| Tests | Small own headless runner | No third-party addon |

Risk: captured mouse mode uses raw movement, so paddle speed can differ from the desktop
cursor. Tune at milestone 2; fall back to a confined hidden cursor if it feels wrong.

## Difficulty (starting values)

| | Łatwy | Normalny | Trudny |
|---|---|---|---|
| Ball speed, px/s | 170 | 210 | 250 |
| Paddle width, px | 88 | 72 | 60 |
| Lives | 5 | 4 | 3 |
| Negative share of drops | 30% | 40% | 50% |

## Power-up rules

- Catching the same effect again restarts its timer; it does not get stronger.
- Opposites cancel to normal: slow/fast, big/small.
- Paddle length: each capsule is one step, +25% or -20% of the normal width, until the end of the level, also after a lost ball.
  Limits: 0.6-1.75x, at least 36 px, at most 35% of the arena of the moment. At the limit the game says so.
- 15% of random drops are question marks. Caught, they turn into any power-up, half of them bad.
- Reversed and slippery replace each other; the newer one wins.
- Sticky, laser and piercing can be active together. A click releases a held ball before firing.
- Safety floor saves one ball, then disappears.
- Timed effects last 15 s; reversed controls 7 s with a warning in the last 1.5 s.
- Ball speed stays within 0.7-1.4x of the difficulty's base.
- Losing the last ball in play clears negative effects except a short paddle. A new level clears everything.
- Later levels: ball speed grows 0.6% per level up to level 30; bad capsules start at 75% of their share on level 1
  and reach their full share on level 12.
- Reward screen: the photo is full screen first, then shrinks to make room for the bar, so nothing covers it.
- Wallpaper: `tapeta.exe` (tools/tapeta.cs, compiled by the release script) sets a PNG made for the primary
  screen, whole photo over a blurred fill. Only the newest copy is kept in `%APPDATA%/ArkanoidBabcia/tapeta`.
- Album: 6 photos per page, each photo once. The placeholder and damaged files cannot be saved.
- Endless levels (`core/generator.gd`): the level number is the seed. Mirrored shapes, ten colour themes in a
  fixed order, budgets for two-hit and solid blocks that grow over 20 levels. `check()` rejects bad ones.
- Settings live in the save file. Older or damaged settings fall back to defaults without losing progress.
- Timers stand still while the ball waits on the paddle after a lost life.
- With at most 6 bricks left and 12 s without a hit: first a laser capsule drops, next time a brick breaks.
- Capsule labels are drawn behind the ball and the capsules.
- Good capsules are round with a light rim; bad ones are angular with a dark spiked rim. Green, violet, and a golden box for a surprise.

## Reveal

Clarity follows the share of destroyed bricks: vague up to 50%, recognisable at 60-70%, about
85% clear at the last brick, fully sharp on the win. The displayed value is smoothed.

## Milestones

1. [x] Setup, CLAUDE.md, plan. STOP.
2. [x] Playable slice plus Game Master mode (added at the user's request). Order: tuning data, collision core with tests, paddle and input, one level
   (flower), blur reveal, HUD, reward screen, basic sounds, export. "Zapisz zdjęcie" and
   "Ustaw jako tapetę" stay hidden until milestone 5. STOP.
3. [x] Power-ups, brick types, help for the last bricks, difficulty menu, autosave. Game Master: trigger any power-up.
4. [x] 30 levels, Game Master level picker, validator, autoplay bot clears each one, contact sheet. STOP.
5. [x] All reveal effects, photo pipeline, captions, Album, saving, wallpaper, HEIC script.
6. [x] Endless generator with 1000+ checked levels, visual polish, settings.
7. [x] Screenshots at all four resolutions, full test run, README, CZYTAJ.txt, release.

## Only the user can check

Input feel, sound, setting the real wallpaper, HEIC files from a real iPhone, and a first
start on grandma's laptop (Windows SmartScreen may warn, because the .exe is unsigned).

## Game modes (1.3.0)

Asked for by the user: Graj opens three modes. Simulated players (8 games each), levels reached on average:

| | Beginner | Medium | Pro |
|---|---|---|---|
| Arcade (30 levels) | 4.0 | 6.5 | 25.6 |
| Endless | 2.9 | 4.6 | 10.1 |

Decisions: a finished level gives one life back up to the starting number; leaving in the middle of a level restarts that level but
keeps lost lives lost; starting a new game puts the unfinished one into the table; tables are local, there is no online ranking.

## Automatic updates (1.1.0)

The user replaced "Fully offline" from the brief: the repository is public and the game updates itself from its releases, see `CLAUDE.md`.
Photos are always copied by hand.
Android updates itself as well: downloaded and checked by the game, installed by the system. Tested from start to finish in the emulator (Android 13).

## Android port (planned, asked for by the user)

Target: landscape, with the controller of handhelds such as the AYN Thor. Only its main screen is used.

1. Controller support, developed on Windows: done, tested with simulated input only, not yet with a real controller.
2. Windows-only parts (updater, wallpaper helper, full screen, files beside the .exe) behind one switch: done, `game/platform.gd`.
   Android's Back and the pause when the app is left are handled too. Photos are saved to Download on Android,
   because Godot cannot write to Pictures there.
3. Android export: arm64, landscape, immersive, icons, signing key kept outside the repository:
   a test APK with a debug key builds and its contents were checked. An x86_64 build of the same code
   ran in the emulator (Android 13, 1920x1080): menus, touch, a virtual USB controller, Back, Home, screen off, unplugging, saves, photos in
   the game's folder, saving a photo, the album. Not tested: the arm64 build itself, speed (the emulator reached about 20 FPS), sound. The key of the test
   versions stays for ever, so nobody has to uninstall. The user keeps it outside the repository; it must be kept safe, because an update with another key cannot be installed over the old version.
4. First test on the device: A/B order, right screen, 120 Hz, sound delay, sleep and resume, saves.
5. Photos: "Wybierz zdjęcia" in the settings copies a chosen folder into the game: done and tested in the emulator. An APK that contains real photos must never be published.
