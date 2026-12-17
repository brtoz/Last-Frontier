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
	return failures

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
