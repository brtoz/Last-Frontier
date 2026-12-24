extends Node
## J. Birlikler Genişlemesi testleri. Çalıştır: tools/test.sh
## Zemin, iş hedefleri, binalar ve zombiler test içinde kurulur; test haritasına hile eklenmez.

const UM_SCENE := preload("res://scenes/systems/unit_manager.tscn")
const SURVIVOR_SCENE := preload("res://scenes/units/survivor.tscn")
const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WALL_SCENE := preload("res://scenes/buildings/wall.tscn")
const WALL_DATA := preload("res://data/buildings/wall.tres")
const WALKER := preload("res://data/zombies/walker.tres")

const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER
const D := Const.ROLE_DOCTOR
const E := Const.ROLE_ENGINEER

var failures := 0
var _ground: StaticBody2D

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (birlik2): ", msg)

func run() -> int:
	DayNightManager.running = false
	DayNightManager.reset()
	DayNightManager.running = false
	JobBoard.reset()
	ResourceManager.reset()
	await get_tree().process_frame
	_ground = _make_ground()
	await _test_roles()
	await _test_role_jobs()
	await _test_job_priority()
	await _test_shared_build()
	await _test_repair()
	await _test_repair_cost()
	await _test_injury()
	await _test_doctor()
	await _test_hunger()
	await _test_ammo()
	await _test_save_load()
	_ground.queue_free()
	JobBoard.reset()
	DayNightManager.reset()
	ResourceManager.reset()
	return failures

# --- Yardımcılar ---
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _make_ground() -> StaticBody2D:
	var ground := StaticBody2D.new()
	ground.collision_layer = Const.layer_bit(Const.LAYER_WORLD)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8000, 64)
	cs.shape = rect
	cs.position = Vector2(0, 32)
	ground.add_child(cs)
	add_child(ground)
	return ground

## Hızlı birlikli, başlangıç birliği doğurmayan yönetici. Dinlenme iyileşmesi kapalı.
func _make_manager() -> UnitManager:
	var um := UM_SCENE.instantiate() as UnitManager
	um.spawn_start_units = false
	um.unit_container = self
	var st := (um.unit_stats as UnitStats).duplicate() as UnitStats
	st.move_speed = 240.0
	st.rest_heal_rate = 0.0
	st.ammo_per_shot = 1.0  # mekanik testi: denge değerinden (0,5) bağımsız
	um.unit_stats = st
	var setup := (um.setup as UnitSetup).duplicate() as UnitSetup
	setup.home_spread = 0.0
	um.setup = setup
	add_child(um)
	return um

func _free_manager(um: UnitManager) -> void:
	for u: Unit in um.get_units():
		u.remove_silently()
	um.queue_free()
	JobBoard.reset()
	await _frames(2)

func _make_target(x: float) -> Node2D:
	var t := Node2D.new()
	t.position = Vector2(x, 0)
	add_child(t)
	return t

func _make_zombie(x: float, hp: float) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var st := WALKER.duplicate() as ZombieStats
	st.max_health = hp
	st.move_speed = 0.0
	st.damage = 0.0
	z.stats = st
	z.settlement_x = x
	z.spawn_x = x
	z.position = Vector2(x, 0)
	add_child(z)
	return z

func _make_wall(x: float) -> Building:
	var wall := WALL_SCENE.instantiate() as Building
	wall.setup(WALL_DATA, null)
	wall.position = Vector2(x, 0)
	add_child(wall)
	return wall

func _set_night(night: bool) -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT if night else DayNightManager.Phase.DAY

## Birliği yaralanma eşiğinin altına indirir.
func _wound(u: Unit) -> void:
	u.health.take_damage(u.health.max_health * (1.0 - u.stats.injury_ratio) + 1.0)

# --- 1. Roller, sayılar, dönüşümler ---
func _test_roles() -> void:
	var um := _make_manager()
	var w := um.spawn_unit(W, Vector2(0, 0))
	var s := um.spawn_unit(S, Vector2(10, 0))
	var d := um.spawn_unit(D, Vector2(20, 0))
	var e := um.spawn_unit(E, Vector2(30, 0))
	check(UnitManager.ROLES.size() == 4, "ROLES dört rol")
	check(um.get_counts() == {W: 1, S: 1, D: 1, E: 1}, "dört rol sayısı: %s" % [um.get_counts()])
	check(um.get_units(D) == [d] and um.get_units(E) == [e], "get_units(doktor/mühendis)")
	check(um.role_change_block(W, S) == &"last_worker" and um.can_change_role(S, W), "son işçi asker olamaz, asker→işçi serbest")
	var w2 := um.spawn_unit(W, Vector2(-500, 0))
	check(um.can_change_role(W, S), "ikinci işçi varken işçi→asker serbest")
	for pair in [[W, D], [W, E], [S, D], [S, E], [D, W], [D, S], [E, W], [E, S], [D, E], [E, D]]:
		check(not um.can_change_role(pair[0], pair[1]), "%s→%s izinsiz" % pair)
	check(not um.change_role(D, W), "doktor işçiye çevrilmez")
	check(um.get_counts()[D] == 1, "doktor sayısı değişmedi")
	check(um.change_role(W, S) and um.get_counts() == {W: 1, S: 2, D: 1, E: 1}, "işçi→asker")
	check(w.role == S and w2.role == W, "merkeze yakın işçi seçildi")
	# Rol renkleri (palet): dördü de farklı.
	var colors := {}
	for u: Unit in [w, s, d, e]:
		colors[u.get_node("Visual/Body").color] = true
	check(colors.size() == 3, "asker olan işçi asker rengini aldı; 3 farklı renk (işçi yok)")
	check(d.get_node("Visual/Body").color == um.unit_stats.doctor_color, "doktor rengi")
	check(e.get_node("Visual/Body").color == um.unit_stats.engineer_color, "mühendis rengi")
	check(not d.attack.enabled and not e.attack.enabled, "doktor ve mühendis savaşmaz")
	# Kurtarılan doktor adayı doktor olarak katılır.
	var sv := SURVIVOR_SCENE.instantiate() as Survivor
	sv.role = D
	sv.position = Vector2(500, 0)
	add_child(sv)
	await _frames(1)
	var r := um.rescue(sv)
	check(r != null and r.role == D and um.get_counts()[D] == 2, "kurtarılan doktor doktor olur")
	sv.queue_free()
	await _free_manager(um)

# --- 2. Rol şartlı iş, mühendis ---
func _test_role_jobs() -> void:
	_set_night(false)
	var um := _make_manager()
	var w := um.spawn_unit(W, Vector2(0, 0))
	var t_eng := _make_target(300.0)
	var eng_job := Job.new(Job.Type.BUILD, t_eng, 1000.0)
	eng_job.required_role = E
	JobBoard.post(eng_job)
	await _frames(5)
	check(w.job == null and eng_job.worker == null, "işçi mühendis işini almaz")
	var e := um.spawn_unit(E, Vector2(0, 0))
	# Mühendise daha yakın sıradan bir iş de olsun: önce kendi işini almalı.
	var t_near := _make_target(40.0)
	var near_job := Job.new(Job.Type.BUILD, t_near, 1000.0)
	JobBoard.post(near_job)
	await _frames(25)  # iş yoklama aralığı 0,3 sn
	check(eng_job.worker == e, "mühendis kendine özel işi önce alır")
	check(near_job.worker == w, "işçi sıradan işi alır")
	JobBoard.cancel(eng_job)
	await _frames(3)
	check(e.job == null or e.job == near_job, "özel iş bitince mühendis boşta")
	JobBoard.cancel(near_job)
	var t2 := _make_target(-60.0)
	var plain := Job.new(Job.Type.BUILD, t2, 1000.0)
	JobBoard.post(plain)
	await _frames(25)
	check(plain.worker == e or plain.worker == w, "sıradan iş alındı")
	w.set_role(S)
	await _frames(25)
	check(plain.worker == e, "işçi yokken mühendis işçi gibi çalışır")
	JobBoard.cancel(plain)
	for t in [t_eng, t_near, t2]:
		t.queue_free()
	await _free_manager(um)

# --- 3. İş önceliği ve gece ---
func _test_job_priority() -> void:
	_set_night(false)
	var um := _make_manager()
	var w := um.spawn_unit(W, Vector2(0, 0))
	var tp := _make_target(20.0)
	var produce := Job.new(Job.Type.PRODUCE, tp, INF)
	JobBoard.post(produce)
	await _frames(10)
	check(produce.worker == w, "işçi üretim işini alır")
	await _frames(20)
	check(produce.work_done > 0.0, "üretim işi ilerler")
	var tc := _make_target(-30.0)
	var clear := Job.new(Job.Type.CLEAR, tc, 1000.0)
	JobBoard.post(clear)
	await _frames(30)
	check(clear.worker == w and produce.worker == null, "CLEAR, PRODUCE'dan önce gelir")
	var tb := _make_target(60.0)
	var build := Job.new(Job.Type.BUILD, tb, 1000.0)
	JobBoard.post(build)
	await _frames(30)
	check(build.worker == w and clear.worker == null, "BUILD, CLEAR'dan önce gelir")
	JobBoard.cancel(build)
	await _frames(30)
	check(clear.worker == w, "BUILD bitince yeniden CLEAR")
	_set_night(true)
	await _frames(3)
	check(w.job == null and clear.worker == null and produce.worker == null, "gece CLEAR/PRODUCE bırakılır")
	var p := produce.work_done
	await _frames(20)
	check(is_equal_approx(produce.work_done, p), "gece üretim ilerlemez")
	_set_night(false)
	JobBoard.cancel(clear)
	await _frames(30)
	check(produce.worker == w, "gündüz üretime döner")
	JobBoard.cancel(produce)
	for t in [tp, tc, tb]:
		t.queue_free()
	await _free_manager(um)

# --- 3b. Aynı inşaatta birden çok işçi ---
func _test_shared_build() -> void:
	_set_night(false)
	ResourceManager.reset()
	var um := _make_manager()
	var site := (load("res://scenes/buildings/build_site.tscn") as PackedScene).instantiate() as BuildSite
	var data := WALL_DATA.duplicate() as BuildingData
	data.work_required = 1000.0
	site.building_data = data
	site.site_id = "OrtakInsaat"
	add_child(site)
	var ws: Array[Unit] = []
	for i in 2:
		ws.append(um.spawn_unit(W, Vector2(-20.0 + i * 40.0, 0)))
	site.interact(null)
	await _frames(40)
	check(site.job != null and site.job.worker_count() == 2, "iki işçi aynı inşaatta")
	check(ws[0].state == Unit.State.WORKING and ws[1].state == Unit.State.WORKING, "ikisi de çalışıyor")
	check(absf(ws[0].global_position.x - ws[1].global_position.x) >= 5.0, "iki işçi üst üste durmaz")
	var d0 := site.job.work_done
	await _frames(30)
	var per_frame := (site.job.work_done - d0) / 30.0 * Engine.physics_ticks_per_second
	check(absf(per_frame - 2.0 * um.unit_stats.work_speed) < 0.15, "iki işçi iki kat hızlı kurar (%.2f/sn)" % per_frame)
	for i in 2:
		ws.append(um.spawn_unit(W, Vector2(60.0 + i * 20.0, 0)))
	await _frames(60)
	check(site.job.worker_count() == data.max_builders and data.max_builders == 3, "bir inşaatta en çok 3 işçi (%d)" % site.job.worker_count())
	var first := site.job.worker as Unit
	first.health.take_damage(10000.0)
	check(site.job.worker_count() == 2 and not site.job.has_worker(first), "ölen işçi listeden düşer")
	await _frames(40)
	check(site.job.worker_count() == 3 and site.job.has_worker(ws[3]), "ölen işçinin yerini boştaki alır")
	_set_night(true)
	await _frames(3)
	check(not site.job.is_claimed(), "gece herkes inşaatı bırakır")
	_set_night(false)
	await _frames(40)
	var progress := site.job.work_done
	check(site.job.worker_count() == 3 and progress > 0.0, "gündüz kaldığı yerden sürer")
	site.job.add_work(1000.0)
	await _frames(3)
	check(site.state == BuildSite.State.BUILT, "inşaat biter")
	check(um.get_units(W).all(func(u: Unit) -> bool: return u.job == null), "bitince bütün işçiler boşa çıkar")
	site.building.queue_free()
	site.queue_free()
	await _free_manager(um)
	Settlement.reset()  # ölen işçi morali düşürdü
	ResourceManager.reset()

# --- 4. Onarım ---
func _test_repair() -> void:
	_set_night(false)
	ResourceManager.reset()
	var um := _make_manager()
	var rm := um.get_node("RepairManager") as RepairManager
	rm.hp_per_work = 100.0  # testte hızlı onarım
	rm.max_cost_ratio = 10.0  # burada can başına odun sınanır; tavan _test_repair_cost'ta
	DayNightManager.day = rm.free_days + 1  # bedelsiz günlerden sonra
	var wall := _make_wall(150.0)
	await _frames(2)
	var hc := HealthComponent.of(wall)
	rm.scan()
	check(rm.job_for(wall) == null, "sağlam binaya onarım işi yok")
	hc.take_damage(hc.max_health * 0.5)
	ResourceManager.spend({Const.RES_WOOD: ResourceManager.get_amount(Const.RES_WOOD)})
	rm.scan()
	check(rm.job_for(wall) == null, "odun yokken onarım işi ilan edilmez")
	ResourceManager.add(Const.RES_WOOD, 100)
	rm.scan()
	var job := rm.job_for(wall)
	check(job != null and job.type == Job.Type.REPAIR, "hasarlı binaya REPAIR işi")
	check(job != null and JobBoard.open_jobs().has(job), "onarım işi panoda")
	var missing := hc.max_health - hc.health
	var w := um.spawn_unit(W, Vector2(0, 0))
	await _frames(10)
	check(job.worker == w, "işçi onarım işini aldı")
	var wood_start := ResourceManager.get_amount(Const.RES_WOOD)
	for i in 60:
		await _frames(10)
		if job.is_done:
			break
	check(job.is_done and is_equal_approx(hc.health, hc.max_health), "onarım bitti, can dolu (%s)" % hc.health)
	var used := wood_start - ResourceManager.get_amount(Const.RES_WOOD)
	var expect := ceili(missing / rm.hp_per_wood - 0.001)
	check(used == expect, "onarım odun harcadı: %d (beklenen %d)" % [used, expect])
	await _frames(2)
	rm.scan()
	check(rm.job_for(wall) == null, "onarılan binanın işi kalktı")
	# Odun biterse iş iptal edilir.
	hc.take_damage(hc.max_health * 0.45)
	ResourceManager.spend({Const.RES_WOOD: ResourceManager.get_amount(Const.RES_WOOD)})
	ResourceManager.add(Const.RES_WOOD, 1)
	rm.scan()
	var job2 := rm.job_for(wall)
	for i in 40:
		await _frames(5)
		if rm.job_for(wall) == null:
			break
	check(rm.job_for(wall) == null and job2 != null and not job2.is_done, "odun bitince onarım durdu")
	check(ResourceManager.get_amount(Const.RES_WOOD) == 0, "tek odun harcandı")
	var hp_after := hc.health
	check(hp_after < hc.max_health and hp_after > hc.max_health * 0.5, "yalnızca bir odunluk onarıldı")
	# Bina yıkılırsa iş iptal.
	w.set_role(S)
	ResourceManager.add(Const.RES_WOOD, 100)
	rm.scan()
	var job3 := rm.job_for(wall)
	check(job3 != null, "odun gelince yeniden ilan")
	wall.queue_free()
	await _frames(2)
	rm.scan()
	check(job3 != null and not JobBoard.open_jobs().has(job3), "yıkılan binanın işi kalktı")
	# Mühendis daha hızlı onarır: aynı sürede işçiden çok iş.
	var e := um.spawn_unit(E, Vector2(150, 0))
	var te := _make_target(150.0)
	var tw := _make_target(-150.0)
	var je := Job.new(Job.Type.REPAIR, te, 1000.0)
	var jw := Job.new(Job.Type.REPAIR, tw, 1000.0)
	JobBoard.post(je)
	await _frames(3)
	var w2 := um.spawn_unit(W, Vector2(-150, 0))
	JobBoard.post(jw)
	await _frames(3)
	check(je.worker == e and jw.worker == w2, "mühendis ve işçi onarımda")
	var e0 := je.work_done
	var w0 := jw.work_done
	await _frames(30)
	var de := je.work_done - e0
	var dw := jw.work_done - w0
	check(dw > 0.0 and absf(de / dw - um.unit_stats.engineer_repair_mult) < 0.2,
			"mühendis %.1f kat hızlı onarır (%.2f / %.2f)" % [um.unit_stats.engineer_repair_mult, de, dw])
	JobBoard.cancel(je)
	JobBoard.cancel(jw)
	te.queue_free()
	tw.queue_free()
	await _free_manager(um)
	ResourceManager.reset()
	DayNightManager.day = 1

## Onarım bedeli: ilk günler bedelsiz; sonra bir onarım, binaya harcanan odunun yarısını geçmez.
func _test_repair_cost() -> void:
	_set_night(false)
	ResourceManager.reset()
	var um := _make_manager()
	var rm := um.get_node("RepairManager") as RepairManager
	rm.scan_interval = 1000.0  # taramayı test yapar
	await _frames(2)
	var wall := _make_wall(150.0)
	var hc := HealthComponent.of(wall)
	check(rm.free_days == 3, "ilk üç gün bedelsiz")
	check(rm.wood_cap(wall) == 3, "6 odunluk duvarın onarım tavanı 3 (%d)" % rm.wood_cap(wall))

	# 3. gün, odun yokken bile onarılır ve odun harcanmaz.
	DayNightManager.day = 3
	ResourceManager.spend({Const.RES_WOOD: ResourceManager.get_amount(Const.RES_WOOD)})
	hc.take_damage(hc.max_health * 0.7)
	rm.scan()
	check(rm.job_for(wall) != null, "bedelsiz günlerde odun olmadan da onarım ilan edilir")
	rm.job_for(wall).add_work(INF)
	check(is_equal_approx(hc.health, hc.max_health), "bedelsiz onarım bitti (%s)" % hc.health)
	ResourceManager.add(Const.RES_WOOD, 100)
	hc.take_damage(hc.max_health * 0.7)
	rm.scan()
	rm.job_for(wall).add_work(INF)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 100, "bedelsiz onarım odun harcamaz")

	# 4. gün: 180 can, can başına ödense 9 odundu; tavan 3. İş adım adım ilerler. Yarıdan çok yıkılan duvar onay
	# ister (test_menu_saha).
	DayNightManager.day = 4
	hc.take_damage(hc.max_health * 0.45)
	rm.scan()
	var j := rm.job_for(wall)
	for i in 100:
		if not j.is_done:
			j.add_work(j.work_required / 90.0)
	check(is_equal_approx(hc.health, hc.max_health), "tavanlı onarım tam cana getirir (%s)" % hc.health)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 97, "ağır onarım 3 odun (%d)" % (100 - ResourceManager.get_amount(Const.RES_WOOD)))

	# Küçük hasarda tavan değil can başına odun geçerli.
	hc.take_damage(41.0)
	rm.scan()
	rm.job_for(wall).add_work(INF)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 94, "41 canlık onarım 3 odun")
	hc.take_damage(hc.max_health * 0.1 + 0.5)
	rm.scan()
	rm.job_for(wall).add_work(INF)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 91, "yeni onarımın tavanı baştan sayılır")

	# Odun yarıda biterse kaldığı yerden sürer; toplam yine tavanı geçmez.
	ResourceManager.spend({Const.RES_WOOD: 90})
	hc.take_damage(hc.max_health * 0.45)
	rm.scan()
	j = rm.job_for(wall)
	for i in 100:
		if not j.is_done and rm.job_for(wall) == j:
			j.add_work(j.work_required / 90.0)
			await get_tree().process_frame
	check(rm.job_for(wall) == null and is_equal_approx(hc.health, 280.0), "odun bitince eksiğin üçte biri onarılmış durur (%s)" % hc.health)
	ResourceManager.add(Const.RES_WOOD, 50)
	rm.scan()
	j = rm.job_for(wall)
	for i in 100:
		if not j.is_done and rm.job_for(wall) == j:
			j.add_work(j.work_required / 90.0)
			await get_tree().process_frame
	check(is_equal_approx(hc.health, hc.max_health) and ResourceManager.get_amount(Const.RES_WOOD) == 48,
			"bölünen onarım toplam 3 odun (ikinci bölüm %d)" % (50 - ResourceManager.get_amount(Const.RES_WOOD)))

	# Geliştirilmiş duvarın tavanı seviye odununu da sayar: (6 + 10) / 2.
	wall.set_level(2)
	check(rm.wood_cap(wall) == 8, "2. seviye duvarın tavanı 8 (%d)" % rm.wood_cap(wall))
	wall.queue_free()
	await _free_manager(um)
	ResourceManager.reset()
	DayNightManager.day = 1

# --- 5. Yaralanma ---
func _test_injury() -> void:
	_set_night(false)
	var um := _make_manager()
	var s := um.spawn_unit(S, Vector2(200, 0))
	var w := um.spawn_unit(W, Vector2(-100, 0))
	var t := _make_target(-300.0)
	var job := Job.new(Job.Type.BUILD, t, 1000.0)
	JobBoard.post(job)
	await _frames(5)
	check(job.worker == w, "işçi işte")
	var injured: Array = []
	var on_inj := func(u: Node) -> void: injured.append(u)
	EventBus.unit_injured.connect(on_inj)
	# Eşiğin üstünde hasar: yaralanmaz.
	s.health.take_damage(s.health.max_health * (1.0 - um.unit_stats.injury_ratio) - 2.0)
	check(not s.injured and injured.is_empty(), "eşik üstünde yaralanma yok")
	s.health.take_damage(3.0)
	check(s.injured and injured == [s], "eşik altında yaralandı, unit_injured")
	check(s.state == Unit.State.INJURED and not s.attack.enabled, "yaralı savaşmaz (INJURED)")
	check(not um._fit_soldiers().has(s), "yaralı asker savunmaya atanmaz")
	_wound(w)
	check(w.injured and w.job == null and job.worker == null, "yaralı işçi işi bıraktı")
	await _frames(60)
	check(absf(s.global_position.x - um.care_x(s)) <= 6.0, "yaralı merkeze çekildi")
	check(absf(w.global_position.x - um.care_x(w)) <= 6.0, "yaralı işçi merkeze çekildi")
	check(job.worker == null, "yaralı iş almaz")
	# Hastane varsa oraya çekilir (I'nin binası: `hospitals` grubu).
	var hosp := Node2D.new()
	hosp.position = Vector2(-220, 0)
	hosp.add_to_group(um.setup.hospital_group)
	var mark := Marker2D.new()
	mark.name = "DoctorPoint"
	mark.position = Vector2(12, 0)
	hosp.add_child(mark)
	var bed := Marker2D.new()
	bed.name = "BedPoint"
	bed.position = Vector2(-10, 0)
	hosp.add_child(bed)
	add_child(hosp)
	check(is_equal_approx(um.hospital_x(), -208.0), "Hastane doktor noktası bulundu")
	check(is_equal_approx(um.hospital_x(true), -230.0), "Hastane yatak noktası bulundu")
	await _frames(60)
	check(absf(s.global_position.x - (-230.0)) <= 6.0, "yaralı Hastane yatağına çekildi")
	hosp.queue_free()
	await _frames(1)
	check(is_nan(um.hospital_x()), "Hastane yokken NAN")
	# Can sıfırsa ölüm aynen sürer.
	var died: Array = []
	var on_died := func(u: Node) -> void: died.append(u)
	EventBus.unit_died.connect(on_died)
	s.health.take_damage(1000.0)
	check(died == [s] and s.state == Unit.State.DEAD, "yaralı ölebilir")
	EventBus.unit_died.disconnect(on_died)
	EventBus.unit_injured.disconnect(on_inj)
	JobBoard.cancel(job)
	t.queue_free()
	await _frames(30)
	await _free_manager(um)

# --- 6. Doktor ---
func _test_doctor() -> void:
	_set_night(true)  # doktor gece de çalışır
	ResourceManager.reset()
	ResourceManager.add(Const.RES_MEDICINE, 2)
	var um := _make_manager()
	um.unit_stats.heal_rate_medicine = 20.0
	um.unit_stats.heal_rate_no_medicine = 2.0
	var p := um.spawn_unit(W, Vector2(100, 0))
	_wound(p)
	var doc := um.spawn_unit(D, Vector2(-100, 0))
	var healed: Array = []
	var on_heal := func(u: Node) -> void: healed.append(u)
	EventBus.unit_healed.connect(on_heal)
	await _frames(10)
	check(doc.patient == p and p.caretaker == doc, "doktor yaralıyı üstlendi")
	var med0 := ResourceManager.get_amount(Const.RES_MEDICINE)
	for i in 60:
		await _frames(5)
		if not p.injured:
			break
	check(not p.injured and healed == [p], "ilaçlı tedavi iyileştirdi, unit_healed")
	check(is_equal_approx(p.health.health, p.health.max_health), "can doldu")
	check(med0 - ResourceManager.get_amount(Const.RES_MEDICINE) <= um.unit_stats.medicine_per_treatment
			and ResourceManager.get_amount(Const.RES_MEDICINE) == 2 - um.unit_stats.medicine_per_treatment,
			"tedavi başına 1 ilaç")
	check(doc.patient == null and p.caretaker == null, "tedavi bitince bağ çözüldü")
	# İlaçsız: daha yavaş.
	ResourceManager.spend({Const.RES_MEDICINE: ResourceManager.get_amount(Const.RES_MEDICINE)})
	_wound(p)
	await _frames(40)
	check(doc.patient == p and doc.state == Unit.State.WORKING, "doktor ilaçsız tedavide")
	var h0 := p.health.health
	await _frames(30)
	var slow := p.health.health - h0
	check(not p.medicated and slow > 0.0, "ilaçsız iyileştirme var (%.2f)" % slow)
	ResourceManager.add(Const.RES_MEDICINE, 1)
	await _frames(2)
	check(p.medicated and ResourceManager.get_amount(Const.RES_MEDICINE) == 0, "ilaç gelince harcandı")
	var h1 := p.health.health
	await _frames(30)
	var fast := p.health.health - h1
	check(fast > slow * 2.0 or not p.injured, "ilaçlı tedavi daha hızlı (%.2f > %.2f)" % [fast, slow])
	# Doktor kendine bakamaz; yaralı doktor savaşmaz/çalışmaz.
	healed.clear()
	p.health.set_health(p.health.max_health)
	await _frames(2)
	_wound(doc)
	await _frames(5)
	check(doc.injured and doc.patient == null and um.claim_patient(doc) == null, "doktor kendini tedavi etmez")
	EventBus.unit_healed.disconnect(on_heal)
	_set_night(false)
	await _free_manager(um)
	ResourceManager.reset()

# --- 7. Açlık ---
func _test_hunger() -> void:
	_set_night(false)
	var um := _make_manager()
	var w1 := um.spawn_unit(W, Vector2(-40, 0))
	var s1 := um.spawn_unit(S, Vector2(0, 0))
	var w2 := um.spawn_unit(W, Vector2(40, 0))
	EventBus.food_distributed.emit(1, 2)
	check(not w1.hungry and s1.hungry and w2.hungry, "en son katılan 2 birlik aç")
	check(um.get_hungry().size() == 2, "get_hungry")
	check(is_equal_approx(s1.attack.damage, um.unit_stats.damage * um.unit_stats.hungry_damage_mult), "aç asker az hasar")
	check(is_equal_approx(w2.work_rate(), um.unit_stats.work_speed * um.unit_stats.hungry_work_mult), "aç işçi yavaş")
	check(is_equal_approx(w1.work_rate(), um.unit_stats.work_speed), "tok işçi normal")
	# Aç işçi gerçekten yavaş çalışır.
	var ta := _make_target(-40.0)
	var tb := _make_target(40.0)
	var ja := Job.new(Job.Type.BUILD, ta, 1000.0)
	var jb := Job.new(Job.Type.BUILD, tb, 1000.0)
	JobBoard.post(ja)
	JobBoard.post(jb)
	await _frames(40)
	check(ja.worker == w1 and jb.worker == w2, "iki işçi işte")
	var a0 := ja.work_done
	var b0 := jb.work_done
	await _frames(30)
	var ra := ja.work_done - a0
	var rb := jb.work_done - b0
	check(ra > 0.0 and absf(rb / ra - um.unit_stats.hungry_work_mult) < 0.1, "aç işçi yarı hızda (%.2f / %.2f)" % [rb, ra])
	# Ertesi gün doyarsa düzelir.
	EventBus.food_distributed.emit(3, 0)
	check(um.get_hungry().is_empty(), "ertesi gün doyanlar düzeldi")
	check(is_equal_approx(s1.attack.damage, um.unit_stats.damage), "asker hasarı düzeldi")
	JobBoard.cancel(ja)
	JobBoard.cancel(jb)
	ta.queue_free()
	tb.queue_free()
	await _free_manager(um)

# --- 8. Mühimmat ---
func _test_ammo() -> void:
	_set_night(false)
	ResourceManager.reset()
	ResourceManager.spend({Const.RES_AMMO: ResourceManager.get_amount(Const.RES_AMMO)})
	ResourceManager.add(Const.RES_AMMO, 2)
	var um := _make_manager()
	var s := um.spawn_unit(S, Vector2(0, 0))
	var z := _make_zombie(100.0, 1000.0)
	var hc := HealthComponent.of(z)
	await _frames(3)
	check(ResourceManager.get_amount(Const.RES_AMMO) == 1 and hc.health < 1000.0, "atış 1 mühimmat harcadı")
	check(is_equal_approx(1000.0 - hc.health, um.unit_stats.damage), "menzilli hasar")
	s.attack.reset_cooldown()
	await _frames(2)
	check(ResourceManager.get_amount(Const.RES_AMMO) == 0, "ikinci atış son mühimmatı harcadı")
	var hp := hc.health
	s.attack.reset_cooldown()
	await _frames(3)
	check(s.melee, "mühimmat bitince yakın dövüş")
	check(is_equal_approx(s.attack.attack_range, um.unit_stats.melee_range), "yakın dövüş menzili kısa")
	check(is_equal_approx(hc.health, hp), "menzil dışındaki zombiye mühimmatsız ateş yok")
	z.queue_free()
	var z2 := _make_zombie(s.global_position.x + um.unit_stats.melee_range - 4.0, 1000.0)
	s.attack.reset_cooldown()
	await _frames(3)
	var hc2 := HealthComponent.of(z2)
	check(is_equal_approx(1000.0 - hc2.health, um.unit_stats.melee_damage), "yakın dövüş hasarı düşük (%s)" % (1000.0 - hc2.health))
	check(ResourceManager.get_amount(Const.RES_AMMO) == 0, "yakın dövüş mühimmat harcamaz")
	ResourceManager.add(Const.RES_AMMO, 5)
	await _frames(2)
	check(not s.melee and is_equal_approx(s.attack.attack_range, um.unit_stats.attack_range), "mühimmat gelince menzilli")
	z2.queue_free()
	await _free_manager(um)
	ResourceManager.reset()

# --- 9. Kayıt ---
func _test_save_load() -> void:
	_set_night(false)
	var um := _make_manager()
	um.spawn_unit(W, Vector2(-50, 0))
	var d := um.spawn_unit(D, Vector2(10, 0))
	var e := um.spawn_unit(E, Vector2(30, 0))
	var s := um.spawn_unit(S, Vector2(60, 0))
	_wound(e)
	e.medicated = true
	EventBus.food_distributed.emit(2, 2)  # s ve e aç
	check(s.hungry and e.hungry and not d.hungry, "kayıt öncesi açlar")
	var json := JSON.stringify(um.get_save_data())
	var data: Dictionary = JSON.parse_string(json)
	um.load_save_data({"units": [], "rescued": []})
	var events := [0]
	var on_ev := func(_u: Node) -> void: events[0] += 1
	EventBus.unit_injured.connect(on_ev)
	EventBus.unit_healed.connect(on_ev)
	EventBus.unit_spawned.connect(on_ev)
	um.load_save_data(data)
	EventBus.unit_injured.disconnect(on_ev)
	EventBus.unit_healed.disconnect(on_ev)
	EventBus.unit_spawned.disconnect(on_ev)
	check(events[0] == 0, "yüklemede sinyal yayılmaz")
	check(um.get_counts() == {W: 1, S: 1, D: 1, E: 1}, "dört rol geri yüklendi: %s" % [um.get_counts()])
	var e2 := um.get_units(E)[0] as Unit
	var s2 := um.get_units(S)[0] as Unit
	var d2 := um.get_units(D)[0] as Unit
	check(e2.injured and e2.medicated and e2.state == Unit.State.INJURED, "yaralı ve ilaç durumu geri yüklendi")
	check(e2.hungry and s2.hungry and not d2.hungry, "açlık geri yüklendi")
	check(is_equal_approx(s2.attack.damage, um.unit_stats.damage * um.unit_stats.hungry_damage_mult), "aç asker hasarı yüklemede")
	# Yeni açlık seçimi sırayı korur: son katılan yine son.
	EventBus.food_distributed.emit(3, 1)
	check(s2.hungry and not e2.hungry, "yüklemeden sonra katılım sırası korunur")
	# Eski kayıt (injured anahtarı yok): eşik altındaki can yaralı sayılır.
	um.load_save_data({"units": [{"role": "doctor", "x": 0.0, "y": 0.0, "health": 5.0}], "rescued": []})
	check((um.get_units()[0] as Unit).injured, "eski kayıtta düşük can yaralı")
	await _free_manager(um)
