class_name RepairManager
extends Node
## Onarım sistemi (GDD 6.1, 6.4). `buildings` grubundaki binaların HealthComponent'ini izler; canı
## `repair_below` oranının altına düşen bina için JobBoard'a `Job.Type.REPAIR` işi ilan eder.
## Sahne: scenes/systems/unit_manager.tscn → `UnitManager/RepairManager`.
##
## İş miktarı = eksik can / `hp_per_work`. İşçi çalıştıkça (job.progressed) bina iyileşir ve odun
## harcanır: her `hp_per_wood` can için 1 odun, ilerledikçe peşin ödenir. Odun biterse iş iptal edilir;
## odun gelince yeniden ilan edilir. İşçiler gece çalışmaz, onarım gündüz yapılır. Mühendis onarımı
## `UnitStats.engineer_repair_mult` kat hızlı yapar (Unit tarafında).
## Bina yıkılırsa iş iptal edilir. Onarım işleri kaydedilmez: yüklemeden sonra hasarlı bina için yeniden ilan edilir.

## Canı azami canın bu oranının altına düşen bina onarılır.
@export_range(0.0, 1.0) var repair_below := 0.9
## İşçinin bir iş birimiyle (iş hızı 1 iken 1 sn) onardığı can.
@export var hp_per_work := 10.0
## 1 odun karşılığı onarılan can.
@export var hp_per_wood := 20.0
## Binaları tarama aralığı (sn).
@export var scan_interval := 0.5

## Bina örnek kimliği → iş.
var _jobs: Dictionary = {}
## İş → {"building": Node, "credit": float (peşin ödenmiş, henüz onarılmamış can), "applied": float}
var _info: Dictionary = {}
var _scan_left := 0.0

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = scan_interval
		scan()

## Hasarlı binalar için iş ilan eder, geçersiz işleri iptal eder.
func scan() -> void:
	for id in _jobs.keys():
		var j: Job = _jobs[id]
		var b: Variant = _info[j].building if _info.has(j) else null
		if j.is_done or not _building_alive(b):
			_cancel(j)
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if _jobs.has(n.get_instance_id()) or not _building_alive(n):
			continue
		var hc := HealthComponent.of(n)
		if hc == null or hc.health >= hc.max_health * repair_below:
			continue
		if not ResourceManager.can_afford({Const.RES_WOOD: 1}):
			continue
		_post(n as Node2D, hc)

## Bu binanın açık onarım işi (yoksa null).
func job_for(building: Node) -> Job:
	return _jobs.get(building.get_instance_id(), null) if building != null else null

func _post(b: Node2D, hc: HealthComponent) -> void:
	var missing := hc.max_health - hc.health
	var j := Job.new(Job.Type.REPAIR, b, missing / hp_per_work)
	_jobs[b.get_instance_id()] = j
	_info[j] = {"building": b, "id": b.get_instance_id(), "credit": 0.0, "applied": 0.0}
	j.progressed.connect(_on_progressed)
	j.completed.connect(_on_ended)
	j.cancelled.connect(_on_ended)
	JobBoard.post(j)

## İlerlemeyi cana çevirir, gerekirse odun harcar. Odun yetmezse iş iptal edilir.
func _on_progressed(j: Job, _ratio: float) -> void:
	var info: Dictionary = _info.get(j, {})
	if info.is_empty() or not _building_alive(info.building):
		return
	var hc := HealthComponent.of(info.building)
	var target_hp: float = j.work_done * hp_per_work
	var gain: float = target_hp - float(info.applied)
	if gain <= 0.0:
		return
	while float(info.credit) < gain:
		if not ResourceManager.spend({Const.RES_WOOD: 1}):
			break
		info.credit = float(info.credit) + hp_per_wood
	var heal := minf(gain, float(info.credit))
	info.credit = float(info.credit) - heal
	info.applied = float(info.applied) + heal
	hc.heal(heal)
	if heal < gain:
		# Odun bitti: işi durdur, odun gelince yeniden ilan edilir.
		_cancel.call_deferred(j)
	elif hc.health >= hc.max_health and not j.is_done:
		_cancel.call_deferred(j)

func _cancel(j: Job) -> void:
	if not _info.has(j):
		return
	if j.is_done:
		_on_ended(j)
	else:
		JobBoard.cancel(j)

func _on_ended(j: Job) -> void:
	if not _info.has(j):
		return
	_jobs.erase(_info[j].id)
	_info.erase(j)

## Parametre tipsiz: silinmiş bina güvenle false döner.
func _building_alive(b: Variant) -> bool:
	return Targeting.is_alive(b)
