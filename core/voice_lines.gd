class_name VoiceLines
extends RefCounted
## What the robot says: one line for each power-up, plus one for a big chain.
## The files in assets/voices are made from this list by tools/make_voices.gd.

const TEXT: Dictionary[String, String] = {
	"wide": "Duża paletka!", "multi": "Dużo piłek!", "slow": "Wolna piłka!", "big": "Duża piłka!",
	"sticky": "Klej!", "laser": "Laser!", "pierce": "Superpiłka!", "floor": "Tarcza!",
	"life": "Dodatkowe życie!", "points": "Bonus!",
	"narrow": "Mała paletka!", "fast": "Szybka piłka!", "small": "Mała piłka!", "slippery": "Ślisko!",
	"reversed": "Odwrotnie!", "fewer": "Mniej punktów!",
	"ebony": "Hebanowe powietrze!", "serial": "Tureckie seriale!", "windue": "Windue!", "print": "Tłusty wydruk!",
	"foerter": "Foerter!",
	"chain": "Wielka reakcja!"}
const MAX_SECONDS := 1.2


static func file(id: String) -> String:
	return "res://assets/voices/%s.wav" % id


static func cheerful(id: String) -> bool:
	return not PowerUps.BAD.has(id)
