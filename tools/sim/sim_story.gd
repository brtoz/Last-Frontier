extends Node
## Uçtan uca hikâye denemesi: kaynakları doldurur, hedeflere ışınlanıp etkileşir, kararları seçer.
## Kullanım (koordinatör aracı, Aşama 8): override.cfg ile autoload olarak eklenir, oyun sahnesi doğrudan açılır:
##   printf "[autoload]\nSimStory=\"*res://tools/sim/sim_story.gd\"\n" > override.cfg
##   rm -rf ~/.local/share/godot/app_userdata/Son\ Sınır/save   # eski kayıt yüklenmesin
##   godot --headless --path . res://scenes/world/test_map.tscn -- days=30 [force] [surrender] [final_day=12]
##   rm override.cfg
## Kaynakları her adımda doldurur (ekonomi sınanmaz), hedeflere ışınlanır, kararları seçer; savaş ve birlik yapay zekâsı gerçek.
var t := 0.0
var next_act := 0.0
var next_log := 0.0
var c1 := 0
var c2 := 0
var done := false
var max_day := 40
var last_obj := ""
var final_day := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "force": c1 = 1
		if a == "surrender": c2 = 1
		if a.begins_with("days="): max_day = int(a.substr(5))
		if a.begins_with("final_day="): final_day = int(a.substr(10))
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

func _main_obj() -> Array:
	var qm := _qm()
	if qm == null: return []
	for q in qm.active_quests():
		var data = qm.get_quest(q)
		if data and data.is_main:
			return [q, qm.current_objective(q)]
	return []

func _go(pl: Node2D, x: float) -> void:
	pl.global_position.x = x
	RegionManager.refresh()

func _act() -> void:
	var pl := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if pl == null: return
	var hc := HealthComponent.of(pl)
	if hc: hc.set_health(hc.max_health)
	for k in ResourceManager.get_all():
		ResourceManager.add(k, ResourceManager.free_space(k))
	# binalar ve geliştirmeler
	var sites := _scene().get_node_or_null("BuildSites")
	if sites:
		for s in sites.get_children():
			if s is BuildSite:
				if s.state == BuildSite.State.EMPTY and s.can_interact(pl):
					s.interact(pl)
				elif s.has_method("can_upgrade") and s.can_upgrade() and s.name in ["WallLeft", "WallRight", "Storage", "Headquarters"]:
					s.start_upgrade()
	# asker sayısı (%50)
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um and not DayNightManager.is_night():
		var c2d: Dictionary = um.get_counts()
		var tot := 0
		for k in c2d: tot += int(c2d[k])
		if int(c2d.get(Const.ROLE_SOLDIER, 0)) < int(ceil(tot * 0.5)) and um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER):
			um.change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER)
	if um and int(um.get_counts().get(Const.ROLE_ENGINEER, 0)) == 0 and um.can_change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER):
		if um.change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER): _p("ROL işçi→mühendis")
	var rm := get_tree().get_first_node_in_group(&"research_manager")
	if rm and rm.active() == &"":
		for rd in rm.available():
			if rm.can_start(rd.id):
				rm.start(rd.id); break
	if DayNightManager.is_night():
		_go(pl, 0.0)
		return
	if StoryState.chapter >= 10 and DayNightManager.day < final_day:
		_go(pl, 0.0)
		return
	var mo := _main_obj()
	if mo.is_empty() or mo[1] == null: return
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
			_go(pl, o.global_position.x)
			o.interact(pl)
			if o.job != null or o.is_cleared(): _p("ENGEL %s başladı" % o.name)
			return
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if not is_instance_valid(n) or not (n is Node2D): continue
		var want: bool = n is DocumentPickup or n is StoryPoint or n.is_in_group(&"survivors")
		if not want: continue
		if n.has_method(&"has_room") and not n.has_room(): continue
		var reg = RegionManager.region_at(n.global_position.x)
		if reg and not RegionManager.is_unlocked(reg.id): continue
		if n.can_interact(pl):
			_go(pl, n.global_position.x)
			n.interact(pl)
			_p("ETKİLEŞİM %s (%s)" % [n.name, n.get_class() if n.get_script() == null else n.get_script().resource_path.get_file()])
			return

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
