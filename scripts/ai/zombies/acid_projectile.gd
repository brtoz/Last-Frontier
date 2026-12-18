class_name AcidProjectile
extends Node2D
## Spitter'ın asit topu (yer tutucu görsel). Hedefe doğru uçar; duvara takılmaz (yay çizerek aşar).
## Varınca hedef hâlâ canlıysa `HealthComponent.take_damage(damage, source)` uygular.
## T: `NodePool` ile yeniden kullanılır (zombi `acid` havuzundan alır); iş bitince havuza döner.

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

## Havuzdan her alınışta ilk değerler.
func pool_reset() -> void:
	target = null
	damage = 6.0
	speed = 260.0
	source = null

func _physics_process(delta: float) -> void:
	if not Targeting.is_alive(target):
		_finish()
		return
	var aim := target.global_position + Vector2(0, -10)
	var to := aim - global_position
	if to.length() <= HIT_DISTANCE + speed * delta:
		var hc := HealthComponent.of(target)
		if hc:
			hc.take_damage(damage, source if is_instance_valid(source) else null)
		_finish()
		return
	global_position += to.normalized() * speed * delta

## Havuzdan geldiyse havuza döner, değilse silinir.
func _finish() -> void:
	target = null
	source = null
	NodePool.release_or_free(self)
