# ArkanoidBabcia

A brick breaker for Grandma. Clearing the bricks reveals a family photo. Windows only, no
installation, playable offline.

## Preparing the gift

1. Build the gift version, without the developer panel:

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
   ```

2. Copy the family photos into `release\ArkanoidBabcia\zdjecia`.
3. Copy the whole `ArkanoidBabcia` folder to Grandma's computer, or zip it. Keep all files together.
4. Start the game there once yourself. The .exe is not signed, so Windows may show a blue warning:
   choose "Więcej informacji", then "Uruchom mimo to".

| File | Purpose |
|---|---|
| `ArkanoidBabcia.exe` | the game |
| `tapeta.exe` | sets the wallpaper, needed by "Ustaw jako tapetę" |
| `zdjecia\` | the photos |
| `CZYTAJ.txt` | short instructions in Polish |
| `LICENCJE.txt` | licence notices of Godot and the font |

## Photos and captions

- JPG, JPEG, PNG and WEBP. Photos are sorted by name, so `01.jpg` belongs to level 1.
- With fewer photos than levels, they repeat with a different effect. Extra photos appear in the endless mode.
- Portrait photos are shown whole. Phone rotation is applied automatically.
- A damaged file is replaced by a built-in picture, so check each photo once in the Album.
- Captions are optional. Create `podpisy.txt` in the same folder with Notepad:

  ```
  01.jpg = Wakacje nad morzem, 1998
  02.jpg = Urodziny Babci
  ```

- iPhone HEIC photos must be converted first. The originals are kept:

  ```powershell
  powershell -ExecutionPolicy Bypass -File tools\convert_heic.ps1 -Folder "C:\path\to\photos"
  ```

Adding or renaming photos later changes which photo belongs to which level.

## Tuning the difficulty

The Game Master panel changes everything while the game runs: ball speed, paddle, lives, power-ups.

- Run the game from Godot, or put an empty file named `gamemaster.txt` beside the .exe. Then press F1.
- **Save** in the exported game writes `tuning.cfg` beside the .exe. That file keeps working without
  `gamemaster.txt`, so you can tune the finished game and only delete `gamemaster.txt`.
- **Save** when run from Godot writes `data/tuning.cfg`, which goes into the next build.
- Shortcuts: F2 win, F3 clear 10 bricks, F4 bot, F5 restart, F6 bounce angles, F7 reaction sandbox, F8 shrink the arena.

Remove `gamemaster.txt` before giving the game away.

## Editing levels

Levels are text files in `data/levels`, `01.txt` to `30.txt`:

```
title: Serce
r = #e8384f
b = #ff80c8 balloon
x = explosive
S = steel

grid:
......rrr....rrr..........
```

- A row has exactly 26 characters and there are at most 14 rows. A dot is an empty space.
- Use 80-160 bricks. They are twice as wide as tall.
- A size at the end makes bigger blocks: `r = #e8384f 2x2`. Fill all of their cells with the letter.
- `extra balls: 4` under the title promises four multi-ball power-ups in that level.
- Materials are listed in `core/materials.gd` and shown in `docs/blocks.png`. Without one it is a classic block.
  Glass, balloon, gummy and classic blocks take any colour, the others have their own. Use at most 6 in one level.
- Steel never breaks: use little, and never close other blocks in.
- Give each level a chain of at least 3 reactions with a trigger the ball can reach. `docs/LEVELS.md` lists them all.
- Check with the tests below, then rebuild.

## Testing and rebuilding

```powershell
$godot = "C:\Apps\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --path . --script res://tests/run_tests.gd
```

Exit code 0 and "ALL TESTS PASSED" mean everything is fine. `CLAUDE.md` lists the other checks.
Building needs Godot 4.8 (standard version) and its Windows export templates.

## Game modes

- **Wybór poziomu**: the 30 levels. Beating one opens the next.
- **Tryb arcade**: all 30 levels in one go for a high score. Opens when all 30 are beaten.
- **Gra bez końca**: random boards. Gentle at first, much harder from about the 5th board, full strength at the 15th.

In the last two, lives and points carry over, each finished board gives one life back, and losing the last life ends the game.
The ten best results of each are kept on this computer with a name. An unfinished game waits until next time.
Points are worth more on "Normalny" and "Trudny".

## Automatic updates

When the game starts it looks for a newer release on this GitHub page. If there is one, a pop-up offers it: "Zaktualizuj" downloads
it and restarts the game in the new version, "Później" asks again at the next start. Photos, captions and progress are never
touched, and without internet nothing changes. The settings screen shows the version. The previous version stays in the folder
`aktualizacja`. It sends no data about the player.

On Android the game downloads the new version and Android asks whether to install it. The first time you must also allow the game to
install apps. Then open the game again.

- To switch it off on Windows, put an empty file named `bez_aktualizacji.txt` beside the .exe.
- The game folder must be writable, so the desktop or Documents is fine, `C:\Program Files` is not.

## Progress

Progress is saved in `%APPDATA%\ArkanoidBabcia`, separately for each Windows user. It survives moving
or replacing the game folder. Delete `save.json` and `save.json.bak` there to start from the beginning.
