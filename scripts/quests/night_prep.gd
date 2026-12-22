class_name NightPrep
## İlk gece hedefinin gündüz hazırlığı: kamptan birini işe al, birini silahlandır. Yapılan parça görev satırından
## düşer, ok sıradaki işin yerini gösterir. Kaynağı yetmeyen ya da şu an yapılamayan iş (kamp boş, yer yok) hedef
## gösterilmez; yapılacak başka iş kalmadıysa satır eksik kaynağı, o da yoksa geceyi beklemeyi söyler.
## Hazırlığı olan hedef: `day_description` dolu `survive_nights`; o metin iki iş de yapılabilirken gösterilir.

const TEXT_RECRUIT := "Geceye hazırlan: kamptan birini işe al"  # i18n
const TEXT_ARM := "Geceye hazırlan: silah askısında birini silahlandır"  # i18n
const TEXT_RECRUIT_SHORT := "Geceye hazırlan: işe almak için %s gerekli"  # i18n
const TEXT_ARM_SHORT := "Geceye hazırlan: silahlandırmak için %s gerekli"  # i18n
const TEXT_WAIT := "Geceyi duvarın arkasında bekle"  # i18n
## Kamptakilerin kimliği böyle başlar (`SurvivorCamp`).
const CAMP_ID_PREFIX := "kamp_"

static func applies(o: QuestObjective) -> bool:
	return o != null and StringName(o.type) == QuestObjective.SURVIVE_NIGHTS and o.day_description != "" \
		and not DayNightManager.is_night()

## Görev satırının metni. İki iş birden duruyorsa hedefin kendi metni (çevrilmemiş), yoksa çevrilmiş metin.
static func text(tree: SceneTree, o: QuestObjective) -> String:
	var recruits := _recruits(tree)
	var stands := _stands(tree)
	var can_recruit := not _affordable(recruits).is_empty()
	var can_arm := not _affordable(stands).is_empty()
	if can_recruit and can_arm:
		return o.day_description
	if can_recruit:
		return UiStyle.tx(TEXT_RECRUIT)
	if can_arm:
		return UiStyle.tx(TEXT_ARM)
	if not recruits.is_empty():
		return UiStyle.tx(TEXT_RECRUIT_SHORT) % BuildingData.format_cost((recruits[0] as Survivor).missing_cost())
	if not stands.is_empty():
		return UiStyle.tx(TEXT_ARM_SHORT) % BuildingData.format_cost((stands[0] as RoleStand).missing_resources())
	return UiStyle.tx(TEXT_WAIT)

## Okun göstereceği kişi, yoksa silah askısı (ikisinden de `from_x`'e en yakını); yapılacak iş yoksa boş.
static func targets(tree: SceneTree) -> Array[Interactable]:
	var out := _affordable(_recruits(tree))
	return out if not out.is_empty() else _affordable(_stands(tree))

## Kampta bekleyen ve alınabilecek kişiler; kamptan biri alındıysa boş. Yalnız yerleşimin bölgesindeki
## kamplar sayılır: komşu bölgeninkine gidip akşama dönülmez.
static func _recruits(tree: SceneTree) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null or um.rescued_ids.any(func(id: String) -> bool: return id.begins_with(CAMP_ID_PREFIX)):
		return out
	var home := RegionManager.region_at(SettlementBounds.hq_x(tree))
	for s in Survivor.all(tree):
		if s.get_survivor_id().begins_with(CAMP_ID_PREFIX) and s.can_interact(null) and s.has_room() \
				and (home == null or home.contains_x(s.global_position.x)):
			out.append(s)
	return out

## Bir köylüyü şimdi asker yapabilen askılar; asker varsa (ya da biri askıya yürüyorsa) boş.
static func _stands(tree: SceneTree) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null or um.expects_role(Const.ROLE_SOLDIER):
		return out
	for n in tree.get_nodes_in_group(Const.GROUP_INTERACTABLES):
		var s := n as RoleStand
		if s != null and s.to_role == Const.ROLE_SOLDIER and s.block_reason() == &"":
			out.append(s)
	return out

static func _affordable(list: Array[Interactable]) -> Array[Interactable]:
	return list.filter(func(it: Interactable) -> bool: return ResourceManager.can_afford(it.pay_cost(null)))
