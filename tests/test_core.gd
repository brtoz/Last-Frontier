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
	check(ResourceManager.can_afford({Const.RES_METAL: 5}), "can_afford")
	check(not ResourceManager.spend({Const.RES_METAL: 6}), "yetersiz kaynakta spend false")
	check(ResourceManager.get_amount(Const.RES_METAL) == 5, "başarısız spend değiştirmemeli")
	check(ResourceManager.spend({Const.RES_METAL: 5}), "spend true")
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
	target.queue_free()
	return failures
