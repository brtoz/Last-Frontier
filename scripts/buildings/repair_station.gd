class_name RepairStation
extends Building
## Tamir İstasyonu (Aşama 9, A2, GDD 8.2). Mühendis kurar (`builder_role`). Gündüz, alanındaki
## (`data.effect_radius`, 0: bütün harita) hasarlı binaları yavaşça onarır: bina başına saniyede
## `data.effect_at(level)` × `TechManager.modifier("repair_speed")` can. Gece ve yıkılmış binada çalışmaz.

const GROUP := &"repair_stations"

## Onarım adımı (sn): her karede değil, bu aralıkla toplu uygulanır.
@export var tick := 0.5

## Bu istasyonun toplam onardığı can (bilgi/test amaçlı, kaydedilmez).
var repaired_total := 0.0
var _acc := 0.0

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)

func _process(delta: float) -> void:
	_acc += delta
	if _acc < tick:
		return
	var step := _acc
	_acc = 0.0
	if DayNightManager.is_night() or health.is_dead:
		return
	repair_step(step)

## `seconds` saniyelik onarımı uygular; onarılan toplam canı döner.
func repair_step(seconds: float) -> float:
	if data == null or seconds <= 0.0:
		return 0.0
	var amount := rate() * seconds
	if amount <= 0.0:
		return 0.0
	var total := 0.0
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if not (b is Building) or b.is_queued_for_deletion():
			continue
		var hc := HealthComponent.of(b)
		if hc == null or hc.is_dead or hc.health >= hc.max_health:
			continue
		if data.effect_radius > 0.0 and absf((b as Node2D).global_position.x - global_position.x) > data.effect_radius:
			continue
		var add := minf(amount, hc.max_health - hc.health)
		hc.set_health(hc.health + add)
		total += add
	repaired_total += total
	return total

## Bina başına saniyedeki onarım.
func rate() -> float:
	return (data.effect_at(level) if data else 0.0) * TechManager.modifier(&"repair_speed")
