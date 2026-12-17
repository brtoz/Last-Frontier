class_name Watchtower
extends Building
## Gözetleme Kulesi. Askerler (D) "DefendPoint" noktasını savunma konumu olarak kullanır.
## Kule listesi: Watchtower.all(get_tree())

const GROUP := &"watchtowers"

@onready var defend_point: Marker2D = $DefendPoint

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)

func get_defend_position() -> Vector2:
	return defend_point.global_position

## Sahnedeki tüm (yıkılmamış) kuleler.
static func all(tree: SceneTree) -> Array[Watchtower]:
	var out: Array[Watchtower] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is Watchtower and not n.is_queued_for_deletion():
			out.append(n)
	return out
