extends "res://tests/karargah_ortak.gd"
## Gerçek geceler: yalnız Karargâh kurulu, askersiz lider Karargâh'ta bekler.

func _tests() -> void:
	check(await _play_nights(["Headquarters"], HQ_X, 2) == 0, "duvarsız, Karargâh'ta bekleyen ilk iki geceyi atlatır")
