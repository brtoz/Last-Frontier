extends Node2D
## MVP test haritası. Gündüz/gece renk geçişini uygular.

const DAY_COLOR := Color(1, 1, 1)
const NIGHT_COLOR := Color(0.35, 0.4, 0.6)
const DUSK_SEC := 10.0

@onready var _modulate: CanvasModulate = $CanvasModulate

func _process(_delta: float) -> void:
	_modulate.color = _target_color()

func _target_color() -> Color:
	var remaining := DayNightManager.current_phase_length() - DayNightManager.phase_time
	var t := clampf(1.0 - remaining / DUSK_SEC, 0.0, 1.0)
	if DayNightManager.is_night():
		return NIGHT_COLOR.lerp(DAY_COLOR, t)
	return DAY_COLOR.lerp(NIGHT_COLOR, t)
