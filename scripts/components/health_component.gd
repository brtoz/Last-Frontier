class_name HealthComponent
extends Node
## Can taşıyan her şeyin (oyuncu, birlik, zombi, bina) alt düğümü. Adı "HealthComponent" olmalı.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, source: Node)
signal died

@export var max_health := 100.0
var health := 0.0
var is_dead := false
## true iken `Targeting` bu düğümü hedef saymaz (ör. Karargâh'a sığınan köylü). Canı ve hasarı etkilemez.
var untargetable := false
## Can sıfırlanınca, ölmeden hemen önce sorulur: `func(source: Node) -> bool`. true dönerse ölüm olmaz, sonucu
## (canı yeniden ayarlamak dahil) sahibi uygulamıştır (Unit: kademeli kayıp).
var on_fatal := Callable()

func _ready() -> void:
	health = max_health

func take_damage(amount: float, source: Node = null) -> void:
	if is_dead or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	damaged.emit(amount, source)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		if on_fatal.is_valid() and on_fatal.call(source):
			return
		is_dead = true
		died.emit()

func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)

func set_health(value: float) -> void:
	health = clampf(value, 0.0, max_health)
	is_dead = health <= 0.0
	health_changed.emit(health, max_health)

## Bir düğümün HealthComponent'ini bulur; yoksa null.
static func of(node: Node) -> HealthComponent:
	if node == null:
		return null
	return node.get_node_or_null("HealthComponent") as HealthComponent
