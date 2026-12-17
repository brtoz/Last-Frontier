extends Node
## Aşama 0 (Aşama 5) çekirdek testleri: bölgeler, depo kapasitesi, rol şartlı işler.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _region(id: StringName, x: float, w: float, open: bool) -> Region:
	var r := Region.new()
	r.id = id
	r.width = w
	r.unlocked_by_default = open
	r.position = Vector2(x, 0)
	add_child(r)
	return r

func run() -> int:
	RegionManager.reset()
	var a := _region(&"test_a", -1000, 2000, true)
	var b := _region(&"test_b", 1000, 3000, false)
	var c := _region(&"test_c", 4000, 2000, true)
	check(RegionManager.region_at(0.0) == a, "x=0 A bölgesinde")
	check(RegionManager.region_at(1000.0) == b, "sınır sağdaki bölgeye ait")
	check(RegionManager.region_at(99999.0) == null, "harita dışı null")
	check(not RegionManager.is_unlocked(&"test_b"), "B kilitli başlar")
	var unlocked := [0]
	var on_unlock := func(_r: Node) -> void: unlocked[0] += 1
	EventBus.region_unlocked.connect(on_unlock)
	RegionManager.unlock(&"test_b")
	RegionManager.unlock(&"test_b")
	check(RegionManager.is_unlocked(&"test_b") and unlocked[0] == 1, "açma bir kez sinyal verir")
	EventBus.region_unlocked.disconnect(on_unlock)
	# Etkinlik: oyuncu yokken odak x = 0; C (4000+) uzak, devre dışı.
	RegionManager.refresh()
	check(a.is_active and b.is_active, "yakın bölgeler etkin")
	check(not c.is_active and c.process_mode == Node.PROCESS_MODE_DISABLED and not c.visible, "uzak bölge devre dışı ve gizli")
	# Kayıt gidiş-dönüş
	var data := JSON.parse_string(JSON.stringify(RegionManager.get_save_data())) as Dictionary
	b.is_unlocked = false
	RegionManager.load_save_data(data)
	check(b.is_unlocked, "kayıttan açık bölge geri gelir")
	for r in [a, b, c]:
		r.free()
	RegionManager.reset()

	# Depo kapasitesi
	ResourceManager.reset()
	check(ResourceManager.get_capacity(Const.RES_FOOD) == -1, "varsayılan sınırsız")
	ResourceManager.set_capacity(Const.RES_FOOD, 15)
	ResourceManager.add(Const.RES_FOOD, 100)
	check(ResourceManager.get_amount(Const.RES_FOOD) == 15, "kapasiteyi aşmaz")
	check(ResourceManager.free_space(Const.RES_FOOD) == 0, "boş yer 0")
	ResourceManager.reset()
	check(ResourceManager.get_capacity(Const.RES_FOOD) == -1, "reset kapasiteyi temizler")

	# Rol şartlı iş ve bitmeyen üretim işi
	JobBoard.reset()
	var target := Node2D.new()
	add_child(target)
	var job := Job.new(Job.Type.BUILD, target, 5.0)
	job.required_role = Const.ROLE_ENGINEER
	JobBoard.post(job)
	var worker := Node.new()
	worker.set_meta("x", 0)
	var w_script := GDScript.new()
	w_script.source_code = "extends Node\nvar role: StringName = &\"worker\"\n"
	w_script.reload()
	worker.set_script(w_script)
	check(JobBoard.claim_nearest(worker, Vector2.ZERO) == null, "işçi mühendis işini alamaz")
	worker.role = Const.ROLE_ENGINEER
	check(JobBoard.claim_nearest(worker, Vector2.ZERO) == job, "mühendis alır")
	var produce := Job.new(Job.Type.PRODUCE, target, INF)
	check(not produce.add_work(1000.0) and produce.ratio() == 0.0, "üretim işi bitmez")
	worker.free()
	target.queue_free()
	JobBoard.reset()
	return failures
