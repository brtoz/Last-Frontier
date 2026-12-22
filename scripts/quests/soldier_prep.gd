class_name SoldierPrep
## "Dört askere ulaş" hedefinin (`dort_asker` bayrağı) yolu: Kışla yoksa Kışla noktası, köylü azsa kamptaki kişi,
## değilse silah askısı. Görev satırı, görev oku ve inşa noktasındaki hedef işareti buna bakar.

const FLAG := "dort_asker"
const BARRACKS := "barracks"
const TEXT_BARRACKS := "Dört askere ulaş (önce Kışla)"  # i18n
const TEXT_RECRUIT := "Dört askere ulaş (önce birini işe al)"  # i18n
## Bu kadar ya da daha az işçi varken, alınabilecek biri de varsa önce o gösterilir: yerleşim işçisiz kalmasın.
const FEW_WORKERS := 2

static func applies(o: QuestObjective) -> bool:
	return o != null and StringName(o.type) == QuestObjective.FLAG and o.target == FLAG

## Görev satırının metni (çevrilmiş ya da hedefin kendi metni).
static func text(tree: SceneTree, o: QuestObjective) -> String:
	if not Barracks.soldier_training_allowed(tree):
		return UiStyle.tx(TEXT_BARRACKS)
	return UiStyle.tx(TEXT_RECRUIT) if _needs_people(tree) else o.description

## Kurulacak Kışla noktası (kurulu ya da yapımı sürüyorsa boş).
static func build_sites(tree: SceneTree) -> Array[BuildSite]:
	if Barracks.soldier_training_allowed(tree):
		return []
	return QuestTarget.build_sites(tree, BARRACKS)

## Okun göstereceği yerler.
static func targets(tree: SceneTree) -> Array:
	if not Barracks.soldier_training_allowed(tree):
		return build_sites(tree)
	if _needs_people(tree):
		return NightPrep.affordable(NightPrep.camp_people(tree))
	return tree.get_nodes_in_group(Const.GROUP_INTERACTABLES).filter(func(n: Node) -> bool:
		return n is RoleStand and (n as RoleStand).to_role == Const.ROLE_SOLDIER)

static func _needs_people(tree: SceneTree) -> bool:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null:
		return false
	return um.role_change_block(Const.ROLE_WORKER, Const.ROLE_SOLDIER) == &"last_worker" \
			or (um.get_units(Const.ROLE_WORKER).size() <= FEW_WORKERS and not NightPrep.affordable(NightPrep.camp_people(tree)).is_empty())
