class_name PowerUps
extends RefCounted
## The list of power-ups: kind, drop weight and the Polish label shown when caught.

const GOOD: Dictionary[String, int] = {
	"wide": 3, "multi": 3, "slow": 3, "big": 3, "laser": 3,
	"sticky": 2, "pierce": 2, "floor": 2, "points": 2, "life": 1,
	"ebony": 2, "serial": 2, "windue": 2, "print": 2, "foerter": 2}
## Family jokes that turn the ball into a huge picture.
const JOKE_BALLS: Array[String] = ["serial", "windue", "foerter"]
const BAD: Dictionary[String, int] = {
	"narrow": 2, "fast": 2, "small": 2, "fewer": 2, "slippery": 1, "reversed": 1}
## Catching one while the other is active returns to normal.
const OPPOSITE: Dictionary[String, String] = {
	"wide": "narrow", "narrow": "wide", "slow": "fast", "fast": "slow", "big": "small", "small": "big"}
## Only one of each group is active: the newer one replaces the older one.
const GROUPS: Array[Array] = [["reversed", "slippery"], ["big", "small", "serial", "windue", "foerter"]]
const INSTANT: Array[String] = ["multi", "floor", "points", "life"]
const LABELS: Dictionary[String, String] = {
	"wide": "Szersza paletka!", "multi": "Więcej piłek!", "slow": "Wolniejsza piłka!",
	"big": "Duża piłka!", "laser": "Laser! Klikaj, aby strzelać", "sticky": "Klejąca paletka!",
	"pierce": "Przebijająca piłka!", "floor": "Siatka ochronna!", "points": "Dodatkowe punkty!",
	"life": "Dodatkowe życie!", "narrow": "Węższa paletka", "fast": "Szybsza piłka",
	"small": "Mała piłka", "fewer": "Mniej punktów", "slippery": "Śliska paletka",
	"reversed": "Odwrócone sterowanie!",
	"ebony": "Hebanowe powietrze!", "serial": "Tureckie seriale!", "windue": "Windue!",
	"print": "Tłusty wydruk!", "foerter": "Foerter!"}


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
