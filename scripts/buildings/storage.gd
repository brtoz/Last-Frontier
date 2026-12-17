class_name Storage
extends Building
## Depo (GDD 8.2). Her tamamlanmış depo kaynak kapasitesini artırır; hesap EconomyManager'da
## (data/economy/economy.tres). Kurulunca/yıkılınca yöneticiye haber verir.

const GROUP := &"storages"

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	_notify()

func _exit_tree() -> void:
	_notify()

func _notify() -> void:
	if is_inside_tree():
		get_tree().call_group(EconomyManager.GROUP, "mark_capacity_dirty")

## Yıkılmamış depo sayısı.
static func count(tree: SceneTree) -> int:
	var n := 0
	for s in tree.get_nodes_in_group(GROUP):
		if s is Storage and s.is_inside_tree() and not s.is_queued_for_deletion() and not s.health.is_dead:
			n += 1
	return n
