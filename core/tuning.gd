class_name Tuning
extends Resource
## Every gameplay tuning value. Each exported range becomes a slider in Game Master mode.
## Defaults live here; saved changes go to a readable tuning.cfg that overrides them.

@export_group("Łatwy")
@export_range(80, 400, 5) var easy_ball_speed: float = 190.0
@export_range(30, 200, 2) var easy_paddle_width: float = 88.0
@export_range(1, 9, 1) var easy_lives: int = 5

@export_group("Normalny")
@export_range(80, 400, 5) var normal_ball_speed: float = 230.0
@export_range(30, 200, 2) var normal_paddle_width: float = 72.0
@export_range(1, 9, 1) var normal_lives: int = 4

@export_group("Trudny")
@export_range(80, 400, 5) var hard_ball_speed: float = 270.0
@export_range(30, 200, 2) var hard_paddle_width: float = 60.0
@export_range(1, 9, 1) var hard_lives: int = 3

@export_group("Power-ups")
@export_range(0, 1, 0.01) var drop_chance: float = 0.15
@export_range(1, 8, 1) var max_falling: int = 3
## A level's promised multi-balls all come before this share of its blocks is gone.
@export_range(0.1, 1, 0.05) var extra_balls_until: float = 0.6
@export_range(0, 1, 0.05) var easy_bad_share: float = 0.3
@export_range(0, 1, 0.05) var normal_bad_share: float = 0.4
@export_range(0, 1, 0.05) var hard_bad_share: float = 0.5
## This share of the drops are question marks, and this share of them turns into something bad.
@export_range(0, 1, 0.05) var surprise_share: float = 0.15
@export_range(0, 1, 0.05) var surprise_bad_share: float = 0.5
@export_range(20, 200, 5) var capsule_speed: float = 65.0
@export_range(3, 60, 1) var effect_time: float = 15.0
@export_range(3, 20, 0.5) var reversed_time: float = 7.0
@export_range(0.5, 4, 0.1) var reversed_warning: float = 1.5
## Each capsule makes the paddle longer or shorter by this share of its normal width, until the end of the level.
@export_range(0.05, 1, 0.05) var wide_step: float = 0.25
@export_range(0.05, 0.5, 0.05) var narrow_step: float = 0.2
@export_range(0.4, 1, 0.05) var slow_factor: float = 0.75
@export_range(1, 2, 0.05) var fast_factor: float = 1.25
@export_range(1, 3, 0.1) var big_ball_factor: float = 1.7
## The joke balls, compared with the big ball.
@export_range(1, 2.5, 0.1) var joke_ball_factor: float = 2.0
## How much larger all texts are during "Tłusty wydruk".
@export_range(1, 1.6, 0.05) var fat_print_factor: float = 1.3
@export_range(0.3, 1, 0.05) var small_ball_factor: float = 0.7
@export_range(0.02, 0.6, 0.01) var slippery_inertia: float = 0.14
@export_range(0.1, 1.5, 0.05) var laser_interval: float = 0.35
@export_range(100, 800, 10) var laser_speed: float = 380.0
@export_range(0, 1000, 10) var bonus_points: int = 200
@export_range(0, 1, 0.05) var fewer_points_factor: float = 0.5

@export_group("Tricky effects")
## The drunk ball swings by this angle to both sides, once in this many seconds.
@export_range(10, 60, 1) var drunk_angle: float = 45.0
@export_range(0.5, 3, 0.1) var drunk_period: float = 1.2
## A falling ball flies straight this far above the paddle, so it can always be caught.
@export_range(0, 200, 5) var straight_before_paddle: float = 75.0
@export_range(0.5, 4, 0.1) var hiccup_every: float = 1.3
@export_range(0.1, 1, 0.05) var hiccup_time: float = 0.3
@export_range(1, 1.5, 0.05) var hiccup_factor: float = 1.4
## The draught bends the flight to one side, up to this angle, by so many degrees in a second.
@export_range(10, 60, 1) var draught_angle: float = 45.0
@export_range(10, 200, 5) var draught_turn: float = 60.0
## Then the wind blows from the other side.
@export_range(1, 15, 0.5) var draught_gust: float = 3.0
## Sideways speed of falling capsules in the draught.
@export_range(0, 100, 5) var draught_capsules: float = 30.0
## The shy ball is hardly visible above this height, and clear again so many pixels lower.
@export_range(60, 300, 5) var shy_above: float = 170.0
@export_range(10, 150, 5) var shy_fade: float = 50.0
@export_range(0, 1, 0.05) var shy_alpha: float = 0.12
## Movement of the paddle compared with the hand, mouse, stick or keys.
@export_range(1, 3, 0.05) var paddle_fast_factor: float = 1.7
@export_range(0.2, 1, 0.05) var paddle_slow_factor: float = 0.55

@export_group("Pranks")
@export_range(3, 20, 0.5) var prank_time: float = 8.0
## "Krzywo gadam": the screen tilts to another angle after so many seconds.
@export_range(1, 20, 0.5) var tilt_min: float = 6.0
@export_range(1, 30, 0.5) var tilt_max: float = 13.0
@export_range(0.5, 5, 0.1) var tilt_every: float = 2.2
@export_range(0.5, 10, 0.1) var tilt_smoothing: float = 3.0
## "Weź mi tu zrób": seconds between two papers, and how fast they fall.
@export_range(0.3, 5, 0.1) var paper_every: float = 1.2
@export_range(20, 200, 5) var paper_speed: float = 75.0
## How solid a paper still is when it is down at the paddle.
@export_range(0, 1, 0.05) var paper_low_alpha: float = 0.3
## "Całą noc nie spałam": seconds until the colours are swapped.
@export_range(0.1, 2, 0.1) var negative_fade: float = 0.5

@export_group("Limits")
@export_range(0.3, 1, 0.05) var min_speed_factor: float = 0.7
@export_range(1, 2.5, 0.05) var max_speed_factor: float = 1.4
@export_range(0.3, 1, 0.05) var min_width_factor: float = 0.6
@export_range(1, 2.5, 0.05) var max_width_factor: float = 1.75
## The paddle never gets shorter than this many pixels, and never longer than this share of the arena.
@export_range(20, 80, 2) var min_paddle_pixels: float = 36.0
@export_range(0.15, 1, 0.05) var max_paddle_share: float = 0.35

@export_group("Difficulty growth")
@export_range(0, 0.02, 0.001) var speed_growth_per_level: float = 0.006
## Bad capsules start at this part of their share on level 1 and reach all of it on the level below.
@export_range(0, 1, 0.05) var first_level_bad: float = 0.75
@export_range(1, 30, 1) var full_bad_share_at_level: int = 12

@export_group("Arcade and endless runs")
## Lives that a completed level gives back, up to the number at the start.
@export_range(0, 5, 1) var run_lives_back: int = 1
## Points for the same block compared with "Łatwy".
@export_range(1, 3, 0.05) var normal_points: float = 1.25
@export_range(1, 3, 0.05) var hard_points: float = 1.5
## Each endless board makes points worth this much more.
@export_range(0, 0.5, 0.01) var endless_points_growth: float = 0.05

@export_group("Endless difficulty")
## This many boards are a warm-up, then everything below grows until the board where it is at its full strength.
@export_range(0, 20, 1) var endless_warm_up: int = 3
@export_range(2, 60, 1) var endless_full_heat_at: int = 15
@export_range(1, 1.6, 0.05) var endless_speed_factor: float = 1.3
@export_range(0.5, 1, 0.05) var endless_paddle_factor: float = 0.8
@export_range(0.2, 1, 0.05) var endless_drop_factor: float = 0.6
@export_range(0, 0.6, 0.05) var endless_more_bad: float = 0.15

@export_group("Endless levels")
@export_range(40, 200, 5) var endless_min_bricks: int = 100
@export_range(60, 300, 5) var endless_max_bricks: int = 175
@export_range(0, 0.6, 0.05) var endless_tough_share: float = 0.4
## Length of a fuse, wood path or string of lights in one half of the picture.
@export_range(3, 14, 1) var endless_path_length: int = 7
@export_range(3, 24, 1) var endless_pool_size: int = 8
## A generated chain may destroy at most this share of the level.
@export_range(0.1, 0.8, 0.05) var endless_max_chain_share: float = 0.4
@export_range(0, 10, 2) var endless_max_solid: int = 4
## Special bricks reach their full share this many levels after the handmade ones.
@export_range(1, 60, 1) var endless_growth_levels: int = 20
@export_range(2, 15, 0.5) var endless_max_minutes: float = 9.0
@export_range(60, 200, 5) var endless_open_space: float = 110.0

@export_group("Materials")
@export_range(0, 2, 0.1) var particle_amount: float = 1.0
@export_range(20, 400, 10) var max_particles: int = 160
## Ball speed factor right after the hit. It fades back to normal within block_speed_time.
@export_range(1, 1.5, 0.05) var ice_speed: float = 1.15
@export_range(0.5, 1, 0.05) var sand_speed: float = 0.75
@export_range(1, 1.5, 0.05) var gummy_speed: float = 1.25
@export_range(0.2, 5, 0.1) var block_speed_time: float = 1.5
@export_range(0, 1, 0.05) var honey_time: float = 0.3
@export_range(0, 1000, 10) var gold_points: int = 250
@export_range(0, 1, 0.05) var gift_bad_share: float = 0.3

@export_group("Chain reactions")
@export_range(10, 80, 1) var explosive_radius: float = 30.0
@export_range(10, 80, 1) var electric_radius: float = 30.0
@export_range(10, 80, 1) var water_radius: float = 30.0
@export_range(10, 80, 1) var fire_radius: float = 30.0
@export_range(10, 80, 1) var bell_radius: float = 30.0
@export_range(1, 8, 1) var electric_targets: int = 3
@export_range(0.03, 0.3, 0.01) var chain_step: float = 0.1
@export_range(0.1, 2, 0.1) var fuse_time: float = 0.5
@export_range(0, 6, 1) var max_drops_per_chain: int = 2
@export_range(0, 200, 5) var points_instead_of_drop: int = 50
## The second reaction gives this many points, the third twice as many, and so on.
@export_range(0, 50, 1) var chain_points: int = 10
@export_range(2, 10, 1) var chain_label_from: int = 3
@export_range(5, 30, 1) var big_chain_from: int = 10

@export_group("Shrinking arena")
## Largest number of steps in one level. 0 switches it off.
@export_range(0, 3, 1) var shrink_steps: int = 3
## Both limits must hold: at most this many blocks, and at most this share of the level.
@export_range(1, 30, 1) var shrink_when_left: int = 20
@export_range(0.02, 0.5, 0.01) var shrink_when_share: float = 0.2
## Seconds without a hit before each step.
@export_range(1, 30, 0.5) var shrink_after: float = 4.0
@export_range(0.5, 4, 0.1) var shrink_time: float = 1.6
## Width after the last step.
@export_range(0.55, 1, 0.05) var shrink_min_width: float = 0.55

@export_group("Help with the last bricks")
@export_range(0, 30, 1) var help_when_left: int = 10
@export_range(3, 60, 1) var help_after: float = 12.0
## Seconds without any hit before help comes with more blocks left. It also ends a ball path that repeats for ever.
@export_range(5, 60, 1) var dry_help_after: float = 20.0

@export_group("Ball")
@export_range(2, 10, 0.5) var ball_radius: float = 5.0
@export_range(30, 70, 1) var max_bounce_angle: float = 60.0
## How much of the ball's radius may hang over the paddle's edge and still be saved.
@export_range(0, 1, 0.05) var paddle_edge_grace: float = 0.8
## A ball whose centre is less than this below the paddle's top is still saved from the side.
@export_range(0, 10, 0.5) var paddle_save_depth: float = 5.0
@export_range(2, 20, 0.5) var loop_nudge_after: float = 7.0
@export_range(1, 20, 1) var loop_nudge_angle: float = 8.0

@export_group("Mouse and keyboard")
@export_range(0.2, 3, 0.05) var mouse_sensitivity: float = 1.0
@export_range(20, 600, 10) var key_start_speed: float = 180.0
@export_range(100, 1200, 10) var key_max_speed: float = 520.0
@export_range(0, 0.5, 0.01) var key_ramp_time: float = 0.12

@export_group("Controller")
@export_range(0.05, 0.5, 0.01) var stick_dead_zone: float = 0.2
@export_range(200, 1200, 10) var stick_max_speed: float = 680.0
## 1 is even, higher values give finer control near the middle of the stick.
@export_range(1, 3, 0.05) var stick_curve: float = 1.5

@export_group("Photo reveal")
@export_range(0.2, 1, 0.05) var photo_brightness: float = 0.5
@export_range(0, 1, 0.01) var clarity_at_50_percent: float = 0.25
@export_range(0, 1, 0.01) var clarity_at_70_percent: float = 0.6
@export_range(0, 1, 0.01) var clarity_at_last_brick: float = 0.85
@export_range(0.5, 12, 0.5) var reveal_smoothing: float = 3.0

@export_group("Simple graphics")
## A game slower than this for a few seconds switches to simple graphics by itself.
@export_range(20, 100, 1) var slow_frame_ms: float = 36.0
@export_range(1, 10, 0.5) var slow_frame_time: float = 3.0
## How often a second the hidden photo is drawn again while it changes.
@export_range(2, 60, 1) var simple_photo_rate: float = 15.0

@export_group("Effects")
@export_range(0, 4, 0.5) var shake_pixels: float = 1.0
## Dots behind the ball. 0 turns the trail off.
@export_range(0, 8, 1) var trail_dots: int = 4
@export_range(0, 200, 10) var confetti_pieces: int = 90
@export_range(0, 1, 0.05) var sound_volume: float = 0.7
@export_range(0, 0.3, 0.01) var pitch_variation: float = 0.06
@export_range(0, 1, 0.05) var voice_volume: float = 0.9
## How much quieter the other sounds are while the robot speaks, in dB.
@export_range(0, 20, 1) var voice_duck: float = 6.0

@export_group("Score")
@export_range(0, 100, 5) var brick_points: int = 10


## The adjustable values in order: {name, group, min, max, step}.
func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var group := ""
	for p: Dictionary in get_property_list():
		var usage: int = p.usage
		if usage & PROPERTY_USAGE_GROUP:
			group = p.name
		elif usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.hint == PROPERTY_HINT_RANGE:
			var r: PackedStringArray = (p.hint_string as String).split(",")
			result.append({"name": p.name, "group": group,
				"min": r[0].to_float(), "max": r[1].to_float(), "step": r[2].to_float()})
	return result


func save_to(path: String) -> Error:
	var file := ConfigFile.new()
	for e in entries():
		file.set_value(e.group, e.name, get(e.name))
	return file.save(path)


## Applies saved values. Unknown or broken entries are ignored, others are kept in range.
func load_from(path: String) -> bool:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return false
	for e in entries():
		var value: Variant = file.get_value(e.group, e.name, get(e.name))
		if value is float or value is int:
			set(e.name, clampf(value, e.min, e.max))
	return true


func reset() -> void:
	var defaults := Tuning.new()
	for e in entries():
		set(e.name, defaults.get(e.name))


## How long a timed effect lasts.
func duration(id: String) -> float:
	if id == "reversed":
		return reversed_time
	return prank_time if id in PowerUps.PRANKS else effect_time


func ball_speed(difficulty: int) -> float:
	return [easy_ball_speed, normal_ball_speed, hard_ball_speed][difficulty]


func paddle_width(difficulty: int) -> float:
	return [easy_paddle_width, normal_paddle_width, hard_paddle_width][difficulty]


func lives(difficulty: int) -> int:
	return [easy_lives, normal_lives, hard_lives][difficulty]


func run_points(difficulty: int) -> float:
	return [1.0, normal_points, hard_points][difficulty]


## 0 during the warm-up of the endless mode, 1 at full strength. Boards count from 0.
func endless_heat(board: int) -> float:
	return clampf(float(board + 1 - endless_warm_up) / maxf(endless_full_heat_at - endless_warm_up, 1.0), 0.0, 1.0)


func bad_share(difficulty: int, level_index: int) -> float:
	var ramp := clampf(float(level_index) / maxf(full_bad_share_at_level - 1, 1.0), 0.0, 1.0)
	return [easy_bad_share, normal_bad_share, hard_bad_share][difficulty] * lerpf(first_level_bad, 1.0, ramp)


## Later levels are slightly faster. The growth stops at level 30.
func level_speed(level_index: int) -> float:
	return 1.0 + mini(level_index, 29) * speed_growth_per_level


## How clear the photo is (0-1) for a share of destroyed bricks (0-1).
func clarity(progress: float) -> float:
	if progress < 0.5:
		return remap(progress, 0.0, 0.5, 0.0, clarity_at_50_percent)
	if progress < 0.7:
		return remap(progress, 0.5, 0.7, clarity_at_50_percent, clarity_at_70_percent)
	return remap(progress, 0.7, 1.0, clarity_at_70_percent, clarity_at_last_brick)
