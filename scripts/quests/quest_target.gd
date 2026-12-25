class_name QuestTarget
## Görev hedefinin dünyadaki yeri (Aşama 1b): ekran kenarındaki görev oku (`QuestArrow`) ve inşa noktasındaki
## hedef işareti (`BuildSiteVisual`) buna bakar. Gece hedefinin yeri gündüz
## hazırlığıdır (`NightPrep`); dört asker hedefinin yolu `SoldierPrep`'tedir. Yeri olmayan hedefte (zombi öldür, topla, karar) NAN.

## Yapımı duvar halkasına ait, bina zincirinde yer tutmayan binalar.
const RING_IDS: Array[String] = ["wall", "watchtower"]
## Engelin bedeli ödendi, iş köylülerde: görev satırı bunu söyler, ok yerleşimdeki sıradaki hazırlığı (`NightPrep.step`),
## o yoksa Karargâh'ı gösterir.
const TEXT_CLEARING := "Köylüler yolu açıyor: bu arada yerleşimi güçlendir"  # i18n

## Hedefe götürülecek malzeme eksik ve yapılacak hazırlık yok.
const TEXT_GATHER := "Görev için malzeme biriktir: %s eksik"  # i18n
## Eksik malzemeyi köylüler toplayamıyor (ilaç): bulunduğu bölge, üreten Hastane ya da onu üretmenin yolu.
const TEXT_FIND := "%s eksik: %s bölgesinde ara"  # i18n
const TEXT_MAKING := "Hastane ilaç hazırlıyor: %s eksik"  # i18n
const TEXT_PRODUCE := "%s eksik: İlaç Üretimi'ni araştır, Hastane kur"  # i18n

## Hedefin `from_x`'e en yakın yerinin x'i; yoksa NAN. `built`: bina hedefinde şimdiye dek kurulan sayı.
static func x_for(tree: SceneTree, o: QuestObjective, from_x: float, built := 0) -> float:
	if StringName(o.type) == QuestObjective.REACH_REGION:
		var r := RegionManager.get_region(StringName(o.target))
		return r.center_x() if r != null and not r.contains_x(from_x) else NAN
	if is_being_cleared(tree, o):
		return home_x(tree, from_x)
	return _nearest(nodes_for(tree, o, built), from_x)

## Yerleşimde yapılacak sıradaki hazırlığın yeri; yapılacak iş yoksa Karargâh. `wait_at_wall`: iş yokken satır
## duvarın arkasında beklemeyi söylüyor (akşam), `from_x`'e yakın yandaki duvar döner.
static func home_x(tree: SceneTree, from_x: float, reserve := {}, wait_at_wall := false) -> float:
	var x := _nearest(NightPrep.step_places(tree, reserve), from_x)
	if not is_nan(x):
		return x
	var hq_x := SettlementBounds.hq_x(tree)
	return SettlementBounds.edge_x(tree, signf(from_x - hq_x)) if wait_at_wall else hq_x

## Yolculuk hesabının (`DayTrip`) hedefi: `x_for` gibi, ama bölgeye gitme hedefinde bölgenin yakın sınırı.
static func trip_x(tree: SceneTree, o: QuestObjective, from_x: float, built := 0) -> float:
	if StringName(o.type) == QuestObjective.REACH_REGION:
		var r := RegionManager.get_region(StringName(o.target))
		return clampf(from_x, r.x_min() + 1.0, r.x_max() - 1.0) if r != null and not r.contains_x(from_x) else NAN
	return x_for(tree, o, from_x, built)

## Hedef yarına kalınca harcanmaması gereken bedel: açılacak engelinki ya da hedefe götürülecek malzeme.
static func reserve(tree: SceneTree, o: QuestObjective) -> Dictionary:
	for n: Node in nodes_for(tree, o) if StringName(o.type) == QuestObjective.UNLOCK_REGION else []:
		return (n as RegionObstacle).pay_cost(null)
	return supply_cost(tree, o)

## Hedefe yerleşimden götürülecek malzemenin tamamı; malzeme istemeyen hedefte boş.
static func supply_cost(tree: SceneTree, o: QuestObjective) -> Dictionary:
	var p := _supply_point(tree, o)
	return p.pay_cost(null) if p != null else {}

## Hedefe yerleşimden götürülecek malzemenin eksiği; malzeme istemeyen ya da bedeli yeten hedefte boş.
static func missing_goods(tree: SceneTree, o: QuestObjective) -> Dictionary:
	var out := {}
	var cost := supply_cost(tree, o)
	for type: StringName in cost:
		var lack := int(cost[type]) - ResourceManager.get_amount(type)
		if lack > 0:
			out[type] = lack
	return out

## Eksikler arasında köylülerin toplayamadığı, liderin de çantasında yetecek kadar taşımadığı ilk tür; yoksa boş.
static func missing_type(tree: SceneTree, o: QuestObjective) -> StringName:
	var bag := PlayerBag.of(tree.get_first_node_in_group(Const.GROUP_PLAYER))
	var missing := missing_goods(tree, o)
	for type: StringName in missing:
		if not ResourcePickup.CONFIG.types.has(type) and (bag == null or bag.get_amount(type) < int(missing[type])):
			return type
	return &""

## Eksik malzemenin (`missing_type`) `from_x`'e en yakın yeri: yolu açık bölgelerdeki yığın ya da depo. Hastane onu
## üretiyorsa, aranacak bir şey ya da yer yoksa null. Çantası dolu lidere yığın gösterilmez.
static func goods_source(tree: SceneTree, o: QuestObjective, from_x: float) -> Interactable:
	var type := missing_type(tree, o)
	if type == &"" or is_producing(tree, type):
		return null
	var bag := PlayerBag.of(tree.get_first_node_in_group(Const.GROUP_PLAYER))
	var best: Interactable = null
	for n in _interactables(tree, func(n: Node) -> bool:
			var p := n as ResourcePickup
			if p != null:
				return StringName(p.resource_type) == type and p.units_left() > 0 and (bag == null or not bag.is_full())
			return n is SupplyCache and not (n as SupplyCache).opened and (n as SupplyCache).contents.has(type)):
		var at := (n as Node2D).global_position.x
		if (best == null or absf(at - from_x) < absf(best.global_position.x - from_x)) and _is_reachable(tree, at):
			best = n
	return best

## Yolda yaralanan liderin iyileşebileceği en yakın yer: yolu açık ilk yardım noktası ya da revir, yoksa Karargâh.
## `homeward`: yalnız Karargâh yolunun üstündekiler.
static func heal_x(tree: SceneTree, from_x: float, homeward := false) -> float:
	var hq_x := SettlementBounds.hq_x(tree)
	var best := hq_x
	for n in tree.get_nodes_in_group(StoryPoint.GROUP_HEAL):
		var p := n as StoryPoint
		var x := p.global_position.x
		if p.is_available() and absf(x - from_x) < absf(best - from_x) and _is_reachable(tree, x) \
				and (not homeward or absf(x - from_x) <= p.heal_radius or (x - from_x) * (hq_x - from_x) > 0.0):
			best = x
	return best

## Geceyi dışarıda geçirecek liderin bekleyeceği ilk yardım noktası: eve doğru `reach_px` içinde kalanların eve en
## yakını; öylesi yoksa en yakın nokta. Karargâh hepsinden yakınsa NAN.
## `home_px`: Karargâh'a bundan yakın nokta yerleşim sayılır (`LeaderConfig.trip_home_px`).
static func shelter_x(tree: SceneTree, from_x: float, reach_px: float, home_px: float) -> float:
	var hq_x := SettlementBounds.hq_x(tree)
	var best := NAN
	for n in tree.get_nodes_in_group(StoryPoint.GROUP_HEAL):
		var p := n as StoryPoint
		var x := p.global_position.x
		if not p.is_available() or not _is_reachable(tree, x) or absf(x - hq_x) <= home_px:
			continue
		if (x - from_x) * (hq_x - from_x) >= 0.0 and absf(x - from_x) <= reach_px and absf(x - hq_x) <= absf(from_x - hq_x) \
				and (is_nan(best) or absf(x - hq_x) < absf(best - hq_x)):
			best = x
	if is_nan(best):
		best = heal_x(tree, from_x)
	return NAN if absf(best - hq_x) <= home_px else best

## Yerleşimden x'e kadar bütün bölgeler açık mı.
static func _is_reachable(tree: SceneTree, x: float) -> bool:
	var hq_x := SettlementBounds.hq_x(tree)
	return RegionManager.regions().all(func(r: Region) -> bool:
		return r.is_unlocked or r.x_max() <= minf(x, hq_x) or r.x_min() >= maxf(x, hq_x))

## Yerleşimde bu tür kendiliğinden üretiliyor mu (yalnız ilaç: Hastane).
static func is_producing(tree: SceneTree, type: StringName) -> bool:
	return type == Const.RES_MEDICINE and Hospital.all(tree).any(func(h: Hospital) -> bool: return h.is_medicine_unlocked())

## Götürülecek malzeme eksikken ve yapılacak hazırlık yokken satırın metni (çevrilmiş).
static func missing_text(tree: SceneTree, o: QuestObjective) -> String:
	var cost := BuildingData.format_cost(missing_goods(tree, o))
	var type := missing_type(tree, o)
	if type != &"" and is_producing(tree, type):
		return UiStyle.tx(TEXT_MAKING) % cost
	return UiStyle.tx(TEXT_PRODUCE if type == Const.RES_MEDICINE else TEXT_GATHER) % cost

static func _supply_point(tree: SceneTree, o: QuestObjective) -> StoryPoint:
	if StringName(o.type) != QuestObjective.FLAG or SoldierPrep.applies(o) or NightPrep.applies(o):
		return null
	for n: Node in nodes_for(tree, o):
		if n is StoryPoint and (n as StoryPoint).bring_from_home:
			return n
	return null

## Bölge açma hedefinin engelinde bedel ödenmiş, iş sürüyor mu.
static func is_being_cleared(tree: SceneTree, o: QuestObjective) -> bool:
	return StringName(o.type) == QuestObjective.UNLOCK_REGION and tree.get_nodes_in_group(Const.GROUP_OBSTACLES).any(func(n: Node) -> bool:
		var b := n as RegionObstacle
		return b != null and b.state == RegionObstacle.State.CLEARING and String(b.region_id) == o.target)

## Hedefin gösterdiği nesneler (bina, kişi, askı, belge, engel, hikâye noktası); yeri olmayan hedefte ve bölge
## hedefinde boş.
static func nodes_for(tree: SceneTree, o: QuestObjective, built := 0) -> Array:
	match StringName(o.type):
		QuestObjective.BUILD:
			return build_sites(tree, o.target, o.goal() - built)
		QuestObjective.UPGRADE:
			return upgrade_sites(tree, o.target)
		QuestObjective.RESCUE:
			return tree.get_nodes_in_group(Survivor.GROUP).filter(func(n: Node) -> bool:
				var s := n as Survivor
				return s != null and not s.rescued and (o.target == "" or s.get_survivor_id() == o.target))
		QuestObjective.SURVIVE_NIGHTS:
			return NightPrep.targets(tree, o) if NightPrep.applies(o) else []
		QuestObjective.UNLOCK_REGION:
			return tree.get_nodes_in_group(Const.GROUP_OBSTACLES).filter(func(n: Node) -> bool:
				var b := n as RegionObstacle
				return b != null and b.state == RegionObstacle.State.INTACT and String(b.region_id) == o.target)
		QuestObjective.ROLE:
			return _interactables(tree, func(n: Node) -> bool:
				return n is RoleStand and String((n as RoleStand).to_role) == o.target)
		QuestObjective.FIND_DOCUMENT:
			return _interactables(tree, func(n: Node) -> bool:
				var d := n as DocumentPickup
				if d != null:
					return not d.found and d.document != null and String(d.document.id) == o.target
				var p := n as StoryPoint
				return p != null and p.document != null and String(p.document.id) == o.target and not p.is_done())
		QuestObjective.FLAG:
			if SoldierPrep.applies(o):
				return SoldierPrep.targets(tree)
			if NightPrep.applies(o):
				return NightPrep.targets(tree, o)
			return _interactables(tree, func(n: Node) -> bool:
				var p := n as StoryPoint
				return p != null and p.set_flag == o.target and not p.is_done())
	return []

## Bina hedefi için oyuncunun gideceği boş noktalar. İnşaatı süren noktalar `needed`'dan düşülür (yeten kadarı
## ödenmişse boş). Bina zincirde henüz açılmadıysa onu açacak nokta döner.
static func build_sites(tree: SceneTree, id: String, needed := 1) -> Array[BuildSite]:
	var open: Array[BuildSite] = []
	var hidden: BuildSite = null
	var left := needed
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or s.building_data.id != id:
			continue
		if s.state == BuildSite.State.BUILDING:
			left -= 1
		elif s.state == BuildSite.State.EMPTY:
			if not s.is_locked():
				open.append(s)
			elif not s.revealed:
				hidden = s
	if left <= 0:
		return []
	if open.is_empty() and hidden != null:
		var opener := _opener(tree, hidden)
		if opener != null:
			open.append(opener)
	return open

## Gizli noktayı açacak nokta: yakın duvarın ötesindeyse ve o yanda dış duvar yoksa duvar noktası; değilse aynı
## yanda, Karargâh'a ondan yakın, sırası gelmiş kilitsiz boş nokta (en dıştaki).
static func _opener(tree: SceneTree, hidden: BuildSite) -> BuildSite:
	var hq_x := SettlementBounds.hq_x(tree)
	var reach := hidden.global_position.x - hq_x
	var best: BuildSite = null
	var best_d := -1.0
	var wall := _missing_wall(tree, hidden, hq_x)
	if wall != null:
		return wall if wall.state == BuildSite.State.EMPTY and wall.revealed else null
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or s.state != BuildSite.State.EMPTY or s.is_locked() or s.is_gated() \
				or RING_IDS.has(s.building_data.id):
			continue
		var d := (s.global_position.x - hq_x) * signf(reach)
		if d >= 0.0 and d < absf(reach) and d > best_d:
			best_d = d
			best = s
	return best

## Yakın duvarın ötesindeki noktanın beklediği duvar: kendi yanındaki dış duvar, o da kapalıysa kurulmamış yakın
## duvar. Nokta halkanın içindeyse ya da duvar kuruluysa null.
static func _missing_wall(tree: SceneTree, hidden: BuildSite, hq_x: float) -> BuildSite:
	if RING_IDS.has(hidden.building_data.id):
		return null
	var side := signf(hidden.global_position.x - hq_x)
	var reach := absf(hidden.global_position.x - hq_x)
	var outer: BuildSite = null
	var near_open: BuildSite = null
	var is_outside := false
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or s.building_data.id != SettlementBounds.WALL_ID:
			continue
		var d := (s.global_position.x - hq_x) * side
		if d > reach:
			outer = s
		elif d > 0.0:
			is_outside = true
		if s.revealed and s.state != BuildSite.State.BUILT and absf(d) < reach:
			near_open = s
	if not is_outside or outer == null or outer.state == BuildSite.State.BUILT:
		return null
	return outer if outer.revealed or near_open == null else near_open

## Bu türden yükseltilebilecek kurulu binalar; biri zaten yükseltiliyorsa boş.
static func upgrade_sites(tree: SceneTree, id: String) -> Array[BuildSite]:
	var out: Array[BuildSite] = []
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or s.building_data.id != id:
			continue
		if s.is_upgrading():
			return []  # ödendi, köylüler çalışıyor
		if s.next_level_data() != null:
			out.append(s)
	return out

static func _interactables(tree: SceneTree, cond: Callable) -> Array:
	return tree.get_nodes_in_group(Const.GROUP_INTERACTABLES).filter(cond)

static func _nearest(nodes: Array, from_x: float) -> float:
	var best := NAN
	for n: Node2D in nodes:
		var x := n.global_position.x
		if is_nan(best) or absf(x - from_x) < absf(best - from_x):
			best = x
	return best
