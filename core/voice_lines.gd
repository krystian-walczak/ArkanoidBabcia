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
	"drunk": "Pijana piłka!", "hiccup": "Czkawka!", "draught": "Przeciąg!", "shy": "Nieśmiała piłka!",
	"paddle_fast": "Szybka paletka!", "paddle_slow": "Powolna paletka!",
	"crooked": "Krzywo gadam!", "papers": "Weź mi tu zrób!", "sleepless": "Całą noc nie spałam!",
	"mahogany": "Mahoniowe powietrze!", "serial": "Tureckie seriale!", "windue": "Windue!", "print": "Tłusty wydruk!",
	"foerter": "Foerter!",
	"chain": "Wielka reakcja!"}
const MAX_SECONDS := 1.2
## A long sentence that would be hard to understand in that time.
const LONG: Dictionary[String, float] = {"sleepless": 1.6}
## Lines without a file yet: the game stays silent for them. Run tools/make_voices.gd, then empty this list.
const NOT_RECORDED: Array[String] = []


static func file(id: String) -> String:
	return "res://assets/voices/%s.wav" % id


static func max_seconds(id: String) -> float:
	return LONG.get(id, MAX_SECONDS)


static func cheerful(id: String) -> bool:
	return not PowerUps.BAD.has(id)
