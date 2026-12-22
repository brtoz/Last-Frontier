extends "res://tests/karargah_ortak.gd"
## Gerçek geceler: duvarsız, askersiz, lider uzakta. Yerleşim er geç düşer.

func _tests() -> void:
	var fell := await _play_nights(["Headquarters"], 2500.0, 10, 60.0)
	check(fell >= 3 and fell <= 10, "savunmasız ve askersiz yerleşim en geç 10. gece düşer (%d)" % fell)
