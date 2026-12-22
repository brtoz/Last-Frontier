extends "res://tests/karargah_ortak.gd"
## Gerçek geceler: iki duvar kurulu, askersiz lider Karargâh'ta bekler.

func _tests() -> void:
	check(await _play_nights(WALLS, HQ_X, 2) == 0, "iki duvarla Karargâh'ta bekleyen ilk iki geceyi atlatır")
