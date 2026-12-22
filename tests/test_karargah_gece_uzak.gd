extends "res://tests/karargah_ortak.gd"
## Gerçek geceler: iki duvar kurulu, asker yok, lider uzakta.

func _tests() -> void:
	check(await _play_nights(WALLS, 2500.0, 2) == 0, "lider uzaktayken de ilk iki gece Karargâh düşmez")
