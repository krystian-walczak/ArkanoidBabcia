# ArkanoidBabcia

Arkanoid-style brick breaker for Windows, a surprise gift for the user's grandma.
Clearing bricks reveals a family photo. Godot 4.8 standard build, typed GDScript.

- `docs/SPEC.md`: the user's full brief. It is the authority; read the relevant section before each milestone.
- `docs/SPEC_UPDATE1.md`: gameplay update 1 (materials, chain reactions, arena, voice). It changes the first brief
  where they differ. Commit after each part, stop after part 3.
- `docs/PLAN.md`: architecture decisions, tuning rules, milestone status. Keep it up to date.

Priorities when they conflict: 1. snappy low-latency controls, 2. readable and forgiving
for an elderly player, 3. the reveal feels like a reward, 4. authentic 16-bit look.

## Hard rules

- Never open, list, commit or upload the real photo folder (`zdjecia/`). Develop only with
  generated placeholders in `dev_photos/`.
- The game works offline. The only networking code is `game/updater.gd`, which the user asked for: it reads the public GitHub
  releases and downloads a newer version. Never add telemetry, accounts or anything that sends data about the player.
- The repository is public, history included. Before every push check that it holds no photos, private data or secrets.
- Windows, portable: unzip and run. No installer, no admin rights. An Android version for handhelds with a controller is in progress,
  see `docs/PLAN.md`. It must not change anything on Windows.
- No background music, sound effects only.
- Original art and sound only. Nothing copied from Arkanoid or Sega games.
- No RigidBody2D, physics materials or engine-driven bounces.
- Player-facing text in Polish with correct plurals. Code, comments and docs in English.
- No instant-death power-up. Progress and unlocked photos are never lost.
- Bad or missing photos and failed saves must never crash the game.
- Never claim something works without testing it. List what needs a check by hand.
- Commit after each milestone. Stop for the user after milestones 1, 2 and 4.

## Commands (PowerShell, from the project root)

    $godot = "C:\Apps\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe"
    & $godot --headless --path . --import                                  # after adding assets or a class_name
    & $godot --headless --path . --script res://tests/run_tests.gd        # simulation and data tests, exit code 0 = pass
    & $godot --headless --path . --script res://tests/paddle_test.gd     # paddle audit
    & $godot --headless --path . --script res://tests/material_test.gd   # materials and reactions
    & $godot --headless --path . --script res://tests/arena_test.gd      # shrinking arena
    & $godot --path . --script res://tests/block_screens.gd -- C:/some/folder 1920x1080   # materials, cards, chains
    & $godot --headless --path . --script res://tests/gm_test.gd          # real scene, keys, mouse, Game Master
    & $godot --headless --path . --script res://tests/platform_test.gd    # the Android branch, simulated on Windows
    & $godot --headless --path . --script res://tests/pad_test.gd         # controller; with a window and "-- C:/folder 1920x1080" also pictures
    & $godot --headless --path . --script res://tools/make_dev_photos.gd   # fill dev_photos/ (not in Git)
    & $godot --headless --path . --script res://tests/photo_test.gd       # photos, saving, Album; needs a build first
    & $godot --path . --script res://tests/photo_screens.gd -- C:/some/folder 1920x1080   # reward, Album, effects.png
    & $godot --path . --script res://tests/screenshots.gd -- C:/some/folder 1920x1080
    & $godot --path . --script res://tests/benchmark.gd                   # frame times, run it alone
    & $godot --path . --script res://tests/profile.gd -- 22                  # where the frame time goes, run it alone
    & $godot --path .                                                      # play
    & $godot --editor --path .                                             # editor
    powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -GameMaster   # omit -GameMaster for the gift

Release: raise `config/version` in `project.godot`, commit, run `tools/build_release.ps1` and `tools/make_zip.ps1 -Version 1.1.0` (never contains
photos), test the zip, then `gh release create v1.1.0 <zip>`. Every installed game then updates itself, so publish only tested builds.
Tag, `config/version` and zip name must match, or the updater ignores the release.

Building in the cloud (Linux) works too: `--export-release Windows` with the official templates gives the same files, `tapeta.exe` comes from the last
release while `tools/tapeta.cs` is unchanged. Wine can test it, also a real update from an old version: start it with a clean environment (`env -i`)
and a virtual display. Ubuntu's Wine 9 crashes in `VirtualProtect` at the start of Godot games, a fault of that Wine, not of the game.

Level overview: `--script res://tools/contact_sheet.gd -- C:/full/path/docs/levels.png` (needs a window). Add a first level
number, such as 31, to see generated ones.
Chains of every level: `--headless --script res://tools/chain_report.gd`; its table is in `docs/LEVELS.md`. The rules for
levels (at most 6 materials, reachable chain of 3 or more, 36% limit except 10, 20 and 30) are tests: `_chains_a` to `_c`.
`tests/bot_marathon.gd -- 30 100 random` plays generated levels, with `random` like the endless mode: start ten parts in parallel for 1000 levels.
`tests/players.gd -- noob 0 8 12` plays levels like a noob, medium or pro with all power-ups, lives and help; run parts in parallel and compare
before and after any balance change. Averages wanted: noob about 70% won, medium 90%, pro 95%, and no wait above a minute.
Levels may use bigger blocks: `r = #ff3048 2x2`. All their cells are drawn in the grid. `extra balls: 4` promises multi-balls.
In code a block is stored under its top left cell; `sim.anchor(cell)` finds it from any of its cells, `cells_of` lists them.
Only `Materials.STRETCHES` may have uneven sizes. Bricks are twice as wide as tall, so a picture 14 rows high should be about 8-14 cells wide.
Never shield bricks from below with a wide row of solid ones.

Run slow checks in parallel: `run_tests.gd -- _test_name ...` runs only those tests, and
screenshots take one size per process.

Test the .exe from a folder outside the project, with `APPDATA` set to a temporary folder so the real save stays
untouched. `-- --gm --bot` makes it play by itself. `--write-movie` needs an absolute path: a relative
one crashes the exported game.
Godot can print errors and still exit with 0, so check output for `SCRIPT ERROR` and `ERROR`.

## Architecture

- `core/`: pure simulation with no nodes or rendering (ball, paddle, bricks, effects). Takes
  input and a time step, returns events. Everything here is testable headless.
- `game/`: nodes that feed input to the simulation and draw its state and events.
- `ui/`: menus, HUD, reward screen, Album. `photos/`: loading, EXIF, reveal shaders, saving.
- `core/generator.gd`: levels of the endless mode. In `main.level_index`, 0-29 are handmade levels and `Generator.FIRST` (30)
  and up are endless ones. `save.unlocked` counts beaten handmade levels, `save.endless` all endless boards ever beaten
  (it picks the next photo). Tests start the first level with `_on_chosen("continue")`; `play` opens the menu of modes.
- `core/game_run.gd`: one attempt in the arcade (30 levels, open after level 30) or endless mode. `main.run` is null in the level mode.
  Lives and points carry over; it is saved after every level and lost life. `core/leaderboard.gd`: top 10 per mode, only on this computer.
  A result is stored the moment an attempt ends, the name screen only renames it.
- The endless mode must stay the hardest: `sim.heat` (0 to 1, `Tuning.endless_heat`) makes the ball faster, the paddle narrower,
  capsules rarer and worse. Check with `tests/players.gd -- noob arcade 0 4` and `endless`: levels reached must be fewer than in arcade.
- `core/powerups.gd`: power-up list, drop weights and labels. `core/save_game.gd`: autosave with backup.
- `data/`: `levels/*.txt` (a palette colour can be followed by a material), `test_level.txt` and `tuning.cfg` (values saved from Game Master mode).
- `core/tuning.gd`: every tuning value with its default and range.
- `tools/`: sound generator, placeholder photos, contact sheet, HEIC converter, wallpaper helper.
- `tests/`: headless tests and the autoplay bot.

Layers, back to front: native-resolution photo, 640x360 gameplay SubViewport at integer
scale with nearest filtering, native-resolution UI.

## Simple graphics

- Grandma's laptop drew without a graphics driver ("Microsoft Basic Render Driver"), so the processor fills every pixel.
  `main.simple` draws the hidden photo at 640x360, only when it changes, inside the game viewport, which is then copied to the screen once.
  The winning photo uses the same small picture, stretched over the whole window (`_small_wide`), until the sharp one takes over.
- "Grafika" in the settings: automatic, full, simple (`save.graphics`). Automatic uses the adapter name (`SOFTWARE_ADAPTERS`) and
  switches after `slow_frame_time` seconds of slow frames. "Simple graphics" in the F1 panel switches it for a test.
- Picture and speed tests use the full look, or the simple one with the environment variable `GRAPHICS=simple`. Check both after a change.
- A Linux machine without a graphics chip (`xvfb-run`, llvmpipe) is a good stand-in for that laptop. Never fill the whole screen
  more often than needed: there a full-screen layer costs 5-10 ms and the full blur 70 ms.

## Game Master mode

Developer panel (F1) with live sliders, bot, and shortcuts F2-F8. Always on when run from Godot.
In the exported game it needs a file named `gamemaster.txt` beside the .exe, or `-- --gm`.
Save writes `data/tuning.cfg` in development, or `tuning.cfg` beside the .exe, which overrides it.
Every new feature adds its tuning values and a way to trigger it here. Never ship `gamemaster.txt`.
Tests that open the real scene must set `main.save.path` and `main.show_intros = false` first, or they overwrite the player's save.

Tests that open the real scene also set `main.pictures_folder` and `main.wallpaper_arguments = ["--check"]`,
so they never touch the real Pictures folder or wallpaper.

## Materials and reactions

- `core/materials.gd`: one row for each block material. A new one needs a row, a drawing in `game/block_art.gd`, a
  sound `m_<id>` in `tools/make_sounds.gd` and a debris kind. `docs/blocks.png` comes from `tools/block_sheet.gd`.
- `core/reactions.gd`: table "trigger > material: result" plus one queue with its own clock. Add rules to the table,
  not special cases. A block activates once per chain, so every chain ends.
- `plated` is the tinted block with two hits: the plate falls off, then it looks and acts like a classic one. Use it for tougher pictures.
- After `dry_help_after` seconds without a hit a laser falls and the ball turns a little, or a resting paddle could loop it for ever.
- All damage goes through `GameSim.damage()` and `remove()`. Reactions never touch the ball, paddle or lives.
- Level files: `x = #e8384f glass`, or just `x = wood` for materials with a fixed colour.
- Every material must stay recognisable without colour. No full-screen flashes or strobing.
- F7 opens the sandbox: place blocks with the mouse, right click sets them off.

## Shrinking arena

- The walls of the moment are `sim.wall_left` and `wall_right`; `LEFT` and `RIGHT` are only the full arena. It shrinks
  sideways only, and blocks gather in the middle columns without leaving their row.
- A step gives the remaining blocks new cells at once; `Block.offset` glides to zero on the same clock as the walls.
  Use `GameSim.block_rect(cell, block)` for the place of a real block, `cell_rect` only for an empty cell.
- F8 thins out the level and shrinks. `tests/arena_test.gd` runs in parts, `tests/arena_screens.gd -- out.png 6` draws it.

## Robot voice

- `core/voice_lines.gd` has the texts. `tools/make_voices.gd` turns them into `assets/voices/*.wav` with eSpeak NG, then
  run `--import`. The game only plays the files. `Sfx.speak(id)` plays one line at a time and lowers the "Effects" bus.
- A new power-up needs a line. The `_voices` test checks files and lengths. "Voice >" in the F1 panel plays them in turn.

## Logo

- `tools/make_logo.gd` draws the brick tulip: `assets/logo.png` (main menu) and `assets/icon.png` (the .exe). Then run `--import`.
- The title on screen is "Babci Arkanoid". File, folder and repository names stay `ArkanoidBabcia`: updates and saves depend on them.

## Font and family jokes

- `assets/fonts/babcia.ttf` and `babcia_bold.ttf` are our own pixel font, drawn as text in `tools/make_font.gd`. After a change
  run the tool, then `--import`. `_font_glyphs` checks that every character in the scripts and levels exists.
  Developer texts (F1 panel) keep Godot's font. Letters missing in captions also come from it.
- Joke power-ups: `mahogany` (weather, `game/weather.gd`, between photo and texts), `serial`, `windue`, `foerter` (balls twice as large as
  `big`, drawn by `Art.joke_ball`) and `print` (all texts fat and larger, `Screens.set_text_scale`). Font sizes use `_fs`, other sizes `_px`.
- Pranks, as bad power-ups: `crooked` (tilts the screen), `papers` (falling to-do lists) and `sleepless` (swapped colours) live in
  `game/pranks.gd` and never touch the simulation or the menus. `main.gd` applies tilt and colours in `_update_pranks`.
- `drunk`, `draught` and `hiccup` bend or speed up the flight in `GameSim._bend_flight` and `ball_speed`, never in the last
  `straight_before_paddle` pixels above the paddle. The ball never turns between up and down, so levels always end.
- A new voice line goes to `VoiceLines.NOT_RECORDED` until `tools/make_voices.gd` has made its file.
- `Main.game_factor`: whole scales if they fill 90% of the possible size, otherwise a fraction with `game/picture.gdshaderinc`.
  `_dress_picture` picks the plain, faster material whenever it is enough.
- `wide` and `narrow` are not timed effects: they change `GameSim.paddle_steps` until the end of the level. `paddle_width()` has the limits.
- `PowerUps.SURPRISE` is in neither list and not in `all()`. `GameSim.apply` turns it into another one. Colours of good and bad: `Art.GOOD`, `Art.BAD`.
- `PowerUps.GROUPS`: only one effect of a group is active. `tests/joke_screens.gd -- C:/folder 1920x1080` takes pictures of them.

## Paddle bounce

- `GameSim._paddle_contact` is the only contact rule and `_paddle_direction` the only place that picks an angle.
- The hit position at the exact moment of contact decides the angle. Paddle speed, frame rate and the incoming
  angle never do. A ball within `paddle_reach()` is saved until its centre is `paddle_save_depth` below the top.
- F6 shows the contact point and both angles. `tests/paddle_test.gd` audits it: run its parts in parallel.

## Conventions

- Tabs, static types everywhere, `snake_case` files.
- Gameplay runs in `_process` with sub-steps, never `_physics_process`.
- The reveal photo goes only into the shader parameter, never into the TextureRect itself: the node's
  filter would win and disable the mipmaps that hide the photo.
- Simulation uses floats; snap to pixels only when drawing.
- No magic gameplay numbers in code: they go in `core/tuning.gd`. An `@export_range` value there
  gets a Game Master slider automatically.
- Android build: `$godot --headless --path . --export-debug Android release/android/ArkanoidBabcia.apk`. Android updates itself too, see below. Needs the Android templates of the
  same Godot version, and in Godot's editor settings the paths of JDK 17 and of an Android SDK with platform 36, build-tools 36.1.0 and
  platform-tools. arm64 only. Permissions: internet and asking to install packages, both only for the updater. Godot ignores unknown names in
  `export_presets.cfg` silently: check the finished APK with `aapt2 dump badging`. Always sign with the one key that the user keeps outside
  the repository (certificate SHA-256 `8c77e61f...`): with another key no installed game can be updated. Raise `version/code` for every APK given away.
- `game/platform.gd` is the only place that asks which system this is: updater, window, wallpaper, mouse capture and the folder for photos,
  `tuning.cfg` and `gamemaster.txt`. Try the Android branch on Windows with `-- --mobile` (development only).
- `photos/photo_import.gd` (Android only): "Wybierz zdjęcia" in the settings opens the system's folder picker and copies the photos into
  `user://zdjecia`. Copies go to `zdjecia_nowe` first and replace the old ones only when complete; `recover()` cleans up at the start.
  Godot cannot list a folder chosen there, so `list()` asks Android through `JavaClassWrapper`. HEIC is not supported.
- `game/gamepad.gd` holds the state of the controller, `main._pad_event` acts on it. All face and shoulder buttons fire; in menus A chooses
  and B goes back (`save.swap_ab` swaps them, for handhelds that report them the other way round). Triggers are not used.
- Buttons in `ui/screens.gd` register in `_actions` and get the focus only while the controller is in use. `Screens._first_action` says where
  the frame starts. `pad_test.gd` checks that every button of every screen can be reached: add new screens to its list.
- Input actions: `move_left`, `move_right`, `primary` (launch and fire), `pause`.
- Commit `.uid` and `.import` files, never `.godot/` or `release/`.
- The user may have the editor open: re-read `.tscn` and `project.godot` before editing.

## Automatic updates

- `game/updater.gd` asks GitHub at the start. A newer version opens a pop-up over the main menu ("Zaktualizuj" or "Później"), never
  during a game. After a yes it downloads with a progress bar, checks the SHA-256, starts the new version hidden with
  `--update-check=<version>` (it must exit with 42), closes, swaps the files and starts again. Any problem leaves the old game as it is.
- Version 1.1.0 had no pop-up and updates silently when it closes.
- It replaces only `Updater.FILES`, never photos, captions, `tuning.cfg` or saves. Keep the zip layout, the exit code and the check
  argument working for ever: old installed versions depend on them. Saves must stay readable by newer versions.
- Android: the same pop-up, then the game downloads the APK into `user://aktualizacja`, checks the SHA-256 and opens it with
  `OS.shell_open`. Android asks the player and installs it. The first time the player must allow the game to install apps. The download is
  kept and used again until the game is up to date, because some versions of Android close the game at that moment.
- A full release needs both files, `ArkanoidBabcia-<version>.zip` and `ArkanoidBabcia-<version>.apk`: each system ignores a release without
  its own file. The APK needs a higher `version/code` than every one before it. Pre-releases are never offered to anybody.
- Off in the editor, with `--bot`, with `-- --no-update`, or with a file `bez_aktualizacji.txt` beside the .exe.
- `tests/update_server.gd` plays GitHub: start the exported game with `-- --update-from=http://127.0.0.1:<port>/latest --update-auto` (no clicks needed). For Android put the
  argument into `command_line/extra_args` of a test build and run `adb reverse tcp:<port> tcp:<port>`. "Update" in the F1 panel shows the pop-up.
