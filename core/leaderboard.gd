class_name Leaderboard
extends RefCounted
## The best results of one mode on this computer: {name, score, levels, difficulty}, best first.

const SIZE := 10
const MAX_NAME := 8
const LETTERS := "AĄBCĆDEĘFGHIJKLŁMNŃOÓPQRSŚTUVWXYZŹŻ"
const NO_NAME := "GRACZ"

var entries: Array[Dictionary] = []


## The place of a new result from 0 on, or -1 if it is not good enough. An older result wins a draw.
func add(player: String, score: int, levels: int, difficulty: int) -> int:
	if score <= 0:
		return -1
	var at := 0
	while at < entries.size() and int(entries[at].score) >= score:
		at += 1
	if at >= SIZE:
		return -1
	entries.insert(at, {"name": clean_name(player), "score": score, "levels": levels, "difficulty": difficulty})
	entries.resize(mini(entries.size(), SIZE))
	return at


## Capital letters, digits and single spaces only, so that the pixel font can show everything.
static func clean_name(text: String) -> String:
	var result := ""
	for letter in text.to_upper():
		if letter in LETTERS or letter in "0123456789" or (letter == " " and result != "" and not result.ends_with(" ")):
			result += letter
	result = result.left(MAX_NAME).strip_edges()
	return result if result != "" else NO_NAME


## Skips broken entries of a saved table.
static func from_data(data: Variant) -> Leaderboard:
	var board := Leaderboard.new()
	if data is Array:
		for entry: Variant in data:
			if entry is Dictionary and ["score", "levels", "difficulty"].all(func(key: String) -> bool: return entry.get(key) is float or entry.get(key) is int):
				board.add(str(entry.get("name", "")), int(entry.score), maxi(int(entry.levels), 0), clampi(int(entry.difficulty), 0, 2))
	return board
