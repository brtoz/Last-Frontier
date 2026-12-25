class_name NightPrep
## İlk gece hedefinin gündüz hazırlığı: kamptan birini işe al, birini silahlandır. Yapılan parça görev satırından
## düşer, ok sıradaki işin yerini gösterir. Kaynağı yetmeyen ya da şu an yapılamayan iş (kamp boş, yer yok) hedef
## gösterilmez; yapılacak başka iş kalmadıysa satır eksik kaynağı, o da yoksa duvarları
## (yükseltme ya da kazık), o da yoksa gündüz yerleşimde kalmayı, akşam geceyi beklemeyi söyler (`wait_text`).
## Hazırlığı olan hedef: `day_description` dolu `survive_nights`; o metin iki iş de yapılabilirken gösterilir.
## Beşinci gecenin büyük sürüsü hedefi (`HORDE_FLAG`) gündüz sırayla yıkılan ya da kurulmamış duvarı, onay bekleyen büyük
## onarımı, yükseltmeyi, kamptaki kişiyi, silah askısını, nüfus doluysa Karargâh'ın yükseltmesini, duvarlara yapılacak iş kalmadıysa
## boş bina noktasını ve kazığı gösterir (`step`); hiçbirine kaynak yoksa hedefin kendi metni kalır ve ok
## sönmüş olur. Kazık bir geceliktir: büyük sürünün gününden önce satır yalnız o geceyi söyler.
## Yerde vurulan bir askerin silahı duruyorsa (KARARLAR 109) yıkık duvardan hemen sonra o gelir: bedelsizdir; onay bekleyen onarım ondan sonradır.
## 10. günden sonra savaşabilecek asker azaldıysa silah askısı da onarımdan ve yükseltmeden önce gelir (`_urgent_stands`).
## 10. günden (`ResearchTree.guide_from_day`) başlayarak duvar onarımından hemen sonra Araştırma Masası'nın önerdiği araştırma gelir.
## Telsiz ikmali ve kilometre taşı bonusu (KARARLAR 116): bekleyen olağan ikmal, yıkılan giderildikten hemen sonra söylenir
## (bedeli yalnız yiyecektir, 60 sn bekler); seçim bekleyen bonus onarımdan sonra (bedelsizdir, beklemez); büyük ikmal en sonda,
## kazıktan önce: depoda artan kaynağın harcamasıdır, duvarın ve binanın önüne geçmez.
## Aynı sıra, uzak hedefi yarına kalan (`DayTrip`) ya da yolu açılan görevin satırında da kullanılır (`step`).

const TEXT_RECRUIT := "Geceye hazırlan: kamptan birini işe al"  # i18n
const TEXT_ARM := "Geceye hazırlan: silah askısında birini silahlandır"  # i18n
const TEXT_WEAPON := "Geceye hazırlan: yerdeki silahı birine ver"  # i18n
const TEXT_RECRUIT_SHORT := "Geceye hazırlan: işe almak için %s gerekli"  # i18n
const TEXT_ARM_SHORT := "Geceye hazırlan: silahlandırmak için %s gerekli"  # i18n
const TEXT_WALLS := "Geceye hazırlan: duvarları güçlendir"  # i18n
const TEXT_REPAIR := "Geceye hazırlan: hasarlı duvarı onart"  # i18n
const TEXT_HQ := "Geceye hazırlan: Karargâh'ı geliştir"  # i18n
const TEXT_RESEARCH := "Geceye hazırlan: Araştırma Masası'nda araştırma başlat"  # i18n
const TEXT_BUILD := "Geceye hazırlan: yeni bir bina kur"  # i18n
const TEXT_SUPPLY := "İkmal bekliyor: Karargâh'ın yanında yiyecekle öde"  # i18n
const TEXT_BIG_SUPPLY := "Büyük ikmal bekliyor: Karargâh'ın yanında öde"  # i18n
const TEXT_BONUS := "Karargâh'ın yanındaki panodan bir bonus seç"  # i18n
const TEXT_WAIT := "Geceyi duvarın arkasında bekle"  # i18n
const TEXT_WAIT_DAY := "Şimdilik iş yok: malzeme biriktir, yerleşimde kal"  # i18n
const TEXT_HORDE := "Beşinci geceye hazırlan: duvarları güçlendir"  # i18n
const TEXT_HORDE_REPAIR := "Beşinci geceye hazırlan: hasarlı duvarı onart"  # i18n
const TEXT_HORDE_RECRUIT := "Beşinci geceye hazırlan: kamptan birini işe al"  # i18n
const TEXT_HORDE_ARM := "Beşinci geceye hazırlan: birini silahlandır"  # i18n
const TEXT_HORDE_WEAPON := "Beşinci geceye hazırlan: yerdeki silahı birine ver"  # i18n
const TEXT_HORDE_HQ := "Beşinci geceye hazırlan: Karargâh'ı geliştir"  # i18n
const TEXT_HORDE_BUILD := "Beşinci geceye hazırlan: yeni bir bina kur"  # i18n
## Hazırlık adımı (`step`) → [sıradan gecenin, büyük sürünün metni].
const STEP_TEXTS := {
	&"walls": [TEXT_WALLS, TEXT_HORDE], &"recruit": [TEXT_RECRUIT, TEXT_HORDE_RECRUIT], &"arm": [TEXT_ARM, TEXT_HORDE_ARM],
	&"weapon": [TEXT_WEAPON, TEXT_HORDE_WEAPON],
	&"repair": [TEXT_REPAIR, TEXT_HORDE_REPAIR], &"research": [TEXT_RESEARCH, TEXT_RESEARCH],
	&"supply": [TEXT_SUPPLY, TEXT_SUPPLY], &"big_supply": [TEXT_BIG_SUPPLY, TEXT_BIG_SUPPLY], &"bonus": [TEXT_BONUS, TEXT_BONUS],
	&"hq": [TEXT_HQ, TEXT_HORDE_HQ], &"build": [TEXT_BUILD, TEXT_HORDE_BUILD], &"stakes": [TEXT_WALLS, TEXT_HORDE],
}
const WAVES: WaveConfig = preload("res://data/zombies/wave_config.tres")
const LEADER: LeaderConfig = preload("res://data/player/leader.tres")
const HORDE_FLAG := "besinci_gece"
## Kamptakilerin kimliği böyle başlar (`SurvivorCamp`).
const CAMP_ID_PREFIX := "kamp_"

## Şu an önerilen boş bina noktaları (ayrılan bedelin özeti → {düğüm kimliği → true}): `_open_plots`'un eşik payı için.
## Ayrılan bedelle ve bedelsiz sorular ayrı tutulur: biri ötekinin önerisini silmesin.
static var _offered_plots := {}

## Önerilen noktaların belleğini siler (yükleme: eski sahnenin düğüm kimlikleri kalmasın).
static func reset() -> void:
	_offered_plots.clear()

static func applies(o: QuestObjective) -> bool:
	return o != null and not DayNightManager.is_night() \
		and (_is_horde(o) or (StringName(o.type) == QuestObjective.SURVIVE_NIGHTS and o.day_description != ""))

static func _is_horde(o: QuestObjective) -> bool:
	return StringName(o.type) == QuestObjective.FLAG and o.target == HORDE_FLAG

## Akşam ya da gece mi: dalga okunun çıktığı saatten sabaha kadar.
static func is_evening() -> bool:
	return DayNightManager.is_night() or DayNightManager.phase_time >= DayNightManager.day_length - WAVES.side_warning_sec

## Yapılacak iş kalmayınca satır (çevrilmiş).
static func wait_text() -> String:
	return UiStyle.tx(TEXT_WAIT if is_evening() else TEXT_WAIT_DAY)

## Görev satırının metni. İki iş birden duruyorsa hedefin kendi metni (çevrilmemiş), yoksa çevrilmiş metin.
static func text(tree: SceneTree, o: QuestObjective) -> String:
	if _is_horde(o):
		var next := step(tree)
		if next.is_empty():
			return o.description
		var one_night: bool = next[0] == &"stakes" and DayNightManager.day < WAVES.big_wave_first_day
		return UiStyle.tx(STEP_TEXTS[next[0]][0 if one_night else 1])
	var recruits := _recruits(tree)
	var stands := _stands(tree)
	var can_recruit := not affordable(recruits).is_empty()
	var can_arm := not affordable(stands).is_empty()
	if can_recruit and can_arm:
		return o.day_description
	if can_recruit:
		return UiStyle.tx(TEXT_RECRUIT)
	if can_arm:
		return UiStyle.tx(TEXT_WEAPON if stands[0] is DroppedWeapon else TEXT_ARM)
	if not recruits.is_empty():
		return UiStyle.tx(TEXT_RECRUIT_SHORT) % BuildingData.format_cost((recruits[0] as Survivor).missing_cost())
	if not stands.is_empty():
		return UiStyle.tx(TEXT_ARM_SHORT) % BuildingData.format_cost((stands[0] as RoleStand).missing_resources())
	return wait_text() if _wall_sites(tree).is_empty() else UiStyle.tx(TEXT_WALLS)

## Okun göstereceği kişi, yoksa silah askısı (ikisinden de `from_x`'e en yakını); yapılacak iş yoksa boş.
static func targets(tree: SceneTree, o: QuestObjective) -> Array[Interactable]:
	if _is_horde(o):
		return step_places(tree)
	var out := affordable(_recruits(tree))
	if out.is_empty():
		out = affordable(_stands(tree))
	return _wall_sites(tree) if out.is_empty() and _recruits(tree).is_empty() and _stands(tree).is_empty() else out

## Sıradaki hazırlığın yerleri; yoksa boş.
static func step_places(tree: SceneTree, reserve := {}) -> Array[Interactable]:
	var none: Array[Interactable] = []
	var next := step(tree, reserve)
	return none if next.is_empty() else next[1]

## Sıradan geceye hazırlığın satırı (çevrilmiş).
static func step_text(tree: SceneTree, reserve := {}) -> String:
	var next := step(tree, reserve)
	return wait_text() if next.is_empty() else UiStyle.tx(STEP_TEXTS[next[0]][0])

## Geceden önce şimdi ödenebilen sıradaki iş: [adım (`STEP_TEXTS`), yerler]; yoksa boş. `reserve`: ayrılan bedel,
## onu eksiltecek iş gösterilmez.
static func step(tree: SceneTree, reserve := {}) -> Array:
	var empty := _missing_walls(tree, reserve)
	if not empty.is_empty():
		return [&"walls", empty]
	var loose := _loose_weapons(tree)
	if not loose.is_empty():
		return [&"weapon", loose]
	var few := _urgent_stands(tree, reserve)
	if not few.is_empty():
		return [&"arm", few]
	var drop := _supply(tree, false, reserve)
	if not drop.is_empty():
		return [&"supply", drop]
	var walls := _wall_sites(tree, reserve)
	var broken := walls.filter(func(i: Interactable) -> bool: return (i as BuildSite).repair_wall() != null)
	if not broken.is_empty():
		return [&"repair", broken]
	var board := _bonus_board(tree)
	if not board.is_empty():
		return [&"bonus", board]
	var desks := _research_desks(tree, reserve)
	if not desks.is_empty():
		return [&"research", desks]
	var upgrades := walls.filter(func(i: Interactable) -> bool: return (i as BuildSite).stake_wall() == null)
	if not upgrades.is_empty():
		return [&"walls", upgrades]
	var people := affordable(camp_people(tree), reserve)
	if not people.is_empty():
		return [&"recruit", people]
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um != null and _has_spare_worker(um):
		var stands := affordable(_open_stands(tree), reserve)
		if not stands.is_empty():
			return [&"arm", stands]
	# Yer kalmadı: biriken odun ve metal yeni kişilere yer açar.
	if Settlement.population() >= Settlement.population_cap():
		var hq: Array[Interactable] = []
		hq.assign(QuestTarget.upgrade_sites(tree, SoldierPrep.HEADQUARTERS).filter(func(s: BuildSite) -> bool: return s.can_upgrade()))
		hq = affordable(hq, reserve)
		if not hq.is_empty():
			return [&"hq", hq]
	var plots := _open_plots(tree, reserve)
	if not plots.is_empty():
		return [&"build", plots]
	var big := _supply(tree, true, reserve)
	if not big.is_empty():
		return [&"big_supply", big]
	if walls.is_empty():
		return []
	return [&"stakes", walls]

## Gecenin yıktığı şimdi giderilebilir mi: kurulabilecek yıkık duvar, verilebilecek yerdeki silah ya da azalan
## askerin yerine silahlandırılabilecek köylü.
static func is_broken(tree: SceneTree) -> bool:
	return _missing_walls(tree).any(func(i: Interactable) -> bool: return (i as BuildSite).was_destroyed) \
			or not _loose_weapons(tree).is_empty() or not _urgent_stands(tree).is_empty()

## Yerleşim geceden hasarlı mı çıktı (bedeli yetsin yetmesin): yıkılmış ve yeniden kurulmamış duvar ya da yerde silah.
## Sabahı dışarıda karşılayan lider buna göre eve çağrılır (`DayTrip.holds_for_repairs`).
static func is_damaged(tree: SceneTree) -> bool:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um != null and not um.weapons().is_empty():
		return true
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s != null and s.revealed and s.was_destroyed and s.state != BuildSite.State.BUILT and s.building_data != null \
				and s.building_data.id == SettlementBounds.WALL_ID:
			return true
	return false

## Bedeli şimdi ödenebilen bekleyen ikmal sandığı (`big`: büyük ikmal mi); yoksa boş. Hiçbir şey bırakmayacak
## (depo dolu, kişi gelmiyor) sandık önerilmez (KARARLAR 117).
static func _supply(tree: SceneTree, big: bool, reserve := {}) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var sm := SupplyManager.find(tree)
	if sm == null or not sm.is_waiting() or sm.is_big() != big:
		return out
	for n in tree.get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if n is SupplyDrop and (n as SupplyDrop).can_interact(null) and not sm.is_useless():
			out.append(n)
	return affordable(out, reserve)

## Seçim bekleyen kilometre taşı panosu; yoksa boş.
static func _bonus_board(tree: SceneTree) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var mm := MilestoneManager.find(tree)
	if mm == null or not mm.has_pending():
		return out
	for n in tree.get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if n is MilestonePoint and (n as MilestonePoint).can_interact(null):
			out.append(n)
	return out

## Yerleşim ayakta mı: iki yanın en içteki duvarı kurulu ve savaşabilecek asker `prep_min_soldiers` ya da fazla.
## Yıkılanı gidermeden uzağa çıkma muafiyeti yalnız böyle yerleşime tanınır (`DayTrip.holds_for_repairs`).
static func is_stable(tree: SceneTree) -> bool:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null or _fit_soldiers(um) < LEADER.prep_min_soldiers:
		return false
	var inner := {}  # yan (-1, 1) → merkeze en yakın duvar noktası
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or s.building_data.id != SettlementBounds.WALL_ID or not s.revealed:
			continue
		var side := signf(s.global_position.x - SettlementBounds.CENTER_X)
		if not inner.has(side) or absf(s.global_position.x) < absf((inner[side] as BuildSite).global_position.x):
			inner[side] = s
	return inner.values().all(func(s: BuildSite) -> bool: return s.state == BuildSite.State.BUILT)

## Savaşabilecek asker sayısı: bakım istemeyen askerler ve silaha yürüyen köylüler.
static func _fit_soldiers(um: UnitManager) -> int:
	return um.get_units().filter(func(u: Unit) -> bool:
		return (u.role == Const.ROLE_SOLDIER and not u.needs_care()) or u.has_pending_role()).size()

## Savaşabilecek asker `LeaderConfig.prep_min_soldiers`'ın altındaysa (`prep_first_from_day`'den sonra) bedeli ödenebilen
## silah askıları; değilse boş.
static func _urgent_stands(tree: SceneTree, reserve := {}) -> Array[Interactable]:
	var none: Array[Interactable] = []
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null or DayNightManager.day < LEADER.prep_first_from_day or not _has_spare_worker(um):
		return none
	return none if _fit_soldiers(um) >= LEADER.prep_min_soldiers else affordable(_open_stands(tree), reserve)

## İşçi askerden az kalmasın: gelir kesilir.
static func _has_spare_worker(um: UnitManager) -> bool:
	return um.get_units(Const.ROLE_WORKER).size() > maxi(SoldierPrep.FEW_WORKERS, um.get_units(Const.ROLE_SOLDIER).size())

## Bedeli şimdi ödenebilen kurulmamış ya da yıkılmış duvarlar.
static func _missing_walls(tree: SceneTree, reserve := {}) -> Array[Interactable]:
	var out: Array[Interactable] = []
	for s in QuestTarget.build_sites(tree, SettlementBounds.WALL_ID, 99):
		if s.building_data.id == SettlementBounds.WALL_ID:
			out.append(s)
	return affordable(out, reserve)

## Şimdi ödenip kurdurulabilen boş bina noktaları. Kurulacak ya da yükseltilecek duvar kaynak bekliyorsa boş:
## biriken odun ve metal önce duvarındır.
static func _open_plots(tree: SceneTree, reserve := {}) -> Array[Interactable]:
	var out: Array[Interactable] = []
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or not s.revealed:
			continue
		var is_empty := s.state == BuildSite.State.EMPTY
		if s.building_data.id == SettlementBounds.WALL_ID:
			if is_empty or s.has_open_upgrade():
				return []
		elif is_empty and not s.is_locked() and not s.is_gated() and not s.missing_builder():
			out.append(s)
	# Eşik payı: nokta ancak bedelinden `prep_build_margin` fazlası varken önerilir, önerildikten sonra bedeli ödenebildikçe
	# kalır. Stok bedelin çevresinde oynarken satır "bina kur" ile "duvarları güçlendir" arasında gidip gelmesin.
	var margin := {}
	for type: StringName in reserve:
		margin[type] = int(reserve[type])
	for type: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
		margin[type] = int(margin.get(type, 0)) + LEADER.prep_build_margin
	var offered: Dictionary = _offered_plots.get(reserve.hash(), {})
	var kept: Array[Interactable] = []
	var ids := {}
	for s: BuildSite in affordable(out, reserve):
		if offered.has(s.get_instance_id()) or ResourceManager.can_afford(_with_reserve(s.pay_cost(null), margin)):
			kept.append(s)
			ids[s.get_instance_id()] = true
	_offered_plots[reserve.hash()] = ids
	return kept

## Önerilen araştırması (`ResearchManager.suggested`) başlatılabilen masa.
static func _research_desks(tree: SceneTree, reserve := {}) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var rm := ResearchManager.find(tree)
	var next := rm.suggested() if rm != null else null
	if next == null or not ResourceManager.can_afford(_with_reserve(next.cost, reserve)):
		return out
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s != null and s.desk_research() != null:
			out.append(s)
	return out

## Onarımı, yükseltmesi ya da kazığı şimdi ödenebilen duvarlar.
static func _wall_sites(tree: SceneTree, reserve := {}) -> Array[Interactable]:
	var out: Array[Interactable] = []
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s != null and s.state == BuildSite.State.BUILT and s.building_data.id == SettlementBounds.WALL_ID and not s.pay_cost(null).is_empty():
			out.append(s)
	return affordable(out, reserve)

## Kampta bekleyen ve alınabilecek kişiler; kamptan biri alındıysa boş. Yalnız yerleşimin bölgesindeki
## kamplar sayılır: komşu bölgeninkine gidip akşama dönülmez.
static func _recruits(tree: SceneTree) -> Array[Interactable]:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null or um.rescued_ids.any(func(id: String) -> bool: return id.begins_with(CAMP_ID_PREFIX)):
		return []
	return camp_people(tree)

## Yerleşimin bölgesindeki kamplarda bekleyen kişiler; `room_only` ise yalnız yerleşimde yeri olanlar.
static func camp_people(tree: SceneTree, room_only := true) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var home := RegionManager.region_at(SettlementBounds.hq_x(tree))
	for s in Survivor.all(tree):
		if s.get_survivor_id().begins_with(CAMP_ID_PREFIX) and s.can_interact(null) and (s.has_room() or not room_only) \
				and (home == null or home.contains_x(s.global_position.x)):
			out.append(s)
	return out

## İlk askeri yapabilen yer: yerdeki silah, yoksa askılar; asker varsa (ya da biri askıya yürüyorsa) boş.
static func _stands(tree: SceneTree) -> Array[Interactable]:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	var none: Array[Interactable] = []
	if um == null or um.expects_role(Const.ROLE_SOLDIER):
		return none
	var loose := _loose_weapons(tree)
	return loose if not loose.is_empty() else _open_stands(tree)

## Şimdi bir köylüye verilebilecek yerdeki silahlar. Asker varken köylü `SoldierPrep.FEW_WORKERS`'a inmişse boş.
static func _loose_weapons(tree: SceneTree) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um == null or um.weapon_block() != &"" or DayNightManager.is_night():
		return out
	if um.expects_role(Const.ROLE_SOLDIER) and um.get_units(Const.ROLE_WORKER).size() <= SoldierPrep.FEW_WORKERS:
		return out
	out.assign(um.weapons())
	return out

## Bir köylüyü şimdi asker yapabilen askılar.
static func _open_stands(tree: SceneTree) -> Array[Interactable]:
	var out: Array[Interactable] = []
	for n in tree.get_nodes_in_group(Const.GROUP_INTERACTABLES):
		var s := n as RoleStand
		if s != null and s.to_role == Const.ROLE_SOLDIER and s.block_reason() == &"":
			out.append(s)
	return out

static func affordable(list: Array[Interactable], reserve := {}) -> Array[Interactable]:
	return list.filter(func(it: Interactable) -> bool: return ResourceManager.can_afford(_with_reserve(it.pay_cost(null), reserve)))

## Bedelin ayrılanla ortak kaynakları, ayrılan miktar eklenmiş olarak; ayrılmayan kaynağa dokunmayan iş serbesttir.
static func _with_reserve(cost: Dictionary, reserve: Dictionary) -> Dictionary:
	var out := {}
	for type in cost:
		out[type] = int(cost[type]) + int(reserve.get(StringName(type), 0))
	return out
