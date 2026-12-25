# ArkanoidBabcia: gameplay update 1

Read CLAUDE.md and the current code first, then show me a short plan before coding. All
existing rules still apply (snappy arcade feel, Polish only, offline, no music, readable for
an elderly player) unless changed below. Update CLAUDE.md with the new rules.

Work in the order below, commit after each part, stop where it says STOP, and keep all tuning
values in the existing data file.

## 1. Paddle bounce audit (do this first)
Test whether the paddle bounce is always logical and predictable. Reproduce problems with
tests before fixing them.

Expected behaviour:
- The hit position alone decides the angle: centre goes nearly straight up, left side goes
  left, right side goes right, and the angle changes smoothly towards the edges.
- After touching the top of the paddle, the ball always goes up. It never gets stuck, passes
  through, jitters or bounces twice.
- Mirrored hits give mirrored angles. The same hit always gives the same result.
- Paddle movement does not secretly change the angle.
- Hits on the paddle's side or corner have one clear, consistent rule: either a fair save
  or a clear miss.

Test automatically across the full paddle width with:
- every paddle size, ball size and ball speed
- 60, 120, 144 and 240 Hz, plus frame spikes
- a paddle moving fast into the ball, and a ball trapped between paddle and wall
- the paddle changing size at the moment of contact
- sticky paddle release, multi-ball, slippery paddle and reversed controls

Add a debug overlay showing the contact point, incoming angle and outgoing angle. Report what
was wrong, what you changed and what I should check by hand.

## 2. Block materials
Replace mostly uniform bricks with 20 materials that look, sound and behave differently. The
player should recognise each one by its graphic and silhouette, not only by colour.

"Tint" means the level can recolour the block to suit its picture. "Fixed" means the colour
is part of the block's identity and never changes.

### Basic
| Material | Hits | Behaviour | Colour | Graphic on the block | Sound |
|---|---|---|---|---|---|
| Classic | 1 | Normal bounce | Tint | Glossy bevel, white highlight | Clean blip |
| Wood | 2 | Normal bounce, splinters | Fixed: warm brown | Grain lines, one knot, two nails | Hollow knock |
| Clay brick | 2 | Normal bounce, breaks in half first | Fixed: brick red | Small brick wall with light mortar | Dry clack |
| Concrete | 3 | Hard, normal bounce | Fixed: grey | Speckles, hazard stripe on the edge, growing cracks | Heavy thud |
| Steel | Indestructible | Normal bounce, sparks | Fixed: dark blue-grey | Four rivets, diagonal shine | Metallic clang |

### Ball-changing
| Material | Hits | Behaviour | Colour | Graphic on the block | Sound |
|---|---|---|---|---|---|
| Glass | 1 | Ball smashes through, keeps direction | Tint, transparent | Two diagonal glints, thin bright frame | Bright shatter |
| Balloon | 1 | Pops, ball flies through | Tint | Round shape, highlight, small knot | Pop |
| Ice | 2 | Ball leaves slightly faster; cracks first | Fixed: pale cyan | Snowflake, frosted white edge | Crisp crack |
| Sand | 2 | Soft bounce, ball briefly slows down | Fixed: pale beige | Dotted grain, uneven top edge | Dry crunch |
| Gummy | 2 | Springy bounce, ball briefly speeds up | Tint, translucent | Rounded corners, bubbles, wobble | "Boing" |
| Honey | 1 | Holds the ball for about 0.3 s, then releases it at the normal bounce angle | Fixed: amber | Honeycomb pattern, drip on the bottom edge | Sticky "blop" |

### Reactive
| Material | Hits | Behaviour | Colour | Graphic on the block | Sound |
|---|---|---|---|---|---|
| Explosive | 1 | Destroys all destructible blocks in radius | Fixed: red and black | Bomb with a blinking fuse | Short boom |
| Firework | 1 | Rocket flies up and hits every block in its column | Fixed: navy | Rocket with yellow stars | Whistle and bang |
| Electric | 1 | Lightning hits up to 3 nearby blocks, preferring conductive ones | Fixed: violet | Yellow lightning bolt, flicker | Zap |
| Water | 1 | Ball splashes through, wets blocks in radius | Fixed: deep blue | Moving wave line, large droplet | Splash |
| Fire | 1 | Normal bounce, ignites blocks in radius | Fixed: orange | Animated flame, dark coal base | Whoosh |

### Bonus
| Material | Hits | Behaviour | Colour | Graphic on the block | Sound |
|---|---|---|---|---|---|
| Bell | 2 | Each ring gives blocks in radius 1 hit, but never destroys them | Fixed: bronze | Bell that swings when hit | Clear "ding" |
| Gold | 2 | Large point bonus, coins burst out | Fixed: bright yellow | Coin symbol, moving sparkle | Coin jingle |
| Gift | 1 | Always drops a random power-up, positive or negative | Fixed: magenta | Yellow ribbon and bow | Paper rustle |
| Rainbow | 1 | Always drops a positive power-up | Fixed: cycling rainbow | Colour bands, white star | Cheerful arpeggio |

### Material rules
- Define each material as data (hits, bounce, speed effect, special effect, radius, sound,
  particles, graphic, tintable or fixed), so adding another is easy.
- Draw every graphic for the real 24x12 pixel block size: one bold symbol or pattern with a
  dark outline. Do not shrink detailed art.
- Similar pairs must be easy to tell apart: glass and ice, sand and wood, honey and gold,
  concrete and steel, water and ice, fire and explosive. Check them in greyscale too.
- Damage is always visible. Blocks with 2 or 3 hits change their graphic after each hit.
- Speed effects are temporary, return smoothly to the current base speed and respect the
  existing caps. They must not stack endlessly.
- Bounces stay predictable: no random angles and no near-horizontal loops.
- Special effects do 1 hit of damage unless a table says otherwise. They never damage steel.
- The piercing ball passes through everything except steel and ignores material bounces.
  The laser counts as 1 hit. Both activate reactive blocks.
- Steel does not count towards level completion or the photo reveal, and must never block
  access to other blocks.
- Honey must release the ball safely, including with multi-ball and while the arena shrinks.
- Debris is visual only. It must not look like a power-up or hide the ball.

### Teaching the materials
- The first time a material appears, show its graphic, Polish name and a very short
  description before the level starts, for example "Szkło: piłka przelatuje!"
- Add a "Klocki" page to the main menu showing every material discovered so far.
- Create a test level containing every material, and one enlarged image of all blocks with
  their damage states, for my review.

## 3. Chain reactions
Blocks react with each other when an activated block has another one within its radius. The
player should enjoy finding combinations and setting off big chains with one good shot.

### Activation
- Blocks never react just by standing next to each other. A chain starts only when the ball,
  laser or another reaction activates a block.
- The default radius is a circle of about 30 px at 640x360, measured between block centres.
  Set it per material in the data file.
- "Connected" means blocks of the same material that share an edge.

### Reactions
| Trigger | Target in radius | Result |
|---|---|---|
| Electric | Water | The whole connected group of water is electrified and bursts. Every block touching it takes 1 hit |
| Electric | Steel | Current passes through connected steel to the blocks behind it. Steel is not damaged |
| Electric | Explosive or Firework | Sets it off |
| Explosive | Explosive | Chain explosion, one after another |
| Explosive | Glass | The whole connected group of glass shatters in a wave |
| Explosive | Water | Water bursts and splashes blocks in its own radius |
| Fire | Wood | Wood burns down and passes the fire to nearby wood |
| Fire | Ice | Ice melts into a water block |
| Fire | Explosive or Firework | Lights the fuse, then it goes off after about 0.5 s |
| Fire | Balloon | Pops |
| Fire | Water | Both vanish in steam. Blocks in radius take 1 hit |
| Water | Fire | Same steam reaction |
| Water | Sand | Wet sand collapses immediately |
| Water | Electric | Short circuit: activates the electric block |

Example combo: fire melts ice into water, then lightning electrifies the water and sets off
an explosive.

### Chain rules
- Store reactions as a data table (trigger, target, result), not as special cases in code.
- Resolve chains in visible steps of about 80-120 ms, spreading outwards from the first block.
  The ball and paddle keep moving normally, with no slow motion or freeze.
- Each block activates at most once per chain. Water created from ice may react once more as
  water. Every chain must end, and the same setup must always give the same result.
- Reactions never affect the ball, the paddle or the player's lives. They only help.
- Show clear cause and effect: lightning arcs, a travelling flame, blast rings, water splashes.
  Avoid full-screen flashes and rapid strobing, and keep the ball visible on top.
- Raise the sound pitch slightly with each step of the chain. Limit simultaneous sounds and
  particles.
- Bonus points grow with chain length. Show large labels such as "Reakcja x5!", and for 10 or
  more "Wielka reakcja!"
- Limit dropped power-ups to 2 per chain. Gift and Rainbow blocks above that limit give bonus
  points instead.
- If a chain destroys the last block, let it finish before the reward screen. The photo reveal
  follows the chain smoothly.
- Create a debug sandbox where I can place blocks and trigger reactions with the mouse.

**STOP** here so I can test the paddle, the materials and the reactions before you rebuild
the levels.

## 4. More colourful and playful levels
- Rework all 30 levels to use the materials. Make them bolder: saturated 16-bit palettes,
  contrasting outlines, patterns, shimmer and small idle animations. The brick picture must
  stay recognisable.
- Use at most 5 or 6 materials in one level, so it stays readable.
- Introduce materials gradually, one idea at a time, in safe and obvious layouts:
  - Level 1: Classic, Glass and Gummy
  - Level 3: two or three explosives in a row
  - Level 5: electric next to a pool of water
  - Level 7: fire and wood
  - Level 9: fire, ice and water
  - Level 11 onwards: combinations of these
  - Spread the other materials between them, so all 20 have appeared by about level 14
- Colourful does not mean harder. Levels 1-5 stay easy, with little or no concrete.
- Match materials and reactions to the picture: glass car windows and an explosive fuel tank,
  a wooden tree trunk, gummy flower petals, a boat on water with a storm cloud, a campfire with
  logs, a snowman near a fire, a cake with firework candles, a house with electric wiring.
- Give every level from 3 onwards at least one satisfying planned chain. Place its trigger
  where a normal shot can reach it.
- In most levels, one chain should clear no more than about 35% of the blocks. Make levels 10,
  20 and 30 spectacular exceptions, where a single good hit can clear up to about 70%.
- No level may depend on a reaction. It must also be possible to finish with the ball alone.
- Update the endless generator to use materials with sensible limits, and to place reactive
  groups on purpose, such as pools, fuses and wood paths.
- Generate a new contact sheet of all 30 levels.

## 5. Shrinking arena for the last scattered blocks
Avoid the boring endgame where the ball keeps missing a few distant blocks.

- Trigger when about 10% or fewer of the destructible blocks remain (at most 8), they are
  spread out, and none has been hit for about 6 seconds. All values are tunable. Never start
  during a chain reaction.
- Announce it with a short sound and the label "Plansza się zmniejsza!"
- The side walls slide smoothly inwards and the ceiling moves down, while the remaining
  blocks glide together into a compact group. Keep their materials and damage state. Fade out
  any remaining steel blocks.
- Shrink in up to 3 steps, only if blocks are still not being hit. Never go below about 55%
  of the original width, and always leave comfortable space above the paddle.
- Moving walls and blocks must never trap, crush or push out the ball, paddle or a falling
  power-up. Paddle size and ball speed do not change.
- Only the playfield shrinks. The HUD, text and pixel scale stay the same, and the photo
  stays visible behind the new walls.
- This is help, not a punishment. If the player still cannot finish, use the existing help for
  the last bricks. Restore the full arena for the next level.

## 6. Robotic Polish voice
Play a short voice line when a power-up or weakness is caught, and for very large chains.

- Generate the lines with an offline text-to-speech tool that supports Polish, such as
  eSpeak NG, then process them to sound like a 16-bit era robot (light bitcrush, ring
  modulation or vocoder). Check the licence of the tool and voice.
- Generate them once with a script in the repo and ship them as audio files. The game must not
  need speech software on the laptop.
- The words must stay easy to understand. Clarity is more important than the robot effect.
- Keep each line under about 1.2 seconds. Use a cheerful tone for positive effects and a
  lower, comically gloomy tone for negative ones.
- Starting texts:
  - Positive: "Duża paletka!", "Dużo piłek!", "Wolna piłka!", "Duża piłka!", "Klej!",
    "Laser!", "Superpiłka!", "Tarcza!", "Dodatkowe życie!", "Bonus!"
  - Negative: "Mała paletka!", "Szybka piłka!", "Mała piłka!", "Ślisko!",
    "Odwrotnie!", "Mniej punktów!"
  - Chain of 10 or more: "Wielka reakcja!"
- Play only one voice line at a time: a new one replaces the old one. Lower other effects
  slightly during speech, and never delay gameplay.
- Add a separate voice on/off switch in settings: "Głos robota".

## 7. Verification
Run the relevant checks after each part, and all of them again at the end.

- Test every material with every ball type, plus laser and explosions.
- Test every row of the reaction table, plus chains with sticky paddle, multi-ball, laser and
  piercing ball.
- Stress test a full grid of reactive blocks: the chain must end and the frame rate must stay
  stable on integrated graphics.
- Test arena shrinking with multi-ball, sticky paddle, falling power-ups, honey and blocks in
  the far corners.
- Run the autoplay bot on all 30 levels and at least 1000 generated ones. Report any level
  that cannot be completed or takes unusually long.
- For all 30 levels, report the largest possible chain and the percentage of blocks it clears.
- Check screenshots of every material, a chain in progress, a mid-shrink arena and the first
  6 levels at 1920x1080.
- Confirm that every voice line exists, plays for the right effect and has correct Polish
  pronunciation. If you cannot listen to audio, say so and list the files for me to check.
- Never claim something works if you could not test it. Finish with a list of what I must
  check by hand.
