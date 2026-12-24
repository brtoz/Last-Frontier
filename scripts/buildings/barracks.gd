class_name Barracks
extends SoldierBonusBuilding
## Kışla (Aşama 9, A2, GDD 8.2).
## - İlk askerden sonrakiler yalnız Kışla kuruluyken yetişir (ilkine Karargâh yeter): `UnitManager.can_change_role` bunu
##   `Barracks.soldier_training_allowed(tree)` ile sorar. Kışla inşa noktası olmayan sahnelerde (birim
##   testleri, bench) şart yoktur. Var olan askerler Kışla yokken de kalır (eski kayıtlar dahil).
## - Askerlere hasar bonusu (+%10, seviye 2'de +%20): `SoldierBonusBuilding`.

const GROUP := &"barracks"
const BUILDING_ID := &"barracks"

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)

## İşçi askere çevrilebilir mi: Kışla kurulu ya da sahnede Kışla inşa noktası yok.
static func soldier_training_allowed(tree: SceneTree) -> bool:
	if tree == null:
		return true
	for b in tree.get_nodes_in_group(GROUP):
		if b is Barracks and not b.is_queued_for_deletion():
			return true
	for s in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var d: Variant = s.get("building_data")
		if d is BuildingData and StringName((d as BuildingData).id) == BUILDING_ID:
			return false
	return true
