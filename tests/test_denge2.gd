extends Node
## B3 (Performans ve Denge 2) testleri: bölgesel yükleme (parça düzeyi) ve denge değerlerinin aralıkları.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

## İçerik kapsayıcılı sahte bölge.
func _region(parent: Node, id: StringName, x: float, w: float) -> Region:
	var r := Region.new()
	r.id = id
	r.width = w
	r.position = Vector2(x, 0)
	parent.add_child(r)
	for cname in [&"Encounters", &"Pickups", &"StoryMarkers"]:
		var c := Node2D.new()
		c.name = String(cname)
		r.add_child(c)
	return r

## Bölgeye (bölge içi yerel x ile) bir içerik parçası ekler.
func _chunk(r: Region, container: String, local_x: float, saveable := false) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(local_x, 0)
	r.get_node(container).add_child(n)
	if saveable:
		n.add_to_group(Const.GROUP_SAVEABLE)
	return n

func run() -> int:
	_test_chunks()
	_test_manager()
	_test_balance()
	return failures

## Region.update_chunks: uzak parça uyur, yakın uyanır, asıl process_mode geri gelir, ağaçta kalır.
func _test_chunks() -> void:
	var root := Node2D.new()
	add_child(root)
	var r := _region(root, &"t_chunk", 0.0, 4000.0)
	var near := _chunk(r, "Encounters", 100.0)
	var far := _chunk(r, "Pickups", 3000.0, true)
	far.process_mode = Node.PROCESS_MODE_PAUSABLE
	var sleeping := r.update_chunks(0.0, 900.0)
	check(sleeping == 1, "bir parça uyur (%d)" % sleeping)
	check(near.can_process(), "yakın parça işlenir")
	check(not far.can_process() and far.process_mode == Node.PROCESS_MODE_DISABLED, "uzak parça işlenmez")
	check(far.is_inside_tree() and far.is_in_group(Const.GROUP_SAVEABLE), "uyuyan kaydedilecek düğüm ağaçta ve grubunda")
	check(far.visible, "uyutma görünürlüğe dokunmaz (oyun kodu yönetir)")
	# Odak uzak parçaya kayınca roller değişir; asıl kip (PAUSABLE) geri gelir.
	r.update_chunks(3000.0, 900.0)
	check(far.process_mode == Node.PROCESS_MODE_PAUSABLE and far.can_process(), "uyanınca asıl process_mode geri gelir")
	check(not near.can_process(), "artık uzak olan uyur")
	# margin 0: hepsi uyanık (bölgesel parça yükleme kapalı).
	check(r.update_chunks(3000.0, 0.0) == 0 and near.can_process(), "margin 0 hepsini uyandırır")
	root.free()

## RegionManager: uzak bölge uyur, yaklaşınca uyanır; yerleşim bölgesi, gece düğümleri ve hikâye noktası etkilenmez;
## ışınlanmada (araç) beklemeden yenilenir.
func _test_manager() -> void:
	RegionManager.reset()
	var root := Node2D.new()
	add_child(root)
	var home := _region(root, &"t_home", -1000.0, 2000.0)
	var mid := _region(root, &"t_mid", 1000.0, 3000.0)
	var far := _region(root, &"t_far", 6000.0, 3000.0)
	# Gece savunması ve birlikler bölgelerin dışında (Units/Enemies).
	var enemies := Node2D.new()
	root.add_child(enemies)
	var wave_zombie := Node2D.new()
	wave_zombie.position = Vector2(-1900, 0)
	enemies.add_child(wave_zombie)
	var home_story := _chunk(home, "StoryMarkers", 500.0)  # x = -500
	var far_story := _chunk(far, "StoryMarkers", 1500.0, true)  # x = 7500
	var far_enc := _chunk(far, "Encounters", 2800.0)  # x = 8800
	var player := Node2D.new()
	player.add_to_group(Const.GROUP_PLAYER)
	root.add_child(player)

	player.global_position = Vector2(0, 0)
	RegionManager.refresh()
	check(home.is_active and mid.is_active, "yakın bölgeler etkin")
	check(not far.is_active and not far.visible and not far_story.can_process(), "uzak bölge uyur ve gizlenir")
	check(far_story.is_inside_tree(), "uzak bölgedeki kaydedilecek düğüm ağaçta kalır")
	check(wave_zombie.can_process(), "gece dalgası (Enemies) bölgesel yüklemeden etkilenmez")
	check(home_story.can_process(), "yerleşimdeki hikâye noktası etkin")

	# Araç yolculuğu: oyuncu uzağa ışınlanır; zamanlayıcı dolmadan da hemen yenilenir.
	RegionManager._timer = 10.0
	player.global_position = Vector2(7400, 0)
	RegionManager._physics_process(0.016)
	check(far.is_active and far.visible, "ışınlanınca hedef bölge beklemeden uyanır")
	check(far_story.can_process(), "hedefteki hikâye noktası uyanır")
	check(not far_enc.can_process(), "aynı bölgede 900 px'ten uzak karşılaşma uyur (%d)" % RegionManager.sleeping_chunks)
	check(home.is_active, "yerleşim bölgesi (x=0) her zaman etkin")
	check(wave_zombie.can_process(), "oyuncu uzaktayken de gece düğümleri işlenir")
	# Yaklaşınca karşılaşma uyanır.
	player.global_position = Vector2(8500, 0)
	RegionManager.refresh()
	check(far_enc.can_process(), "yaklaşınca karşılaşma uyanır")
	# Kapalıyken her şey etkin.
	RegionManager.enabled = false
	player.global_position = Vector2(0, 0)
	RegionManager.refresh()
	check(far.is_active and far_enc.can_process() and RegionManager.sleeping_chunks == 0, "enabled=false: her şey etkin")
	RegionManager.enabled = true
	RegionManager.refresh()
	check(not far.is_active, "yeniden açılınca uzak bölge uyur")
	root.free()
	RegionManager.reset()

## Denge değerleri (B3 ayarları) beklenen aralıkta.
func _test_balance() -> void:
	# Bölgesel yükleme payı: görüş yarı genişliği (320) + dolaşan zombinin tasması (leash) + pay.
	var enc := load("res://data/encounters/encounters.tres") as EncounterConfig
	check(RegionManager.chunk_margin >= 320.0 + enc.leash_range + enc.aggro_range, "parça payı ekran + tasma payından büyük (%.0f)" % RegionManager.chunk_margin)
	check(RegionManager.chunk_margin < RegionManager.ACTIVE_MARGIN, "parça payı bölge payından küçük")
	# Mermi (KARARLAR 108): atölye mermisiz kurulur, sabah en az bir silahlık verir; atölye dışındaki en pahalı
	# mermi bedeli göstergenin açıldığı eşiği aşmaz (görünmeyen mermi hiçbir işi kilitlemesin).
	var ammo := load("res://data/buildings/ammo_workshop.tres") as BuildingData
	var rack: Dictionary = {}
	for path: String in ["res://scenes/buildings/headquarters.tscn", "res://scenes/buildings/barracks.tscn"]:
		var b := (load(path) as PackedScene).instantiate()
		for n in b.find_children("*", "RoleStand", true, false):
			if (n as RoleStand).to_role == Const.ROLE_SOLDIER:
				rack = (n as RoleStand).cost
		b.free()
	check(not ammo.cost.has(&"ammo") and int(ammo.daily_yield.get(&"ammo", 0)) >= int(rack.get("ammo", 99)), "atölye her sabah bir silahlık mermi verir")
	var dearest := int(rack.get("ammo", 0))
	for r: ResearchData in (load("res://data/research/research_tree.tres") as ResearchTree).researches:
		dearest = maxi(dearest, int(r.cost.get(&"ammo", 0)))
	check(dearest <= HudUnlocks.AMMO_LOW, "en pahalı mermi bedeli %d, gösterge eşiği %d" % [dearest, HudUnlocks.AMMO_LOW])
	# Moral (KARARLAR 56): yüksek kademe ancak süregelen başarıyla; eşikler mantıklı sırada.
	var sc := Settlement.config
	check(sc.low_threshold < sc.start_morale and sc.start_morale < sc.high_threshold, "düşük < başlangıç < yüksek")
	check(sc.high_threshold >= 80.0 and sc.high_threshold <= 90.0, "yüksek eşik 80..90 (%.0f)" % sc.high_threshold)
	check(sc.work_mult_low >= 0.8 and sc.damage_mult_low >= 0.85, "düşük moral cezalandırıcı değil")
	# Enfeksiyon ve hava: fark edilir ama cezalandırıcı değil.
	var inf := load("res://data/units/infection.tres") as InfectionConfig
	check(inf.melee_chance > 0.0 and inf.melee_chance <= 0.35, "yakın dövüş bulaşma 0..0,35")
	check(inf.spitter_chance <= 0.5 and inf.death_days >= 3, "Spitter ≤ 0,5, ölüm ≥ 3 gün")
	var wc := load("res://data/weather/weather.tres") as WeatherConfig
	check(wc.rain_chance + wc.fog_chance <= 0.4, "kötü hava günlerin en çok %%40'ı")
	check(wc.start_day >= 3, "hava 3. günden sonra (KARARLAR 58)")
