class_name BuildingHealthBar
extends Node2D
## Binanın üstündeki can çubuğu (Karargâh, KARARLAR 82). Bina hasarlıyken görünür, tam candayken gizlidir.
## `height`: çubuğun ayak hizasından yüksekliği (px).

const SIZE := Vector2(60, 5)

@export var height := 96.0

var _health: HealthComponent

func _ready() -> void:
	_health = HealthComponent.of(get_parent())
	visible = false
	if _health != null:
		_health.health_changed.connect(func(_c: float, _m: float) -> void: refresh())
		refresh()

func ratio() -> float:
	return clampf(_health.health / maxf(_health.max_health, 0.001), 0.0, 1.0)

func refresh() -> void:
	# İlk okumada bileşen canını daha doldurmamış olabilir.
	visible = _health.health > 0.0 and ratio() < 0.999
	queue_redraw()

func _draw() -> void:
	draw_bar(self, Vector2(-SIZE.x * 0.5, -height), SIZE, ratio())

static func ratio_color(r: float) -> Color:
	return UiStyle.GOOD if r > 0.6 else (UiStyle.WARN if r > 0.3 else UiStyle.BAD)

static func draw_bar(on: CanvasItem, at: Vector2, size: Vector2, r: float) -> void:
	on.draw_rect(Rect2(at - Vector2.ONE, size + Vector2(2, 2)), Color(UiStyle.INK, 0.85))
	on.draw_rect(Rect2(at, Vector2(roundf(size.x * r), size.y)), ratio_color(r))
