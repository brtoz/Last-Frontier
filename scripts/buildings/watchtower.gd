class_name Watchtower
extends Building
## Gözetleme Kulesi. Askerler (D) "DefendPoint" noktasını savunma konumu olarak kullanır.
## Kule listesi: Watchtower.all(get_tree())
## Menzil (N): DefendPoint'e `range_reach` px yakın duran askerin atış menzili `range_multiplier()`
## (seviye × `TechManager.modifier("tower_range")`) ile çarpılır. Asker `Watchtower.range_mult_at` okur.

const GROUP := &"watchtowers"

## Askerin kulede sayılması için DefendPoint'e en çok bu yatay uzaklık (px).
@export var range_reach := 24.0

@onready var defend_point: Marker2D = $DefendPoint

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)

func get_defend_position() -> Vector2:
	return defend_point.global_position

## Kuledeki askerin menzil çarpanı (seviye × teknoloji).
func range_multiplier() -> float:
	return level_mult(&"range_mult") * TechManager.modifier(&"tower_range")

## `x`'te duran askerin menzil çarpanı: yakınındaki kulelerin en büyüğü, kule yoksa 1.0.
static func range_mult_at(tree: SceneTree, x: float) -> float:
	var best := 1.0
	for t in all(tree):
		if absf(t.get_defend_position().x - x) <= t.range_reach:
			best = maxf(best, t.range_multiplier())
	return best

## Sahnedeki tüm (yıkılmamış) kuleler.
static func all(tree: SceneTree) -> Array[Watchtower]:
	var out: Array[Watchtower] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is Watchtower and not n.is_queued_for_deletion():
			out.append(n)
	return out
