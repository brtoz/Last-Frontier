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
	return failures
