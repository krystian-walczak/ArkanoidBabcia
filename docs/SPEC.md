# Project: ArkanoidBabcia

Build a complete Arkanoid-style game in Godot for Windows. It is a surprise gift for my
grandma, who loves Arkanoid. Clearing bricks gradually reveals a family photo, and seeing
the full photo is the prize for each level.

Priorities, in order when they conflict:
1. Snappy, low-latency controls
2. Readable and forgiving for an elderly player
3. The photo reveal feels like a reward
4. Authentic 16-bit look

## Working method
- Use the latest stable Godot 4.x (standard build, not .NET) with statically typed GDScript.
  Check that Godot and its Windows export templates are installed. If not, tell me what to do.
- First create a concise CLAUDE.md with the architecture, conventions, run/test/export
  commands and the hard rules from this prompt. Then show me a plan before writing code.
- Work in the milestones below. Commit after each one, and stop where it says STOP.
- Make small decisions yourself and list them. Ask only if a choice is expensive to reverse.
- Code, comments and docs in English. Everything the player sees in Polish.

## Hard rules
- Windows (an Android version is planned, see `PLAN.md`). Portable: unzip and double-click the .exe. No installer, no admin rights.
- Fully offline: no networking code, telemetry or online services.
- No background music, only sound effects.
- Never commit, upload or open files from the real photo folder. Add it to .gitignore and
  develop with generated placeholder images.
- Original art and sounds only. Do not copy assets from Arkanoid or Sega games.

## Game feel
- No RigidBody2D, physics materials or engine-driven bounces. Write custom arcade movement:
  constant ball speed, swept collision, no tunnelling at maximum speed, and no double hits
  on brick seams.
- The bounce angle depends only on where the ball hits the paddle. Never allow
  near-horizontal trajectories or endless loops.
- Mouse: 1:1 paddle movement with no smoothing or acceleration curve. Confine the cursor
  during play and release it in menus and on focus loss.
- Keyboard: arrows and A/D, instant start and stop, with a very short ramp at most so that
  fine positioning is possible.
- Mouse and keyboard are always both active. Click or Space launches the ball and fires.
  Esc pauses. Losing window focus pauses automatically.
- Update simulation and input every rendered frame, with sub-stepping. Disable accumulated
  input. Game speed must be identical at 60, 120, 144 and 240 Hz.
- V-Sync on by default, with a toggle in settings. Avoid settings that queue extra frames.
- Juice should be short and crisp: brick flash, small particles, minimal screen shake.
  Effects must never delay input or hide the ball.

## Display and visuals
- 16-bit Sega Mega Drive style: limited palette, dithering, bevelled bricks, chunky sprites,
  nearest-neighbour filtering. No CRT filter by default.
- Render gameplay at 640x360 with integer scaling (exactly 3x at 1080p). Letterbox other
  aspect ratios such as 16:10 and ultrawide with a simple decorative border.
- Render the photo on a separate layer at native screen resolution, so the final reveal is
  sharp and not limited to 640x360.
- Fullscreen by default, windowed mode optional. Main target: 1080p laptop with integrated
  graphics. Use the Compatibility renderer unless you find a concrete reason not to.
- Ball, paddle and power-ups must stay clearly visible over any photo. Dim the photo during
  play and give moving objects strong outlines.

## Accessibility and language
- All text in natural, warm Polish, with correct plural forms (1 życie, 2 życia, 5 żyć).
- Large high-contrast text: at least about 40 px high at 1080p, larger for main buttons. The
  font must support ąćęłńóśźż and its licence must allow bundling.
- Few options per screen, big buttons, every menu fully usable by mouse alone.
- Three difficulty levels: Łatwy (default), Normalny, Trudny. They change ball speed, paddle
  width, number of lives and frequency of negative power-ups.
- Losing all lives restarts only the current level. Progress and unlocked photos are never lost.
- Autosave after every level. The main menu offers "Graj dalej" as the biggest button.
- Do not rely on colour alone to convey meaning.

## Power-ups
Falling capsules, each with a distinct icon. Positive and negative ones must differ in both
shape and colour. Show a short Polish label when one is caught, and a timer for timed effects.

Positive:
- wide paddle
- multi-ball
- slow ball
- big ball
- sticky paddle
- laser
- piercing ball
- safety floor
- extra life
- bonus points

Negative:
- narrow paddle
- fast ball
- small ball
- slippery paddle (slight inertia)
- reversed controls
- fewer points for a while
- drunk ball (flies in waves), hiccuping ball (short jumps in speed), draught (blows ball and capsules sideways),
  shy ball (hardly visible high up): straight, steady and visible again just above the paddle
- fast paddle, slow paddle
- family pranks, 8 seconds: "Krzywo gadam" (tilted screen), "Weź mi tu zrób" (falling to-do lists), "Całą noc nie spałam"
  (swapped colours). Never in menus, and only one at a time.

Surprise: a golden box with a question mark that turns into a random positive or negative one when caught.

Reversed controls:
- Affect both mouse and keyboard, for a short time only (about 6-8 seconds, tunable).
- For the mouse, invert the relative movement. The paddle must never jump when the effect
  starts or ends.
- While active, show a large "Odwrócone sterowanie!" label with a timer, and change the
  paddle's look with arrows or a pattern, not only its colour. Give a short warning cue just
  before the controls return to normal.
- Never affect menus, and never combine with the slippery paddle: the newer effect replaces
  the older one.

Never include instant death. Define how effects stack, cancel and expire: for example, slow
and fast cancel each other out. Wide and narrow change the paddle by one step until the end of the level, also after
a lost ball. Cap ball speed and paddle size in both directions, the paddle also by the width of the arena. Losing
a ball clears the other negative effects. Keep all tuning values in one data file.

## Levels
- 30 handmade levels, each a recognisable picture made of coloured bricks: flower, car, tree,
  house, cat, heart, sun, butterfly, fish, boat, teapot, cake, apple, mushroom, bird,
  snowman, umbrella, and so on.
- Store them as human-readable text grids with a palette, up to about 26x14 cells. Use empty
  cells for the silhouette and aim for 80-160 bricks.
- Brick types: normal, two-hit, indestructible (sparingly, never blocking access), explosive.
- Difficulty rises gently. Levels 1-5 should be very easy.
- When only a few bricks remain and the player has not hit one for a while, help out: drop a
  useful power-up or destroy a remaining brick.
- After level 30, continue with endless generated levels. The generator is seeded and combines
  symmetry, shape templates, colour themes and difficulty budgets. Do not scatter bricks at
  random. Each result must pass checks for reachability, brick count, open space above the
  paddle and expected duration.

## Family photos
- At runtime, load photos from a folder named `zdjecia` next to the .exe, not from Godot's
  imported resources. I will copy the photos in just before handing over the game.
- Support JPG, JPEG, PNG and WEBP. Apply EXIF orientation. Handle Polish characters in
  filenames and large photos (12+ MP) without stutter: load in the background and downscale
  for display.
- iPhone HEIC files: provide a separate helper script that I run to convert them to JPG.
- Sort by filename, so `01.jpg` belongs to level 1. An optional `podpisy.txt` maps filenames
  to captions shown on the reward screen.
- Handle any number of photos. With fewer photos than levels, reuse them with a different
  reveal effect. Extra photos appear in the endless levels. If the folder is empty or a file
  is corrupt, use a built-in placeholder and never crash.
- Show portrait photos in full, never cropped, over a blurred copy that fills the sides.
- Tie the reveal to the percentage of bricks destroyed and animate it smoothly. The photo
  should become recognisable only around 60-70%, and fully clear only when the level is won.
- Implement at least 6 reveal effects as shaders and rotate them between levels: blur,
  pixelation, mosaic tiles, dithered palette to full colour, sepia/noise to clean, and
  wipe or iris.

## Reward screen
- After the last brick: a short fanfare effect, bricks and HUD disappear, and the full photo
  is shown sharp and undimmed with its caption and a warm message such as "Brawo, Babciu!"
- Wait for the player and never advance automatically. Large buttons:
  - "Następny poziom"
  - "Zapisz zdjęcie": copy the original file to the Windows Pictures folder, in a subfolder
    named ArkanoidBabcia, without overwriting existing files
  - "Ustaw jako tapetę": save a permanent copy and set it with the Windows
    SystemParametersInfo API, without flashing a console window and without cropping faces
- Confirm success in plain Polish. On failure, show a friendly message and keep the game running.
- The main menu has an "Album" with all unlocked photos and the same save and wallpaper options.

## Sound
- Generate original 16-bit style effects (FM/PSG character) with a script kept in the repo.
  Cover paddle, wall and brick hits, each brick type, good and bad power-ups, laser, lost
  ball, level complete and menu clicks.
- Vary the pitch slightly on repeated hits. Low latency, no harsh high frequencies, and a
  simple volume setting.

## Milestones
1. Project setup, CLAUDE.md and plan. **STOP** for my approval.
2. Playable slice: paddle, ball, one picture level, one reveal effect, reward screen, basic
   sounds and a working Windows .exe. **STOP** so I can test the feel on real hardware.
3. All power-ups, brick types, difficulty levels and autosave.
4. All 30 levels. Generate one contact-sheet image of them. **STOP** for my review.
5. All reveal effects, the photo pipeline, Album, saving and wallpaper.
6. Endless generator, visual polish and settings.
7. Final testing and release build.

## Verification
- Automated tests for collision at high speed, power-up stacking, reversed controls starting
  and ending without a paddle jump, level file validity, save and load, photo edge cases, and
  at least 1000 generated levels.
- Add a debug autoplay bot and use it to prove that every handmade level can be completed.
- Run the game and inspect real screenshots of each screen at 1920x1080, 1366x768, 1920x1200
  and 2560x1440. Fix clipped text, missing Polish characters and poor contrast.
- Never claim something works if you could not test it. List what I must check by hand,
  especially input feel, sound and wallpaper setting.

## Final deliverable
- A `release/ArkanoidBabcia/` folder containing the .exe, an empty `zdjecia` folder and a very
  short `CZYTAJ.txt` in Polish.
- A README for me: how to add photos and captions, tune difficulty, edit levels and rebuild.
