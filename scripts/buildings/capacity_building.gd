class_name CapacityBuilding
extends Building
## Kapasite binası (Aşama 9, A2): İlaç Deposu. `data.capacity_bonus` ({kaynak: miktar}) × seviye
## `capacity_mult` kadar kapasite ekler; hesap EconomyManager'da (Depo ile aynı model, `storage_capacity`
## teknolojisiyle çarpılır). Kurulunca/yıkılınca/seviye değişince yöneticiye haber verir.

const GROUP := &"capacity_buildings"

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	_notify()

func _exit_tree() -> void:
	_notify()

func _on_level_changed() -> void:
	_notify()

## Bu binanın kaynak başına katkısı.
func capacity_for(type: StringName) -> float:
	if data == null or not data.capacity_bonus.has(type):
		return 0.0
	return float(data.capacity_bonus[type]) * level_mult(&"capacity_mult")

func _notify() -> void:
	if is_inside_tree():
		get_tree().call_group(EconomyManager.GROUP, "mark_capacity_dirty")

## Yıkılmamış bütün kapasite binalarının `type` katkısı toplamı.
static func total_bonus(tree: SceneTree, type: StringName) -> float:
	var n := 0.0
	if tree == null:
		return n
	for b in tree.get_nodes_in_group(GROUP):
		if b is CapacityBuilding and b.is_inside_tree() and not b.is_queued_for_deletion() and not b.health.is_dead:
			n += (b as CapacityBuilding).capacity_for(type)
	return n
