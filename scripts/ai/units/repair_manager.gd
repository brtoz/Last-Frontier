class_name RepairManager
extends Node
## Onarım sistemi (GDD 6.1, 6.4). `buildings` grubundaki binaların HealthComponent'ini izler; canı
## `repair_below` oranının altına düşen bina için JobBoard'a `Job.Type.REPAIR` işi ilan eder.
## Sahne: scenes/systems/unit_manager.tscn → `UnitManager/RepairManager`.
##
## İş miktarı = eksik can / `hp_per_work`. İşçi çalıştıkça (job.progressed) bina iyileşir ve odun
## harcanır: her `hp_per_wood` can için 1 odun, ilerledikçe peşin ödenir. İlk `free_days` gün onarım
## bedelsizdir; sonrasında bir onarımın toplamı binaya harcanan odunun `max_cost_ratio` katını geçmez (tavan
## bağlıyorsa odun, eksik cana eşit yayılır). Odun biterse iş iptal edilir; odun gelince kaldığı yerden,
## ödenen tavandan düşülerek yeniden ilan edilir. İşçiler gece çalışmaz, onarım gündüz yapılır. Mühendis onarımı
## `UnitStats.engineer_repair_mult` kat hızlı yapar (Unit tarafında).
## Canı `WallStakesConfig.big_repair_below` oranının altına düşen duvar bedelsiz günlerden sonra kendiliğinden
## onarılmaz (KARARLAR 110): bedeli (aynı odun, `big_repair_cost`) duvarın üstünde peşin ödenince (`approve`) iş açılır ve
## duvar tam cana dönene kadar odun istemez.
## Bina yıkılırsa iş iptal edilir. Onarım işleri kaydedilmez: yüklemeden sonra hasarlı bina için yeniden ilan edilir.

## Bina verisi olmayan yapıda (test) onarım tavanı yok.
const NO_CAP := 1 << 30
const EPS := 0.001
const GROUP := &"repair_manager"

## Canı azami canın bu oranının altına düşen bina onarılır.
@export_range(0.0, 1.0) var repair_below := 0.9
## İşçinin bir iş birimiyle (iş hızı 1 iken 1 sn) onardığı can.
@export var hp_per_work := 10.0
## 1 odun karşılığı onarılan can.
@export var hp_per_wood := 20.0
## Oyunun ilk bu kadar gününde onarım odun harcamaz.
@export var free_days := 3
## Bir onarımın en yüksek odun bedeli: binanın kuruluş ve seviye odununun bu katı (en az 1 odun).
@export_range(0.0, 1.0) var max_cost_ratio := 0.5
## Binaları tarama aralığı (sn).
@export var scan_interval := 0.5

## Bina örnek kimliği → iş.
var _jobs: Dictionary = {}
## İş → {"building": Node, "credit": float (peşin ödenmiş, henüz onarılmamış can), "applied": float,
## "hp_per_wood": float (tavana göre), "cap": int}
var _info: Dictionary = {}
## Bina örnek kimliği → süren onarımda harcanan odun. Bina tam cana dönünce ya da yıkılınca silinir.
var _spent: Dictionary = {}
var _scan_left := 0.0

func _ready() -> void:
	add_to_group(GROUP)

static func find(tree: SceneTree) -> RepairManager:
	return tree.get_first_node_in_group(GROUP) as RepairManager if tree != null else null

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
		if j.is_done or not _building_alive(b) or needs_approval(b):
			_cancel(j)
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if _jobs.has(n.get_instance_id()) or not _building_alive(n):
			continue
		var hc := HealthComponent.of(n)
		if hc == null:
			continue
		if hc.health >= hc.max_health * (1.0 if _is_paid(n) else repair_below):
			_settle(n, hc)
			continue
		if needs_approval(n):
			continue
		if not _is_free(n, wood_cap(n)) and not ResourceManager.can_afford({Const.RES_WOOD: 1}):
			continue
		_post(n as Node2D, hc)

## Bu binanın açık onarım işi (yoksa null).
func job_for(building: Node) -> Job:
	return _jobs.get(building.get_instance_id(), null) if building != null else null

## Ağır hasarlı duvar bedelinin onaylanmasını mı bekliyor. Daha önce harcanan odun tavanı doldurduysa beklemez.
func needs_approval(building: Node) -> bool:
	var w := building as Wall
	if w == null or not _building_alive(w) or w.repair_paid or DayNightManager.day <= free_days:
		return false
	return w.health.health < w.health.max_health * Wall.CONFIG.big_repair_below and not big_repair_cost(w).is_empty()

## Büyük onarımın bedeli: kendiliğinden onarımın harcayacağı odun (tavanı aynı).
func big_repair_cost(w: Wall) -> Dictionary:
	var wood := mini(ceili((w.health.max_health - w.health.health) / hp_per_wood - EPS), wood_cap(w) - int(_spent.get(w.get_instance_id(), 0)))
	return {Const.RES_WOOD: wood} if wood > 0 else {}

## Bedeli öder ve onarım işini açar; olmadıysa false.
func approve(w: Wall) -> bool:
	if not needs_approval(w) or not ResourceManager.spend(big_repair_cost(w)):
		return false
	w.repair_paid = true
	if job_for(w) == null:
		_post(w, w.health)
	UnitManager.staff(get_tree(), job_for(w))
	return true

func _is_paid(building: Node) -> bool:
	return building is Wall and (building as Wall).repair_paid

## Onarım tamamlandı: sonraki hasarın tavanı ve onayı baştan sayılır.
func _settle(building: Node, hc: HealthComponent) -> void:
	if _is_paid(building) and hc.health >= hc.max_health:
		(building as Wall).repair_paid = false

## Bir onarımın bu binada harcayabileceği en çok odun.
func wood_cap(building: Node) -> int:
	var data := building.get("data") as BuildingData
	if data == null:
		return NO_CAP
	var wood := int(data.cost.get(Const.RES_WOOD, 0))
	for lv in range(2, int(building.get("level")) + 1):
		var ld := data.level_data(lv)
		if ld != null:
			wood += int(ld.cost.get(Const.RES_WOOD, 0))
	return maxi(floori(wood * max_cost_ratio), 1)

func _is_free(building: Node, cap: int) -> bool:
	return DayNightManager.day <= free_days or _is_paid(building) or int(_spent.get(building.get_instance_id(), 0)) >= cap

func _post(b: Node2D, hc: HealthComponent) -> void:
	var missing := hc.max_health - hc.health
	var cap := wood_cap(b)
	var left := maxi(cap - int(_spent.get(b.get_instance_id(), 0)), 1)
	var j := Job.new(Job.Type.REPAIR, b, missing / hp_per_work)
	_jobs[b.get_instance_id()] = j
	_info[j] = {"building": b, "id": b.get_instance_id(), "credit": 0.0, "applied": 0.0,
			"hp_per_wood": maxf(hp_per_wood, missing / left), "cap": cap}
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
	# EPS: kayan nokta artığı için fazladan odun harcanmasın.
	while float(info.credit) < gain - EPS and not _is_free(info.building, info.cap):
		if not ResourceManager.spend({Const.RES_WOOD: 1}):
			break
		_spent[info.id] = int(_spent.get(info.id, 0)) + 1
		info.credit = float(info.credit) + float(info.hp_per_wood)
	var heal := gain if _is_free(info.building, info.cap) else minf(gain, float(info.credit))
	info.credit = maxf(float(info.credit) - heal, 0.0)
	info.applied = float(info.applied) + heal
	hc.heal(heal)
	if heal < gain - EPS:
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
	var info: Dictionary = _info[j]
	_jobs.erase(info.id)
	_info.erase(j)
	var hc := HealthComponent.of(info.building) if _building_alive(info.building) else null
	var finished: bool = float(info.applied) >= j.work_required * hp_per_work - 0.01
	if finished or hc == null or hc.health >= hc.max_health:
		_spent.erase(info.id)
	if hc != null:
		_settle(info.building, hc)

## Parametre tipsiz: silinmiş bina güvenle false döner.
func _building_alive(b: Variant) -> bool:
	return Targeting.is_alive(b)
