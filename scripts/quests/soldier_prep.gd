class_name SoldierPrep
## "Dört askere ulaş" hedefinin (`dort_asker` bayrağı) yolu: Kışla yoksa Kışla noktası, köylü azsa kamptaki kişi,
## değilse silah askısı. Son işçiyken kimse alınamıyorsa satır nedenini söyler: eksik yiyecek ya da dolu nüfus (o zaman
## ok Karargâh'ı gösterir). Görev satırı, görev oku ve inşa noktasındaki hedef işareti buna bakar.

const FLAG := "dort_asker"
const BARRACKS := "barracks"
const TEXT_BARRACKS := "Dört askere ulaş (önce Kışla)"  # i18n
const TEXT_RECRUIT := "Dört askere ulaş (önce birini işe al)"  # i18n
const TEXT_RECRUIT_SHORT := "Dört askere ulaş (işe almak için %s gerekli)"  # i18n
const TEXT_NO_ROOM := "Dört askere ulaş (önce Karargâh'ı geliştir)"  # i18n
const HEADQUARTERS := "headquarters"
## Bu kadar ya da daha az işçi varken, alınabilecek biri de varsa önce o gösterilir: yerleşim işçisiz kalmasın.
const FEW_WORKERS := 2

static func applies(o: QuestObjective) -> bool:
	return o != null and StringName(o.type) == QuestObjective.FLAG and o.target == FLAG

## Görev satırının metni (çevrilmiş ya da hedefin kendi metni).
static func text(tree: SceneTree, o: QuestObjective) -> String:
	if not Barracks.soldier_training_allowed(tree):
		return UiStyle.tx(TEXT_BARRACKS)
	if not _needs_people(tree):
		return o.description
	if not _full_hq(tree).is_empty():
		return UiStyle.tx(TEXT_NO_ROOM)
	var people := NightPrep.camp_people(tree)
	if not people.is_empty() and NightPrep.affordable(people).is_empty():
		return UiStyle.tx(TEXT_RECRUIT_SHORT) % BuildingData.format_cost((people[0] as Survivor).missing_cost())
	return UiStyle.tx(TEXT_RECRUIT)

## Okun göstereceği yerler.
static func targets(tree: SceneTree) -> Array:
	if not Barracks.soldier_training_allowed(tree):
		return QuestTarget.build_sites(tree, BARRACKS)
	if _needs_people(tree):
		var hq := _full_hq(tree)
		return hq if not hq.is_empty() else NightPrep.camp_people(tree)
	# Yerde silah varsa önce o: bedelsizdir.
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um != null and um.weapon_block() == &"" and not um.weapons().is_empty():
		return um.weapons()
	return tree.get_nodes_in_group(Const.GROUP_INTERACTABLES).filter(func(n: Node) -> bool:
		return n is RoleStand and (n as RoleStand).to_role == Const.ROLE_SOLDIER)

## Kampta bekleyen var ama hiçbirine yer yoksa yükseltilecek Karargâh; yoksa boş.
static func _full_hq(tree: SceneTree) -> Array[BuildSite]:
	if NightPrep.camp_people(tree, false).is_empty() or not NightPrep.camp_people(tree).is_empty():
		return []
	return QuestTarget.upgrade_sites(tree, HEADQUARTERS)

static func _needs_people(tree: SceneTree) -> bool:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null:
		return false
	return um.role_change_block(Const.ROLE_WORKER, Const.ROLE_SOLDIER) == &"last_worker" \
			or (um.get_units(Const.ROLE_WORKER).size() <= FEW_WORKERS and not NightPrep.affordable(NightPrep.camp_people(tree)).is_empty())
