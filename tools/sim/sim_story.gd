extends Node
## Uçtan uca hikâye denemesi: kaynakları doldurur, hedeflere ışınlanıp etkileşir, kararları seçer.
## Kullanım (koordinatör aracı, Aşama 8): override.cfg ile autoload olarak eklenir, oyun sahnesi doğrudan açılır:
##   printf "[autoload]\nSimStory=\"*res://tools/sim/sim_story.gd\"\n" > override.cfg
##   rm -rf ~/.local/share/godot/app_userdata/Son\ Sınır/save   # eski kayıt yüklenmesin
##   godot --headless --path . res://scenes/world/test_map.tscn -- days=30 [force] [surrender] [final_day=12]
##   rm override.cfg
## Kaynakları her adımda doldurur (ekonomi sınanmaz), hedeflere ışınlanır, kararları seçer; savaş ve birlik yapay zekâsı gerçek.
## `economy=1` (B3): kaynaklar DOLDURULMAZ. Bot pickup toplar (çantaya), çanta dolunca ya da akşam yerleşime
## dönüp teslim eder, sandıkları açar; atölye, jeneratör, ilaç ve enfeksiyon gerçek işler. Işınlanmanın
## yerine yol süresi beklenir (mesafe / `travel_speed`), gün biterken eve dönülür.
var t := 0.0
var next_act := 0.0
var next_log := 0.0
var c1 := 0
var c2 := 0
var done := false
var max_day := 40
var last_obj := ""
var final_day := 0
var economy := false
## Ekonomi kipinde yürüyüş/koşu ortalaması (px/sn): ışınlanma sonrası bu kadar beklenir.
var travel_speed := 140.0
## Çanta bu oranda dolunca eve dönülür.
var bag_return_ratio := 0.8
var _skipped_full := 0
## `ikmal=0`: bot telsiz ikmalini ödemez, kilometre taşı bonusu seçmez (eşli ölçüm için).
var use_supply := true
## `bonus=0`: yalnız bonus seçilmez; `destek=0`: yalnız büyük ikmal ödenmez (hangisinin ne kattığını ayırmak için).
var use_bonus := true
var use_big := true
## Ekonomi kipinde olağan ikmal ödendikten sonra elde kalması gereken yiyecek.
var supply_food_reserve := 10

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "force": c1 = 1
		if a == "surrender": c2 = 1
		if a.begins_with("days="): max_day = int(a.substr(5))
		if a.begins_with("final_day="): final_day = int(a.substr(10))
		if a == "economy=1" or a == "economy": economy = true
		if a == "ikmal=0": use_supply = false
		if a == "bonus=0": use_bonus = false
		if a == "destek=0": use_big = false
	if economy: print("SIM_STORY ekonomi kipi")
	Engine.time_scale = 8.0
	EventBus.quest_started.connect(func(q): _p("GÖREV BAŞLADI %s" % q))
	EventBus.quest_completed.connect(func(q): _p("GÖREV TAMAM %s" % q))
	EventBus.quest_failed.connect(func(q): _p("GÖREV BAŞARISIZ %s" % q))
	EventBus.story_chapter_changed.connect(func(c): _p("##### BÖLÜM %d" % c))
	EventBus.story_choice_made.connect(func(k, v): _p("KARAR %s=%s" % [k, v]))
	EventBus.story_ending_reached.connect(func(id, title, ep): _p("FİNAL %s «%s»\n%s" % [id, title, ep]); _end())
	EventBus.night_started.connect(func(d): _p("=== GECE %d" % d))
	EventBus.wave_started.connect(func(d, n): _p("dalga gün=%d sayı=%d" % [d, n]))
	EventBus.building_destroyed.connect(func(b): _p("BİNA YIKILDI %s" % b.name))
	EventBus.region_unlocked.connect(func(id): _p("BÖLGE AÇILDI %s" % id.name))
	EventBus.unit_died.connect(func(u): _p("ÖLDÜ %s %s" % [u.name, u.get("role")]))
	EventBus.game_over.connect(func(_a = null): _p("OYUN BİTTİ"); _end())
	EventBus.supply_arrived.connect(func(big): _p("İKMAL GELDİ büyük=%s" % big))
	EventBus.supply_left.connect(func(): _p("İKMAL GİTTİ"))
	EventBus.supply_delivered.connect(func(r, person, big): _p("İKMAL ÖDENDİ büyük=%s kişi=%s %s" % [big, person, r]))
	EventBus.milestone_reached.connect(func(m): _p("KİLOMETRE TAŞI %s" % m))
	EventBus.milestone_bonus_chosen.connect(func(b): _p("BONUS %s" % b))

func _p(s: String) -> void:
	print("[%7.1f d%d] %s" % [t, DayNightManager.day, s])

func _scene() -> Node:
	return get_tree().current_scene

func _end() -> void:
	if done: return
	done = true
	print("SIM_END")
	get_tree().quit()

func _process(delta: float) -> void:
	if done or _scene() == null or _scene().name == "TestRunner": return
	t += delta
	_dialogue()
	# Bot oyuncusu ölmez (ekonomi kipinde yol beklerken de): savaşı birlikler yapar.
	var pl0 := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
	var hc0 := HealthComponent.of(pl0) if pl0 else null
	if hc0 and not hc0.is_dead: hc0.set_health(hc0.max_health)
	if t >= next_act:
		next_act = t + 1.0
		_act()
	if t >= next_log:
		next_log = t + 30.0
		_log()
	if DayNightManager.day > max_day:
		_p("SÜRE DOLDU"); _log(); _end()

func _dialogue() -> void:
	var box := get_tree().get_first_node_in_group(&"dialogue_box")
	if box == null or not box.is_showing(): return
	if box.choice_count() > 0:
		var id: StringName = box.current_id()
		var idx := c1 if id == &"karar1" else (c2 if id == &"karar2" else 0)
		_p("SEÇİM %s -> %d" % [id, idx])
		box.choose(idx)
	else:
		box.advance()

func _qm() -> Node:
	return get_tree().get_first_node_in_group(&"quest_manager")

## Silah askısının bedeli (ilk bulunan askı).
func _arm_cost() -> Dictionary:
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if n is RoleStand and n.to_role == Const.ROLE_SOLDIER:
			return Interactable.typed_cost(n.current_cost())
	return {}

func _main_obj() -> Array:
	var qm := _qm()
	if qm == null: return []
	for q in qm.active_quests():
		var data = qm.get_quest(q)
		if data and data.is_main:
			return [q, qm.current_objective(q)]
	return []

func _go(pl: Node2D, x: float) -> void:
	if economy:
		# Yol süresi: hedefe varana kadar bot başka bir şey yapmaz.
		next_act = maxf(next_act, t + absf(x - pl.global_position.x) / travel_speed)
	pl.global_position.x = x
	RegionManager.refresh()

func _act() -> void:
	var pl := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if pl == null: return
	var hc := HealthComponent.of(pl)
	if hc: hc.set_health(hc.max_health)
	if not economy:
		for k in ResourceManager.get_all():
			ResourceManager.add(k, ResourceManager.free_space(k))
	# binalar ve geliştirmeler
	var sites := _scene().get_node_or_null("BuildSites")
	# Büyük duvar onarımı onay ister (KARARLAR 110): oyuncu gibi bot da öder.
	for s in sites.get_children() if sites else []:
		if s is BuildSite and s.repair_wall() != null and ResourceManager.can_afford(s.pay_cost(pl)):
			s.interact(pl)
	if sites and economy:
		_economy_build(sites, pl)
	elif sites:
		for s in sites.get_children():
			if s is BuildSite:
				if s.state == BuildSite.State.EMPTY and s.can_interact(pl):
					s.interact(pl)
				elif s.has_method("can_upgrade") and s.can_upgrade() and (WALLS.has(String(s.name)) or s.name in ["Storage", "Headquarters"]):
					s.start_upgrade()
	# yerdeki silahlar (bedelsiz), sonra asker sayısı (%50)
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um and not DayNightManager.is_night():
		for w in um.weapons(): um.take_weapon(w)
	if um and not DayNightManager.is_night():
		var c2d: Dictionary = um.get_counts()
		var tot := 0
		for k in c2d: tot += int(c2d[k])
		# Ekonomi kipinde üretim için en az 3 işçi kalır; asker payı küçük yerleşimde %40, 12 kişiden sonra %50.
		var share := 0.5 if (not economy or tot >= 12) else 0.4
		var workers_ok := not economy or int(c2d.get(Const.ROLE_WORKER, 0)) > 3
		# Askının bedelini bot da öder (KARARLAR 112).
		if workers_ok and int(c2d.get(Const.ROLE_SOLDIER, 0)) < int(ceil(tot * share)) and um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER) \
				and (not economy or ResourceManager.spend(_arm_cost())):
			um.change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER)
	if um and int(um.get_counts().get(Const.ROLE_ENGINEER, 0)) == 0 and um.can_change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER):
		if um.change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER): _p("ROL işçi→mühendis")
	if use_supply:
		_supply_and_bonus()
	var rm := get_tree().get_first_node_in_group(&"research_manager")
	if rm and rm.active() == &"" and (not economy or _core_built(sites)):
		var avail: Array = rm.available()
		if economy:
			avail.sort_custom(func(a, b) -> bool: return _research_rank(a.id) < _research_rank(b.id))
		for rd in avail:
			if rm.can_start(rd.id):
				rm.start(rd.id); break
	if DayNightManager.is_night():
		_go(pl, 0.0)
		return
	if economy and _economy_return(pl):
		return
	if StoryState.chapter >= 10 and DayNightManager.day < final_day:
		if economy and _gather(pl):
			return
		_go(pl, 0.0)
		return
	var mo := _main_obj()
	if mo.is_empty() or mo[1] == null:
		if economy: _gather(pl)
		return
	# Ekonomi kipinde hikâye aceleye getirilmez (her bölüm dalgayı büyütür): 4. bölümden sonra iki günde bir bölüm.
	if economy and StoryState.chapter >= 4 and DayNightManager.day < (StoryState.chapter - 3) * 2 + 4:
		_gather(pl)
		return
	var obj = mo[1]
	var key := "%s:%s:%s" % [mo[0], obj.type, obj.target]
	if key != last_obj:
		last_obj = key
		_p("HEDEF %s → %s %s (%s)" % [mo[0], obj.type, obj.target, obj.description])
	match obj.type:
		"reach_region":
			var r = RegionManager.get_region(StringName(obj.target))
			if r and RegionManager.is_unlocked(r.id):
				_go(pl, r.center_x() if obj.target != "baslangic" else 0.0)
				return
	# bayraklı engeller, belgeler, hikâye noktaları, kurtarılacaklar: açık bölgelerde ışınlan + etkileş
	for o in get_tree().get_nodes_in_group(Const.GROUP_OBSTACLES):
		if o is RegionObstacle and not o.is_cleared() and o.job == null and not o.is_locked() and o.can_interact(pl):
			if economy and not ResourceManager.can_afford(Interactable.typed_cost(o.cost)):
				continue
			_go(pl, o.global_position.x)
			o.interact(pl)
			if o.job != null or o.is_cleared(): _p("ENGEL %s başladı" % o.name)
			return
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if not is_instance_valid(n) or not (n is Node2D): continue
		var want: bool = n is DocumentPickup or n is StoryPoint or n.is_in_group(&"survivors")
		if not want: continue
		if economy and n is StoryPoint and not _afford(n.cost): continue
		# Bedeli karşılanamayan kamp işçisi atlanır (yoksa bot gün boyu ona dokunup kalır).
		if economy and n.has_method(&"missing_cost") and not (n.missing_cost() as Dictionary).is_empty():
			continue
		if n.has_method(&"has_room") and not n.has_room():
			_skipped_full += 1
			if _skipped_full % 60 == 1: _p("NÜFUS_DOLU %s atlandı (sınır %d)" % [n.name, Settlement.population_cap()])
			continue
		var reg = RegionManager.region_at(n.global_position.x)
		if reg and not RegionManager.is_unlocked(reg.id): continue
		if n.can_interact(pl):
			_go(pl, n.global_position.x)
			n.interact(pl)
			_p("ETKİLEŞİM %s (%s)" % [n.name, n.get_class() if n.get_script() == null else n.get_script().resource_path.get_file()])
			return
	if economy:
		_gather(pl)

# --- Ekonomi kipi ---
## Ekonomi kipinde kurma sırası: sıradaki bina karşılanamıyorsa kaynak biriktirilir (alttakiler kurulmaz).
## "+" eki: o binayı bir seviye geliştir (araştırma şartı karşılanmamışsa atla).
## Odun Atölyesi erken: başlangıç bölgesindeki odun bitince başka odun kaynağı kalmıyor ve sıra tıkanıyordu.
const ECO_ORDER: Array[String] = ["Headquarters", "WallNearLeft", "WallNearRight", "WoodWorkshop", "Barracks", "Tower",
	"Storage", "Farm", "EngineeringWorkshop", "TowerRight", "WallLeft", "WallRight", "AmmoWorkshop", "MedicineDepot",
	"MetalWorkshop", "Headquarters+", "WallNearLeft+", "WallNearRight+", "WallLeft+", "WallRight+", "Hospital",
	"ResearchDesk", "Generator", "RepairStation"]
## Her fırsatta geliştirilen duvarlar (hikâye kipi): yakın halka ve dış duvarlar.
const WALLS: Array[String] = ["WallNearLeft", "WallNearRight", "WallLeft", "WallRight"]
## Karargâh'la iki yakın duvar ve iki kule açılır. Bina zinciri: sol Odun Atölyesi → Çiftlik → Depo, sağ Kışla →
## Mühendislik; dış duvardan sonra sol Araştırma Masası → İlaç Deposu → Metal Atölyesi, sağ Mühimmat → Hastane →
## Jeneratör → Onarım. Sıra buna uyar.
const ECO_CORE := 15
const ECO_UPGRADES: Array[String] = ["WallNearLeft", "WallNearRight", "WallLeft", "WallRight", "Storage", "Headquarters"]
## Toplamada ihtiyaç hedefleri (stok bunun altındaysa o kaynak öncelikli).
const NEED_TARGET := {&"ammo": 60, &"food": 20, &"metal": 25, &"wood": 30, &"medicine": 8, &"fuel": 8}

func _site_open(s: BuildSite) -> bool:
	return s.state == BuildSite.State.EMPTY and s.building_data != null and not s.is_locked() \
		and s.building_data.prerequisite_met(get_tree())

## Araştırmada savunma önce (küçük = önce).
const RESEARCH_ORDER: Array[StringName] = [&"gelismis_duvarlar", &"guclendirilmis_kuleler", &"celik_takviye",
	&"silah_gelistirme", &"asker_egitimi", &"muhimmat_verimliligi", &"mekanik_savunmalar"]
## Çekirdek kurulduktan sonra her fırsatta denenen savunma geliştirmeleri (en üst seviyeye kadar).
const DEFENSE_UPGRADES: Array[String] = ["Headquarters", "WallNearLeft", "WallNearRight", "WallLeft", "WallRight",
	"Tower", "TowerRight", "Storage"]

func _research_rank(id: StringName) -> int:
	var i := RESEARCH_ORDER.find(id)
	return i if i >= 0 else RESEARCH_ORDER.size()

## Kilometre taşı bonusu ve telsiz ikmali (KARARLAR 115): oyuncu gibi bot da seçer ve öder. Bonuslardan ilk önerileni
## alır. Olağan ikmali, ödedikten sonra elde `supply_food_reserve` yiyecek kalıyorsa öder (kişi gelmiyorsa ve metal
## deposu doluysa almaz); büyük ikmali stok yetince.
func _supply_and_bonus() -> void:
	var ms := MilestoneManager.find(get_tree())
	if use_bonus and ms != null and ms.has_pending():
		ms.choose(ms.offer()[0].id)
	var sm := SupplyManager.find(get_tree())
	if sm == null or not sm.is_waiting() or (sm.is_big() and not use_big):
		return
	# Kişi getirmeyen olağan ikmal, metal deposu doluyken boşa gider: oyuncu gibi bot da almaz.
	if not sm.is_big() and not sm.brings_person() and ResourceManager.free_space(Const.RES_METAL) == 0:
		return
	var cost := sm.cost()
	if economy and not sm.is_big():
		cost = cost.duplicate()
		cost[Const.RES_FOOD] = int(cost.get(Const.RES_FOOD, 0)) + supply_food_reserve
	if ResourceManager.can_afford(cost):
		sm.pay(SettlementBounds.hq_x(get_tree()))

func _economy_build(sites: Node, pl: Node2D) -> void:
	# Yakın halkada yıkılan duvar her şeyden önce yeniden kurulur (dış duvar sıradaki yerinde).
	for nm in ["WallNearLeft", "WallNearRight"]:
		var w := sites.get_node_or_null(nm) as BuildSite
		if w and _site_open(w):
			if ResourceManager.can_afford(w.building_data.cost): w.interact(pl)
			return
	if _core_built(sites):
		for nm in DEFENSE_UPGRADES:
			var d := sites.get_node_or_null(nm) as BuildSite
			if d and d.can_upgrade():
				d.start_upgrade()
				return
	for nm in ECO_ORDER:
		var up := nm.ends_with("+")
		var s := sites.get_node_or_null(nm.trim_suffix("+")) as BuildSite
		if s == null: continue
		if up:
			var ld = s.next_level_data() if s.state == BuildSite.State.BUILT else null
			if s.state != BuildSite.State.BUILT or s.is_upgrading() or s.level() >= 2 or ld == null: continue
			if ld.required_research != &"" and not ResearchManager.is_research_done(get_tree(), ld.required_research): continue
			if s.can_upgrade(): s.start_upgrade()
			return
		if not _site_open(s): continue
		if not s.building_data.research_met(get_tree()): continue  # araştırması eksik bina sırayı tıkamaz
		if ResourceManager.can_afford(s.building_data.cost):
			s.interact(pl)
		return  # sıradakini bekle (biriktir)
	if not _core_built(sites): return
	for nm in ECO_UPGRADES:
		var s := sites.get_node_or_null(nm) as BuildSite
		if s and s.can_upgrade():
			s.start_upgrade()
			return

func _core_built(sites: Node) -> bool:
	if sites == null: return true
	for i in ECO_CORE:
		if ECO_ORDER[i].ends_with("+"): continue
		var s := sites.get_node_or_null(ECO_ORDER[i]) as BuildSite
		# Hikâye kilidindeki nokta çekirdeği bekletmez (yoksa Karargâh geliştirilemez, nüfus dolar, hikâye de ilerlemez).
		if s and s.state == BuildSite.State.EMPTY and not s.is_locked(): return false
	return true

func _need(type: StringName) -> float:
	var target := float(NEED_TARGET.get(type, 10))
	var have := float(ResourceManager.get_amount(type))
	if type == &"food":
		target = maxf(target, Settlement.population() * 3.0)
	return 1.0 + 3.0 * clampf((target - have) / target, 0.0, 1.0)

func _bag(pl: Node) -> PlayerBag:
	return PlayerBag.of(pl)

## Çanta doluysa ya da gün bitiyorsa eve döner (teslim yerleşimde kendiliğinden olur). true: bu adım harcandı.
func _economy_return(pl: Node2D) -> bool:
	var bag := _bag(pl)
	var home_time := absf(pl.global_position.x) / travel_speed
	var left := DayNightManager.day_length - DayNightManager.phase_time
	var at_home := absf(pl.global_position.x) < 300.0
	if at_home:
		# Teslim sürsün diye çanta boşalana kadar bekle (depo doluysa bekleme).
		if bag and bag.total() > 0 and _stock_has_room(bag) :
			return true
		return left < 8.0
	if left < home_time + 6.0:
		_go(pl, 0.0)
		return true
	if bag and bag.total() >= int(bag_return_ratio * float(bag.capacity())):
		_go(pl, 0.0)
		return true
	return false

func _afford(cost: Dictionary) -> bool:
	var typed := {}
	for k in cost: typed[StringName(k)] = int(cost[k])
	return ResourceManager.can_afford(typed)

func _stock_has_room(bag: PlayerBag) -> bool:
	var all: Dictionary = bag.get_all()
	for k in all:
		if int(all[k]) > 0 and ResourceManager.free_space(k) != 0:
			return true
	return false

## En yakın açık sandığa ya da (çantada yer varsa) toplanabilir kaynağa gider. true: bir şey yapıldı.
func _gather(pl: Node2D) -> bool:
	var bag := _bag(pl)
	var best: Node2D = null
	var best_d := INF
	var best_score := INF
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if not is_instance_valid(n) or not (n is Node2D): continue
		var ok := false
		if n is SupplyCache:
			ok = n.can_interact(pl)
		elif n is ResourcePickup:
			ok = n.can_interact(pl) and bag != null and not bag.is_full() \
				and ResourceManager.free_space(StringName(n.resource_type)) != 0
		if not ok: continue
		var reg = RegionManager.region_at(n.global_position.x)
		if reg and not RegionManager.is_unlocked(reg.id): continue
		var d := absf(n.global_position.x - pl.global_position.x)
		var need := 2.0
		if n is ResourcePickup:
			need = _need(StringName(n.resource_type))
		var score := (d + 50.0) / need
		if score < best_score:
			best_score = score
			best_d = d
			best = n
	if best == null:
		return false
	# Gün içinde dönüş payı kalmayacaksa gitme.
	var left := DayNightManager.day_length - DayNightManager.phase_time
	if (best_d + absf(best.global_position.x)) / travel_speed + 6.0 > left:
		return false
	_go(pl, best.global_position.x)
	best.interact(pl)
	return true

func _log() -> void:
	var jobs := []
	for j in JobBoard.get("_jobs") if JobBoard.get("_jobs") != null else []:
		var tn: String = j.target.name if is_instance_valid(j.target) else "?"
		jobs.append("%s:%s%s" % [Job.Type.keys()[j.type], tn, ("@" + str(int(j.worker.global_position.x)) + "/" + str(j.worker.get("role"))) if j.worker else ""])
	var roles := {}
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um:
		for u in um.get_units():
			var k: String = "%s-%s" % [u.role, Unit.State.keys()[u.state]]
			roles[k] = int(roles.get(k, 0)) + 1
	if StoryState.chapter >= 9: _p("    iş %s | birlik %s" % [str(jobs), str(roles)])
	var qm := _qm()
	_p("    bölüm=%d görevler=%s birlik=%d" % [StoryState.chapter, str(qm.active_quests()) if qm else "-", get_tree().get_nodes_in_group(Const.GROUP_UNITS).size()])
	if economy:
		var pl := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
		var bag := _bag(pl) if pl else null
		_p("    stok=%s çanta=%s" % [str(ResourceManager.get_all()), str(bag.get_all()) if bag else "-"])
