extends Node
## X2. Oyun cilası testleri: efekt sprite'ı (havuz, kare yokken parçacık, kalite), kamp ateşi/lamba
## kareleri, pencere ışığı katmanı (gece, hasar, yıkım), zemin karoları, Leyla'nın Notları,
## WaveManager.add_extra ve force saldırısı, bölüm kilitleri (kayıt/yükleme dahil), LOAD_ORDER.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const STORAGE := preload("res://data/buildings/storage.tres")
const CAMPFIRE := preload("res://scenes/effects/campfire.tscn")
const LAMP := preload("res://scenes/effects/lamp_post.tscn")
const DIRECTOR_SCENE := preload("res://scenes/systems/story_director.tscn")
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")

var failures := 0
var _junk: Array[Node] = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	var q := Settings.quality
	await _test_effect_sprites()
	_test_flames()
	_test_window_light()
	_test_ground()
	_test_leyla_notes()
	await _test_add_extra()
	_test_locks()
	_test_load_order()
	Settings.quality = q
	VisualKit.frames_override.clear()
	Fx.set_limit_override(-1)
	StoryState.reset()
	DayNightManager.reset()
	JobBoard.reset()
	ResourceManager.reset()
	for n in _junk:
		if is_instance_valid(n):
			n.free()
	return failures

func _host() -> Node2D:
	var h := Node2D.new()
	add_child(h)
	_junk.append(h)
	return h

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# --- 1. Efekt kareleri ---
func _test_effect_sprites() -> void:
	var host := _host()
	for id in [&"blood_human", &"blood_zombie", &"dust", &"hit_spark", &"muzzle_flash", &"spit", &"explosion", &"build_sparkle"]:
		check(Fx.has_sprite(id), "efekt karesi var: %s" % id)
	Fx.set_limit_override(100)
	Settings.quality = Settings.Quality.HIGH
	var s := Fx.sprite(host, &"dust", Vector2(10.4, 0))
	check(s is FxSprite and s.sprite_frames != null and s.is_playing(), "dust sprite'ı yüklenip oynuyor")
	check(s != null and s.global_position == Vector2(10, 0), "konum tam piksele yuvarlanır")
	check(s != null and s.offset.y == -24.0, "zemine oturan efekt: alt kenar nokta")
	var pool := s.get_parent() as NodePool if s else null
	check(pool != null, "efekt sprite'ı havuzdan geliyor")
	await _wait(VisualKit.anim_length(s.sprite_frames, &"default") + 0.3)
	check(pool != null and pool.idle_count() >= 1 and not s.is_active() and not s.visible, "bitince havuza döner")
	var made_before := pool.created
	var s2 := Fx.sprite(host, &"dust", Vector2.ZERO)
	check(s2 != null and s2.get_parent() == pool and pool.created == made_before, "havuzdaki sprite yeniden kullanılır")
	s2._finish()
	# Yön: sola dönük tükürük flip_h.
	var sp := Fx.sprite(host, &"spit", Vector2.ZERO, -1.0)
	check(sp != null and sp.flip_h, "sola efekt flip_h")
	sp._finish()
	var mf := Fx.muzzle_flash(host, Vector2.ZERO, 1.0)
	check(mf is FxSprite and (mf as FxSprite).material is CanvasItemMaterial
			and ((mf as FxSprite).material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
			"namlu ışığı sprite, additive")
	# Kaliteye göre parçacık: düşükte yalnız sprite, yüksekte sprite + parçacık.
	_clear_particles()
	Settings.quality = Settings.Quality.LOW
	var e_lo := Fx.effect(host, &"blood", Vector2.ZERO, 1.0)
	check(e_lo is FxSprite and Fx.active_count(get_tree()) == 0, "düşük kalite: yalnız sprite, parçacık yok")
	Settings.quality = Settings.Quality.HIGH
	var e_hi := Fx.effect(host, &"blood", Vector2.ZERO, 1.0)
	check(e_hi is FxSprite and Fx.active_count(get_tree()) == 1, "yüksek kalite: sprite + parçacık")
	_clear_particles()
	# Kare dosyası yokken eski parçacık yolu.
	VisualKit.frames_override[VisualKit.frames_path("effects", "dust")] = null
	check(not Fx.has_sprite(&"dust") and Fx.sprite(host, &"dust", Vector2.ZERO) == null, "kare yokken sprite yok")
	var p := Fx.effect(host, &"dust", Vector2.ZERO)
	check(p is CPUParticles2D, "kare yokken parçacık yolu")
	VisualKit.frames_override.erase(VisualKit.frames_path("effects", "dust"))
	_clear_particles()
	# Efekt sınırı (PerfQuality.max_effects).
	for n in get_tree().get_nodes_in_group(FxSprite.GROUP):
		(n as FxSprite)._finish()
	Settings.quality = Settings.Quality.LOW
	var made := 0
	for i in PerfQuality.max_effects() + 4:
		if Fx.sprite(host, &"hit_spark", Vector2.ZERO) != null:
			made += 1
	check(made == PerfQuality.max_effects(), "aynı anda en çok %d efekt sprite'ı" % PerfQuality.max_effects())
	for n in get_tree().get_nodes_in_group(FxSprite.GROUP):
		(n as FxSprite)._finish()
	Fx.set_limit_override(-1)

func _clear_particles() -> void:
	for e in get_tree().get_nodes_in_group(Fx.GROUP_ACTIVE):
		e.free()

# --- 2. Kamp ateşi ve lamba ---
func _test_flames() -> void:
	Settings.quality = Settings.Quality.HIGH
	var c := CAMPFIRE.instantiate()
	add_child(c)
	_junk.append(c)
	var fs := c.get_node("FlameSprite") as FlameSprite
	check(fs != null and fs.has_frames() and fs.is_playing(), "kamp ateşi karesi oynuyor")
	check(fs != null and fs.sprite_frames.get_animation_speed(&"default") == 6.0, "kamp ateşi 6 FPS")
	check(not (c.get_node("Flame") as CanvasItem).visible and not (c.get_node("Logs") as CanvasItem).visible,
			"kare varken yer tutucu gizli")
	check(fs != null and (fs.material as CanvasItemMaterial).light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED,
			"alev unshaded")
	if fs:
		fs.frame = 2
		check(is_equal_approx(fs.light.frame_scale, FlameSprite.FRAME_SCALES[2]) and fs.light.flicker == 0.0,
				"ışık titremesi kareyle uyumlu")
		fs.frame = 1
		check(is_equal_approx(fs.light.frame_scale, FlameSprite.FRAME_SCALES[1]), "ışık her karede güncellenir")
	var l := LAMP.instantiate()
	add_child(l)
	_junk.append(l)
	var ls := l.get_node("FlameSprite") as FlameSprite
	check(ls != null and ls.has_frames() and ls.sprite_frames == load("res://assets/effects/lamp_flame/lamp_flame_frames.tres"),
			"lamba alevi karesi")
	check(not (l.get_node("Lamp") as CanvasItem).visible and (l.get_node("Pole") as CanvasItem).visible, "lamba direği kalır")
	# Kare yokken eski çizim.
	VisualKit.frames_override[VisualKit.frames_path("effects", "campfire")] = null
	var c2 := CAMPFIRE.instantiate()
	add_child(c2)
	_junk.append(c2)
	check(not (c2.get_node("FlameSprite") as FlameSprite).has_frames() and (c2.get_node("Flame") as CanvasItem).visible,
			"kare yokken yer tutucu alev")
	VisualKit.frames_override.erase(VisualKit.frames_path("effects", "campfire"))

# --- 3. Pencere ışıkları ---
func _test_window_light() -> void:
	JobBoard.reset()
	ResourceManager.reset()
	ResourceManager.add(Const.RES_WOOD, 100)
	ResourceManager.add(Const.RES_METAL, 100)
	for id in ["storage", "farm", "hospital", "watchtower", "ammo_workshop", "engineering_workshop", "research_desk"]:
		var f := load(WindowLight.light_path(id)) as SpriteFrames if ResourceLoader.exists(WindowLight.light_path(id)) else null
		check(f != null and f.has_animation(&"idle") and f.has_animation(&"damaged"), "ışık katmanı: %s" % id)
		var base := load(VisualKit.frames_path("buildings", id)) as SpriteFrames
		if f and base:
			check(VisualKit.frame_size(f) == VisualKit.frame_size(base), "ışık katmanı bina karesiyle aynı boy: %s" % id)
	var site: BuildSite = SITE_SCENE.instantiate()
	site.building_data = STORAGE
	site.position = Vector2(5000, 0)
	add_child(site)
	_junk.append(site)
	site.interact(null)
	site.job.add_work(site.job.work_required)
	var b := site.building
	var bv := b.get_node("BuildingVisual") as BuildingVisual if b else null
	var wl := bv.window_light if bv else null
	check(wl != null, "binaya pencere ışığı eklendi")
	if wl == null:
		return
	check((wl.material as CanvasItemMaterial).light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED,
			"ışık katmanı unshaded (CanvasModulate'ten etkilenmez)")
	wl.set_darkness(0.0)
	check(not wl.is_lit(), "gündüz ışık görünmez")
	wl.set_darkness(1.0)
	check(wl.is_lit() and wl.animation == &"idle" and is_equal_approx(wl.modulate.a, 1.0), "gece ışık görünür")
	wl.set_darkness(0.3)
	check(wl.is_lit() and wl.modulate.a < 1.0, "akşam yarı parlak")
	wl.set_darkness(1.0)
	b.set_level(2)
	bv.refresh()
	check(wl.animation == &"idle_2", "seviye 2 ışık karesi")
	var hc := HealthComponent.of(b)
	hc.take_damage(hc.max_health * 0.6, null)
	check(wl.animation == &"damaged" and wl.is_lit(), "hasarlıda damaged ışık karesi (sönük pencereler)")
	var lit_idle := _lit_pixels(wl.sprite_frames, &"idle")
	var lit_dmg := _lit_pixels(wl.sprite_frames, &"damaged")
	check(lit_dmg > 0 and lit_dmg < lit_idle, "hasarlıda daha az pencere yanar (%d < %d)" % [lit_dmg, lit_idle])
	bv._on_died()
	check(not wl.is_lit(), "yıkılınca ışık kapalı")
	wl.set_darkness(1.0)
	check(not wl.is_lit(), "yıkılmış bina gece de sönük")

func _lit_pixels(f: SpriteFrames, anim: StringName) -> int:
	var tex := f.get_frame_texture(anim, 0) as AtlasTexture
	var img := tex.atlas.get_image()
	var r := Rect2i(tex.region)
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a > 0.5:
				n += 1
	return n

# --- 4. Zemin ---
func _test_ground() -> void:
	var root := Node2D.new()
	add_child(root)
	_junk.append(root)
	var ph := ColorRect.new()
	ph.name = "Visual"
	root.add_child(ph)
	var g := GroundTiles.new()
	root.add_child(g)
	check(g.has_tiles(), "zemin karoları yüklendi")
	check(not ph.visible, "zemin yer tutucusu gizlendi")
	check(g.top_strip != null and g.top_strip.get_size() == Vector2(256, 16), "üst şerit 16 karo")
	check(g.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED, "dikişsiz tekrar")
	# Şerit kenarı dikişsiz: ilk ve son karo aynı yüksekliğe sahip çim çizgisi (aynı karo ailesi).
	var img := g.top_strip.get_image()
	check(img.get_pixel(0, 15).a > 0.5 and img.get_pixel(255, 15).a > 0.5, "şeridin alt satırı dolu")
	var g2 := GroundTiles.new()
	g2.tile_dir = "res://yok"
	var ph2 := ColorRect.new()
	ph2.name = "Visual"
	var root2 := Node2D.new()
	add_child(root2)
	_junk.append(root2)
	root2.add_child(ph2)
	root2.add_child(g2)
	check(not g2.has_tiles() and ph2.visible, "karo yokken yer tutucu kalır")
	# Haritada zemin düğümü ve kilitli noktalar.
	var st := (load("res://scenes/world/test_map.tscn") as PackedScene).get_state()
	var found := false
	var locks := {}
	for i in st.get_node_count():
		var path := String(st.get_node_path(i))
		if path.ends_with("Ground/Tiles"):
			found = true
		for p in st.get_node_property_count(i):
			if st.get_node_property_name(i, p) == &"required_flag":
				locks[path.get_file()] = st.get_node_property_value(i, p)
	check(found, "test_map: Ground/Tiles var")
	check(locks.get("Farm") == &"bolum2_tamam" and locks.get("ResearchDesk") == &"bolum3_tamam",
			"test_map: Çiftlik ve Araştırma Masası kilitli (%s)" % str(locks))

# --- 5. Leyla'nın Notları ---
func _test_leyla_notes() -> void:
	StoryState.reset()
	var d := DIRECTOR_SCENE.instantiate() as StoryDirector
	add_child(d)
	var dlg := load("res://data/dialogues/bolum8_baslangic.tres") as DialogueData
	var original := dlg.lines.duplicate(true)
	EventBus.dialogue_requested.emit(dlg)
	check(dlg.lines == original and String(dlg.lines[0].speaker) == "Leyla", "Leyla yaşarken özgün satırlar")
	# Her not sürümü özgün diyalogla eşleşir ve Leyla'yı konuşturmaz.
	var notes_files := DirAccess.get_files_at("res://data/dialogues/notlar")
	check(notes_files.size() >= 9, "not sürümleri var (%d)" % notes_files.size())
	for f in notes_files:
		if not f.ends_with(".tres"):
			continue
		var n := load("res://data/dialogues/notlar/" + f) as DialogueData
		check(n != null and ResourceLoader.exists("res://data/dialogues/" + f), "not sürümünün özgünü var: %s" % f)
		for l in n.lines:
			check(String(l.speaker) != "Leyla", "notlarda Leyla konuşmaz: %s" % f)
	StoryState.set_flag(&"leyla_oldu")
	EventBus.dialogue_requested.emit(dlg)
	check(String(dlg.lines[0].speaker) == "Ece" and dlg.lines[0].text == d.notes_intro, "ilk seferde Ece ölüme değinir")
	check(String(dlg.lines[1].speaker) == StoryDirector.NOTES_SPEAKER and String(dlg.lines[1].text).begins_with("Notta"),
			"Leyla'nın replikleri notlardan")
	check(StoryState.has_flag(StoryDirector.FLAG_NOTES_INTRO), "değinme bayrağı kondu")
	EventBus.dialogue_finished.emit(dlg.id, -1)
	check(dlg.lines == original, "bitince paylaşılan kaynak özgün hâline döner")
	var dlg2 := load("res://data/dialogues/yan_denek0.tres") as DialogueData
	EventBus.dialogue_requested.emit(dlg2)
	check(dlg2.lines.size() == 1 and String(dlg2.lines[0].speaker) == StoryDirector.NOTES_SPEAKER, "değinme bir kez")
	EventBus.dialogue_finished.emit(dlg2.id, -1)
	# Seçenekli karar diyaloğu: seçenekler korunur.
	var k2 := load("res://data/dialogues/karar2.tres") as DialogueData
	EventBus.dialogue_requested.emit(k2)
	check(k2.choices.size() == 2 and k2.pauses_game and String(k2.lines[0].speaker) == StoryDirector.NOTES_SPEAKER,
			"karar 2: not satırları, seçenekler aynı")
	EventBus.dialogue_finished.emit(k2.id, 0)
	# Not sürümü olmayan diyalog değişmez.
	var b1 := load("res://data/dialogues/bolum1_baslangic.tres") as DialogueData
	var b1_lines := b1.lines.duplicate(true)
	EventBus.dialogue_requested.emit(b1)
	check(b1.lines == b1_lines, "not sürümü olmayan diyalog aynen")
	# Kayıt: değinme bayrağı StoryState ile korunur.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(StoryState.get_save_data()))
	StoryState.reset()
	StoryState.load_save_data(saved)
	check(StoryState.has_flag(StoryDirector.FLAG_NOTES_INTRO), "değinme yüklemede korunur")
	# Sahneden çıkınca bekleyen değişiklik geri alınır.
	EventBus.dialogue_requested.emit(dlg)
	check(String(dlg.lines[0].speaker) == StoryDirector.NOTES_SPEAKER, "ikinci kez: değinmesiz notlar")
	d.free()
	check(dlg.lines == original, "yönetmen silinince satırlar geri konur")
	StoryState.reset()

# --- 6. Ek saldırı ---
func _test_add_extra() -> void:
	StoryState.reset()
	DayNightManager.reset()
	StoryState.set_chapter(7)
	var wm: WaveManager = WAVE_SCENE.instantiate()
	wm.spawn_points = [Vector2(-1900, 0), Vector2(1900, 0)]
	add_child(wm)
	wm.set_process(false)
	var counts: Array[int] = []
	var on_wave := func(_day: int, n: int) -> void: counts.append(n)
	EventBus.wave_started.connect(on_wave)
	check(not DayNightManager.is_night(), "gündüz")
	check(wm.add_extra({"walker": 2, "runner": 1}, 1, 0.35) == 3 and wm.pending_extra_count() == 3,
			"gündüz eklenen ek saldırı sıradaki dalgayı bekler")
	wm.start_wave(4, 100.0)
	var base := wm.wave_size_for_day(4)
	check(counts.back() == base + 3 and wm.plan.size() == base + 3, "ek zombiler wave_started sayısına girer")
	check(wm.extra_count == 3 and wm.pending_extra_count() == 0, "bekleyen ek saldırı plana geçti")
	var right_extra := 0
	for e in wm.plan:
		if int(e["side"]) == 1 and float(e["time"]) >= 35.0 and float(e["time"]) <= 65.0:
			right_extra += 1
	check(right_extra >= 3, "ek zombiler sağdan, pencerenin %35'inden itibaren")
	check(wm.add_extra({"brute": 2}, 0, 0.5) == 2 and wm.plan.size() == base + 5 and wm.extra_count == 5,
			"dalga sürerken hemen plana eklenir")
	var sorted := true
	for i in range(1, wm.plan.size()):
		if float(wm.plan[i]["time"]) < float(wm.plan[i - 1]["time"]):
			sorted = false
	check(sorted, "plan zamana göre sıralı")
	EventBus.day_started.emit(5)
	wm.plan.clear()
	wm.wave_active = false
	# Force saldırısı: aynı sonuç (11 zombi, sağ), artık wave_started sayısında.
	var dir := DIRECTOR_SCENE.instantiate() as StoryDirector
	add_child(dir)
	dir.apply_choice_1(&"force")
	var extra := 0
	for k in dir.force_attack:
		extra += int(dir.force_attack[k])
	check(wm.pending_extra_count() == extra, "zorla kararı: ek saldırı gündüz sıraya alındı")
	EventBus.night_started.emit(9)
	await get_tree().process_frame
	var base9 := wm.wave_size_for_day(9)
	check(wm.plan.size() == base9 + extra and counts.back() == base9 + extra,
			"force saldırısı plana ve sayıya girdi (%d + %d)" % [base9, extra])
	var right_brutes := 0
	for e in wm.plan:
		if int(e["side"]) == dir.force_attack_side and (e["stats"] as ZombieStats).id == "brute":
			right_brutes += 1
	check(right_brutes >= int(dir.force_attack.get("brute", 0)), "force saldırısı sağdan")
	check(StoryState.has_flag(&"sanayi_saldirisi_yapildi"), "force saldırısı bir kez")
	EventBus.night_started.emit(10)
	await get_tree().process_frame
	check(wm.plan.size() == wm.wave_size_for_day(10), "ertesi gece ek saldırı yok")
	EventBus.wave_started.disconnect(on_wave)
	EventBus.day_started.emit(11)
	dir.free()
	wm.free()
	StoryState.reset()
	DayNightManager.reset()

# --- 7. Bölüm kilitleri ---
func _test_locks() -> void:
	StoryState.reset()
	JobBoard.reset()
	ResourceManager.reset()
	ResourceManager.add(Const.RES_WOOD, 100)
	var site: BuildSite = SITE_SCENE.instantiate()
	site.building_data = load("res://data/buildings/farm.tres")
	site.required_flag = &"bolum2_tamam"
	site.locked_reason = "Bölüm 2'yi bitir"
	site.position = Vector2(6000, 0)
	add_child(site)
	_junk.append(site)
	check(site.is_locked() and site.get_prompt().contains("kilitli: Bölüm 2'yi bitir"), "kilitli istem: %s" % site.get_prompt())
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	site.interact(null)
	check(site.state == BuildSite.State.EMPTY and ResourceManager.get_amount(Const.RES_WOOD) == wood, "kilitliyken inşa yok, kaynak harcanmaz")
	check(ManagementMenu.build_block_reason(site).begins_with("kilitli"), "yönetim ekranında kilit nedeni")
	StoryState.set_flag(&"bolum2_tamam")
	check(not site.is_locked() and site.get_prompt().begins_with("İnşa et"), "bayrakla açılır")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(StoryState.get_save_data()))
	StoryState.reset()
	check(site.is_locked(), "yeni oyunda kilitli")
	StoryState.load_save_data(saved)
	check(not site.is_locked(), "yüklemede açık kalır")
	site.interact(null)
	check(site.state == BuildSite.State.BUILDING, "açılınca inşa başlar")
	var desk: BuildSite = SITE_SCENE.instantiate()
	desk.building_data = load("res://data/buildings/research_desk.tres")
	desk.required_flag = &"bolum3_tamam"
	add_child(desk)
	_junk.append(desk)
	check(desk.is_locked() and desk.get_prompt().contains("kilitli"), "Araştırma Masası bölüm 3'e kadar kilitli")
	StoryState.set_flag(&"bolum3_tamam")
	check(not desk.is_locked(), "bolum3_tamam ile açılır")
	var free_site: BuildSite = SITE_SCENE.instantiate()
	free_site.building_data = load("res://data/buildings/farm.tres")
	add_child(free_site)
	_junk.append(free_site)
	StoryState.reset()
	check(not free_site.is_locked(), "kilitsiz nokta (varsayılan) etkilenmez")
	JobBoard.reset()

# --- 8. Kayıt sırası ---
func _test_load_order() -> void:
	var order := SaveManager.LOAD_ORDER
	var i_player := order.find("player")
	var i_dir := order.find("story_director")
	var i_quests := order.find("quests")
	check(i_player >= 0 and i_dir > i_player and i_quests > i_dir, "LOAD_ORDER: player < story_director < quests")
