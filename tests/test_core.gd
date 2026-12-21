extends Node
## Çekirdek sistemlerin duman testi. Çalıştır: tools/test.sh
## Her bölüm kendi testini tests/test_<bolum>.gd olarak ekler; tools/test.sh hepsini çalıştırır.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	# ResourceManager
	ResourceManager.reset()
	check(ResourceManager.get_amount(Const.RES_WOOD) == Balance.STARTING_RESOURCES[Const.RES_WOOD], "başlangıç odunu")
	ResourceManager.add(Const.RES_METAL, 5)
	var metal := int(Balance.STARTING_RESOURCES[Const.RES_METAL]) + 5
	check(ResourceManager.can_afford({Const.RES_METAL: metal}), "can_afford")
	check(not ResourceManager.spend({Const.RES_METAL: metal + 1}), "yetersiz kaynakta spend false")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal, "başarısız spend değiştirmemeli")
	check(ResourceManager.spend({Const.RES_METAL: metal}), "spend true")
	check(ResourceManager.get_amount(Const.RES_METAL) == 0, "spend sonrası 0")

	# DayNightManager
	DayNightManager.reset()
	var nights := [0]
	var on_night := func(_d: int) -> void: nights[0] += 1
	EventBus.night_started.connect(on_night)
	DayNightManager.skip_phase()
	DayNightManager._process(0.0)
	check(DayNightManager.is_night(), "gündüz bitince gece")
	check(nights[0] == 1, "night_started sinyali")
	DayNightManager.skip_phase()
	DayNightManager._process(0.0)
	check(DayNightManager.day == 2 and not DayNightManager.is_night(), "gece bitince gün 2")
	EventBus.night_started.disconnect(on_night)
	DayNightManager.reset()

	# HealthComponent
	var hc := HealthComponent.new()
	hc.max_health = 10.0
	add_child(hc)
	var died := [false]
	hc.died.connect(func() -> void: died[0] = true)
	hc.take_damage(4.0)
	check(is_equal_approx(hc.health, 6.0), "hasar")
	hc.take_damage(100.0)
	check(died[0] and hc.is_dead, "ölüm")
	hc.queue_free()

	# JobBoard
	JobBoard.reset()
	var target := Node2D.new()
	add_child(target)
	var job := Job.new(Job.Type.BUILD, target, 2.0)
	JobBoard.post(job)
	var worker := Node.new()
	check(JobBoard.claim_nearest(worker, Vector2.ZERO) == job, "iş alınır")
	check(JobBoard.claim_nearest(Node.new(), Vector2.ZERO) == null, "alınmış iş tekrar verilmez")
	job.add_work(1.0)
	check(not job.is_done, "yarım iş")
	check(job.add_work(1.0) and job.is_done, "iş biter")
	check(JobBoard.open_jobs().is_empty(), "biten iş panodan düşer")
	worker.free()

	# Çok işçili iş: en çok max_workers işçi, biri bırakınca yalnız onun yeri açılır.
	var shared := Job.new(Job.Type.BUILD, target, 10.0)
	shared.max_workers = 3
	JobBoard.post(shared)
	var crew: Array[Node] = [Node.new(), Node.new(), Node.new(), Node.new()]
	for i in 3:
		check(JobBoard.claim_nearest(crew[i], Vector2.ZERO) == shared, "%d. işçi aynı işe katılır" % (i + 1))
	check(JobBoard.claim_nearest(crew[3], Vector2.ZERO) == null and shared.worker_count() == 3, "dördüncü işçiye yer yok")
	check(JobBoard.open_jobs().is_empty(), "dolu iş açık sayılmaz")
	check(shared.slot_offset(crew[0]) == 0.0 and shared.slot_offset(crew[1]) == -shared.slot_offset(crew[2]) and shared.slot_offset(crew[1]) != 0.0,
			"işçiler yan yana durur")
	JobBoard.release(shared, crew[1])
	check(shared.is_claimed() and shared.has_worker(crew[0]) and shared.has_worker(crew[2]) and not shared.has_worker(crew[1]), "bırakan işçi yalnız kendi yerini boşaltır")
	check(JobBoard.claim_nearest(crew[0], Vector2.ZERO) == null, "işteki işçi aynı işi ikinci kez almaz")
	crew[0].free()
	check(shared.worker_count() == 1 and shared.worker == crew[2], "silinen işçi sayılmaz")
	# Yakında boş iş varsa işçiler dağılır; boş iş çok uzaktaysa yakındakine katılır.
	var near := Node2D.new()
	near.position.x = 150.0
	add_child(near)
	var second := Job.new(Job.Type.BUILD, near, 10.0)
	second.max_workers = 3
	JobBoard.post(second)
	check(JobBoard.peek_best(crew[3], Vector2.ZERO) == second, "yakındaki boş iş, işçisi olana yeğlenir")
	near.position.x = 1500.0
	check(JobBoard.peek_best(crew[3], Vector2.ZERO) == shared, "uzaktaki boş iş yerine yakındaki işe katılır")
	JobBoard.release(shared)
	check(not shared.is_claimed(), "işçi verilmezse herkes bırakır")
	JobBoard.reset()
	for i in range(1, 4):
		crew[i].free()
	near.queue_free()
	target.queue_free()
	return failures
