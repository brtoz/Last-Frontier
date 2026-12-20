extends Node2D
## Oyun haritası. Gündüz/gece renk geçişi `Visuals/DayNight` (DayNightVisual, S) düğümündedir.

## Keşif zombi grupları bu günden önce ortaya çıkmaz: oyun başlar başlamaz çevrede zombi olmasın
## (ilk gün Karargâh'ı kurma ve toparlanma günüdür). 1: hemen.
@export var encounter_first_day := 2

func _ready() -> void:
	# Noktaların ilk grubu ertelenmiş çağrıyla doğar; ondan önce ayarlanır.
	for p in find_children("*", "EncounterPoint", true, false):
		(p as EncounterPoint).first_spawn_day = encounter_first_day
