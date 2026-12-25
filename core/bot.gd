class_name Bot
extends RefCounted
## Debug autoplayer: catches the lowest falling ball and aims at the remaining bricks.

const MAX_SPEED := 900.0

var _aim := 0.0
## The ball the current aim was chosen for.
var _target: GameSim.Ball = null


func paddle_delta(sim: GameSim, dt: float) -> float:
	var ball: GameSim.Ball = null
	for b in sim.balls:
		if not b.stuck and b.dir.y > 0.0 and (ball == null or b.pos.y > ball.pos.y):
			ball = b
	if ball == null:
		_target = null
		return 0.0
	var r := sim.ball_radius()
	var landing := _fold(ball.pos.x + ball.dir.x / ball.dir.y * (GameSim.PADDLE_Y - r - ball.pos.y),
		GameSim.LEFT + r, GameSim.RIGHT - r)
	if ball != _target:
		_target = ball
		_aim = _choose_aim(sim, landing)
	var limit := MAX_SPEED * dt
	var delta := clampf(landing - _aim - sim.paddle_x - sim.pending_slide, -limit, limit)
	return -delta if sim.effects.has("reversed") else delta


## Offset from the paddle centre that sends the ball towards a random remaining brick.
func _choose_aim(sim: GameSim, landing: float) -> float:
	if randf() < 0.25:
		return randf_range(-0.8, 0.8) * sim.paddle_width() * 0.5
	var cells := sim.destructible_cells()
	if cells.is_empty():
		return 0.0
	var cell: Vector2i = cells.pick_random()
	var target := GameSim.cell_rect(cell).get_center()
	var angle := rad_to_deg(atan2(target.x - landing, GameSim.PADDLE_Y - target.y))
	var reach := sim.paddle_width() * 0.5 + sim.ball_radius()
	return clampf(angle / sim.tuning.max_bounce_angle, -0.8, 0.8) * reach


static func _fold(x: float, lo: float, hi: float) -> float:
	return lo + pingpong(x - lo, hi - lo)
