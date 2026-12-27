class_name PowerUps
extends RefCounted
## The list of power-ups: kind, drop weight and the Polish label shown when caught.

const GOOD: Dictionary[String, int] = {
	"wide": 3, "multi": 3, "slow": 3, "big": 3, "laser": 3,
	"sticky": 2, "pierce": 2, "floor": 2, "points": 2, "life": 1,
	"mahogany": 2, "serial": 2, "windue": 2, "print": 2, "foerter": 2}
## Family jokes that turn the ball into a huge picture.
const JOKE_BALLS: Array[String] = ["serial", "windue", "foerter"]
const BAD: Dictionary[String, int] = {
	"narrow": 2, "fast": 2, "small": 2, "fewer": 2, "slippery": 1, "reversed": 1,
	"drunk": 3, "hiccup": 2, "draught": 2, "shy": 2, "paddle_fast": 2, "paddle_slow": 2,
	"crooked": 3, "papers": 3, "sleepless": 3}
## The capsule with a question mark. It turns into any of the others when caught, so it is in neither list.
const SURPRISE := "surprise"
## They change the paddle by one step until the end of the level, see GameSim.paddle_steps.
const PADDLE_STEPS: Dictionary[String, int] = {"wide": 1, "narrow": -1}
## Family jokes that only disturb the view, for a short time: see game/pranks.gd.
const PRANKS: Array[String] = ["crooked", "papers", "sleepless"]
## Catching one while the other is active returns to normal.
const OPPOSITE: Dictionary[String, String] = {
	"slow": "fast", "fast": "slow", "big": "small", "small": "big",
	"paddle_fast": "paddle_slow", "paddle_slow": "paddle_fast"}
## Only one of each group is active: the newer one replaces the older one. So there is never more than one thing wrong
## with the paddle, with the flight of the ball and with the view, and no tilted screen with reversed controls.
const GROUPS: Array[Array] = [["reversed", "slippery", "paddle_fast", "paddle_slow"], ["big", "small", "serial", "windue", "foerter"],
	["drunk", "hiccup", "draught", "shy"], PRANKS, ["reversed", "crooked"]]
const INSTANT: Array[String] = ["multi", "floor", "points", "life"]
const LABELS: Dictionary[String, String] = {
	"wide": "Szersza paletka!", "multi": "Więcej piłek!", "slow": "Wolniejsza piłka!",
	"big": "Duża piłka!", "laser": "Laser! Klikaj, aby strzelać", "sticky": "Klejąca paletka!",
	"pierce": "Przebijająca piłka!", "floor": "Siatka ochronna!", "points": "Dodatkowe punkty!",
	"life": "Dodatkowe życie!", "narrow": "Węższa paletka", "fast": "Szybsza piłka",
	"small": "Mała piłka", "fewer": "Mniej punktów", "slippery": "Śliska paletka",
	"reversed": "Odwrócone sterowanie!",
	"drunk": "Pijana piłka!", "hiccup": "Piłka ma czkawkę!", "draught": "Przeciąg!", "shy": "Nieśmiała piłka!",
	"paddle_fast": "Szybka paletka!", "paddle_slow": "Powolna paletka!",
	"crooked": "Krzywo gadam!", "papers": "Weź mi tu zrób!", "sleepless": "Całą noc nie spałam!",
	"mahogany": "Mahoniowe powietrze!", "serial": "Tureckie seriale!", "windue": "Windue!",
	"print": "Tłusty wydruk!", "foerter": "Foerter!"}
## When the paddle cannot get any longer or shorter.
const AT_LIMIT: Dictionary[String, String] = {"wide": "Dłuższa już nie będzie!", "narrow": "Krótsza już nie będzie!"}


static func all() -> Array[String]:
	var ids: Array[String] = []
	ids.append_array(GOOD.keys())
	ids.append_array(BAD.keys())
	return ids


static func pick(rng: RandomNumberGenerator, bad: bool) -> String:
	var table := BAD if bad else GOOD
	var total := 0
	for weight: int in table.values():
		total += weight
	var roll := rng.randi_range(1, total)
	for id in table:
		roll -= table[id]
		if roll <= 0:
			return id
	return "wide"
