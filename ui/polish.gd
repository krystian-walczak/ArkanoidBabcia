class_name Polish
extends RefCounted
## Polish plural forms: 1 życie, 2 życia, 5 żyć.


static func photos(n: int) -> String:
	return plural(n, "zdjęcie", "zdjęcia", "zdjęć")


static func plural(n: int, one: String, few: String, many: String) -> String:
	if n == 1:
		return "%d %s" % [n, one]
	var tens := n % 100
	var units := n % 10
	if units >= 2 and units <= 4 and (tens < 12 or tens > 14):
		return "%d %s" % [n, few]
	return "%d %s" % [n, many]


static func lives(n: int) -> String:
	return plural(n, "życie", "życia", "żyć")


static func points(n: int) -> String:
	return plural(n, "punkt", "punkty", "punktów")
