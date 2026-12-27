class_name Gamepad
extends RefCounted
## What the controller is doing. It keeps its own state from the events, so tests can drive it without hardware.
## Godot's Android code for controllers differs from the one on Windows, and handhelds such as the AYN Thor may report A and B
## the other way round. So every face and shoulder button fires, the triggers are not used, and A and B can be swapped.

const FIRE: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
const D_PAD: Dictionary[JoyButton, Vector2i] = {JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
	JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN}
## How far the stick must go to count as a step in a menu, and to come back before the next one.
const STEP_ON := 0.6
const STEP_OFF := 0.4
const REPEAT_FIRST := 0.42
const REPEAT_NEXT := 0.13

## True while the player uses the controller and not the mouse or keyboard.
var active := false
var swapped := false

var _held: Dictionary[JoyButton, bool] = {}
var _stick := Vector2.ZERO
var _device := -1
var _tap := Vector2i.ZERO
var _step := Vector2i.ZERO
var _repeat := 0.0


## Remembers the event. True if the player really did something: a resting stick also sends small values.
func handle(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var button := (event as InputEventJoypadButton).button_index
		if not event.is_pressed():
			_held.erase(button)
			return false
		_device = event.device
		_held[button] = true
		if D_PAD.has(button):
			_tap = D_PAD[button]
		return true
	var motion := event as InputEventJoypadMotion
	if motion.axis != JOY_AXIS_LEFT_X and motion.axis != JOY_AXIS_LEFT_Y:
		return false
	var used := absf(motion.axis_value) > STEP_ON
	if motion.device != _device:
		# A second controller lying on the table must not disturb.
		if not used:
			return false
		_device = motion.device
		_stick = Vector2.ZERO
	if motion.axis == JOY_AXIS_LEFT_X:
		_stick.x = motion.axis_value
	else:
		_stick.y = motion.axis_value
	return used


## Forgets everything held, for example when the controller is unplugged or the window loses the focus.
func release() -> void:
	_held.clear()
	_stick = Vector2.ZERO
	_tap = Vector2i.ZERO
	_step = Vector2i.ZERO


func is_confirm(button: JoyButton) -> bool:
	return button == (JOY_BUTTON_B if swapped else JOY_BUTTON_A)


func is_back(button: JoyButton) -> bool:
	return button == (JOY_BUTTON_A if swapped else JOY_BUTTON_B) or button == JOY_BUTTON_BACK


func fires() -> bool:
	return FIRE.any(func(button: JoyButton) -> bool: return _held.has(button))


## -1, 0 or 1, like the arrow keys.
func d_pad() -> float:
	return float(_held.has(JOY_BUTTON_DPAD_RIGHT)) - float(_held.has(JOY_BUTTON_DPAD_LEFT))


## From -1 to 1. Small movements near the middle are finer, so the paddle can be placed exactly.
func stick(dead_zone: float, curve: float) -> float:
	var amount := clampf((absf(_stick.x) - dead_zone) / (0.95 - dead_zone), 0.0, 1.0)
	return signf(_stick.x) * pow(amount, curve)


## The next step in a menu, or zero. Holding a direction repeats it.
func menu_step(delta: float) -> Vector2i:
	if _tap != Vector2i.ZERO:
		# Counts even if the button was released within the same frame.
		_step = _tap
		_tap = Vector2i.ZERO
		_repeat = REPEAT_FIRST
		return _step
	var now := _direction()
	if now == Vector2i.ZERO:
		_step = now
		return now
	if now != _step:
		_step = now
		_repeat = REPEAT_FIRST
		return now
	_repeat -= delta
	if _repeat > 0.0:
		return Vector2i.ZERO
	_repeat = REPEAT_NEXT
	return now


func _direction() -> Vector2i:
	for button in D_PAD:
		if _held.has(button):
			return D_PAD[button]
	var across := absf(_stick.x) >= absf(_stick.y)
	if maxf(absf(_stick.x), absf(_stick.y)) < (STEP_ON if _step == Vector2i.ZERO else STEP_OFF):
		return Vector2i.ZERO
	return Vector2i(int(signf(_stick.x)), 0) if across else Vector2i(0, int(signf(_stick.y)))
