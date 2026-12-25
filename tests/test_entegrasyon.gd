extends Node
## Bölümler arası entegrasyon hataları için gerileme testleri (koordinatör).

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	# Zombi saldırırken duvar yıkılıp silinince silinmiş hedefle çağrı betik hatası vermemeli.
	var attacker := Node2D.new()
	add_child(attacker)
	var atk := AttackComponent.new()
	atk.name = "AttackComponent"
	attacker.add_child(atk)
	atk.configure(5.0, 100.0, 0.0)
	var wall := Node2D.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	wall.add_child(hc)
	add_child(wall)
	var ref: Node2D = wall
	wall.free()
	check(not Targeting.is_alive(ref), "silinmiş hedef canlı sayılmamalı")
	check(not atk.try_attack(ref), "silinmiş hedefe saldırı false dönmeli")
	check(not atk.try_attack(ref, true), "silinmiş hedefe temas saldırısı false dönmeli")
	check(atk.distance_to(ref) == INF, "silinmiş hedefe uzaklık INF")
	attacker.queue_free()
	await _test_solo_soldier()
	await _test_encounter_decisions()
	await _test_engineer_training()
	await _test_outside_speed()
	return failures

## KARARLAR 36: duvar dışında işe gidip dönen birlik hızlı yürür; içeride ve savunmada normal.
func _test_outside_speed() -> void:
	var um: Node = load("res://scenes/systems/unit_manager.tscn").instantiate()
	um.spawn_start_units = false
	add_child(um)
	var w: Unit = um.spawn_unit(Const.ROLE_WORKER, Vector2(0, 0), -1.0, false)
	var base := w.stats.move_speed
	w.settlement_x = 0.0
	w.global_position.x = 100.0
	w._move_to(3000.0, Unit.State.MOVING)
	check(is_equal_approx(w.velocity.x, base), "duvar içinde normal hız")
	w.global_position.x = 2000.0
	w._move_to(3000.0, Unit.State.MOVING)
	check(is_equal_approx(w.velocity.x, base * w.stats.outside_speed_mult), "duvar dışında işe giderken hızlı")
	w._move_to(0.0, Unit.State.RETURNING)
	check(is_equal_approx(w.velocity.x, -base * w.stats.outside_speed_mult), "dönerken de hızlı")
	w._move_to(3000.0, Unit.State.FIGHTING)
	check(is_equal_approx(w.velocity.x, base), "dövüşte normal hız")
	um.queue_free()
	w.queue_free()
	await get_tree().process_frame

## KARARLAR 33: Mühendislik Atölyesi kuruluyken işçi mühendise çevrilebilir (tek yönlü).
func _test_engineer_training() -> void:
	var um: Node = load("res://scenes/systems/unit_manager.tscn").instantiate()
	um.spawn_start_units = false
	add_child(um)
	var w: Unit = um.spawn_unit(Const.ROLE_WORKER, Vector2(0, 0), -1.0, false)
	check(not um.can_change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER), "atölye yokken işçi mühendis olamaz")
	var ws := Node2D.new()
	var sc := GDScript.new()
	sc.source_code = "extends Node2D\nvar data: Resource\n"
	sc.reload()
	ws.set_script(sc)
	ws.set("data", load("res://data/buildings/engineering_workshop.tres"))
	ws.add_to_group(Const.GROUP_BUILDINGS)
	add_child(ws)
	check(um.role_change_block(Const.ROLE_WORKER, Const.ROLE_ENGINEER) == &"last_worker", "son işçi mühendis de olamaz")
	var w2: Unit = um.spawn_unit(Const.ROLE_WORKER, Vector2(400, 0), -1.0, false)
	check(um.can_change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER), "atölye varken işçi mühendis olabilir")
	check(um.change_role(Const.ROLE_WORKER, Const.ROLE_ENGINEER) and w.role == Const.ROLE_ENGINEER, "dönüşüm yapılır")
	check(not um.can_change_role(Const.ROLE_ENGINEER, Const.ROLE_WORKER), "mühendis geri çevrilmez")
	ws.queue_free()
	um.queue_free()
	w.queue_free()
	w2.queue_free()
	await get_tree().process_frame

## KARARLAR #8: tek asker gece merkezde bekler, zombi yaklaşan yana geçer.
func _test_solo_soldier() -> void:
	var um: Node = load("res://scenes/systems/unit_manager.tscn").instantiate()
	um.spawn_start_units = false
	add_child(um)
	var soldier: Unit = um.spawn_unit(Const.ROLE_SOLDIER, Vector2(0, 0), -1.0, false)
	DayNightManager.reset()
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	um.assign_defense()
	um._update_solo_soldier()
	check(is_equal_approx(soldier.defend_x, 0.0), "tek asker zombi yokken merkezde")
	var z := Node2D.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	z.add_child(hc)
	z.add_to_group(Const.GROUP_ZOMBIES)
	z.position = Vector2(900, 0)
	add_child(z)
	um._update_solo_soldier()
	check(um.solo_side == 1.0 and soldier.defend_x > 0.0, "tek asker sağdan gelen zombiye geçer")
	z.position = Vector2(-500, 0)
	um._update_solo_soldier()
	check(um.solo_side == -1.0 and soldier.defend_x < 0.0, "tek asker sola geçer")
	DayNightManager.reset()
	um._update_solo_soldier()
	check(um.solo_side == 0.0 and is_equal_approx(soldier.defend_x, 0.0), "gündüz merkeze döner")
	z.queue_free()
	um.queue_free()
	soldier.queue_free()
	await get_tree().process_frame

## Aşama 5 kararları: dolaşan zombiler oyuncuyu (KARARLAR 114'ten beri peşindeki askeri de) hedefler; ödül grup dururken alınabilir,
## alınınca respawn_days gün sonra yenilenir; mühimmat başlangıcı kapasiteye sığar.
func _test_encounter_decisions() -> void:
	# KARARLAR 114: duvarın dışında liderin peşindeki asker de hedeftir; işçiler ve kurtarılanlar (`units`) değil.
	check(Zombie.ROAM_TARGET_GROUPS == [Const.GROUP_PLAYER, Zombie.GROUP_ROAM_BAIT] and not Zombie.ROAM_TARGET_GROUPS.has(Const.GROUP_UNITS), "dolaşan zombi oyuncuyu ve peşindeki askeri hedefler, öteki birlikleri değil")
	var p := EncounterPoint.new()
	p.encounter_id = "test_enc"
	p.danger_override = 2
	p.reward_type = Const.RES_METAL
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	check(p.alive_count() > 0, "karşılaşma grubu doğdu")
	check(p.reward_pending(), "ödül grup dururken noktada")
	var before := ResourceManager.get_amount(Const.RES_METAL)
	p.reward.interact(null)
	check(ResourceManager.get_amount(Const.RES_METAL) > before, "ödül alındı")
	check(not p.reward_pending() and p.reward_cooldown == p.config.respawn_days, "ödül alınınca bekleme başlar")
	var saved := p.get_save_data()
	check(int(saved.get("reward_cooldown", -1)) == p.config.respawn_days and not saved.has("reward"), "bekleme kayda yazılır")
	for i in p.config.respawn_days:
		EventBus.day_started.emit(50 + i)
	check(p.reward_pending() and p.reward_cooldown == 0, "bekleme bitince ödül yenilenir")
	p.queue_free()
	await get_tree().process_frame
	var eco_cfg: EconomyConfig = load("res://data/economy/economy.tres")
	check(int(Balance.STARTING_RESOURCES[Const.RES_AMMO]) <= eco_cfg.capacity_for(Const.RES_AMMO, 0), "başlangıç mühimmatı temel kapasiteye sığar")
