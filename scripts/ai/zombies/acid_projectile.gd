class_name AcidProjectile
extends Node2D
## Spitter'ın asit topu (yer tutucu görsel). Hedefe doğru uçar; duvara takılmaz (yay çizerek aşar).
## Varınca hedef hâlâ canlıysa `HealthComponent.take_damage(damage, source)` uygular.

var target: Node2D = null
var damage := 6.0
var speed := 260.0
var source: Variant = null
## Hedefe bu yatay mesafeye gelince isabet sayılır.
const HIT_DISTANCE := 6.0

func _ready() -> void:
	var dot := Polygon2D.new()
	dot.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)])
	dot.color = Color(0.55, 0.9, 0.2)
	add_child(dot)

func _physics_process(delta: float) -> void:
	if not Targeting.is_alive(target):
		queue_free()
		return
	var aim := target.global_position + Vector2(0, -10)
	var to := aim - global_position
	if to.length() <= HIT_DISTANCE + speed * delta:
		var hc := HealthComponent.of(target)
		if hc:
			hc.take_damage(damage, source if is_instance_valid(source) else null)
		queue_free()
		return
	global_position += to.normalized() * speed * delta
