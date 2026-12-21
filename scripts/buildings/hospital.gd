class_name Hospital
extends Building
## Hastane (GDD 6.3, 8.2). Gelişmiş bina: Mühendislik Atölyesi gerektirir, mühendis kurar.
## Doktorlar (J) "DoctorPoint"te çalışır; yaralılar "BedPoint"te tedavi edilir.
## Liste: Hospital.all(get_tree()). Grup: "hospitals".
## İlaç üretimi (N): `medicine_research` araştırması tamamlanınca `medicine_slots` adet PRODUCE işi
## ilan edilir; biriken iş `work_per_batch`'e ulaşınca `batch_input` harcanır, `medicine_per_batch`
## ilaç eklenir. Hız `TechManager.modifier("production_speed")` ile çarpılır.

const GROUP := &"hospitals"

@export_group("İlaç üretimi (N)")
## Üretimi açan araştırma (ResearchData.id).
@export var medicine_research: StringName = &"ilac_uretimi"
## Aynı anda üretimde çalışabilecek işçi sayısı.
@export var medicine_slots := 1
## Bir parti için gereken iş (işçi saniyesi).
@export var work_per_batch := 12.0
## Parti başına üretilen ilaç.
@export var medicine_per_batch := 1
## Parti başına harcanan girdi.
@export var batch_input: Dictionary = {Const.RES_FOOD: 1}

## İlaç üretimi PRODUCE işleri (araştırma tamamlanmadan boş).
var production_jobs: Array[Job] = []
## Sonraki partiye biriken iş.
var stored_work := 0.0
var _last_work := {}

@onready var doctor_point: Marker2D = $DoctorPoint
@onready var bed_point: Marker2D = $BedPoint

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	EventBus.research_completed.connect(_on_research_completed)
	_refresh_production()

func _exit_tree() -> void:
	for j in production_jobs:
		if j.progressed.is_connected(_on_production_progressed):
			j.progressed.disconnect(_on_production_progressed)
		if not j.is_done:
			JobBoard.cancel(j)
	production_jobs.clear()
	_last_work.clear()

# --- İlaç üretimi ---
func is_medicine_unlocked() -> bool:
	return medicine_research == &"" or ResearchManager.is_research_done(get_tree(), medicine_research)

func _on_research_completed(_id: StringName) -> void:
	_refresh_production()

func _refresh_production() -> void:
	if not production_jobs.is_empty() or not is_inside_tree() or not is_medicine_unlocked():
		return
	for i in maxi(medicine_slots, 0):
		var j := Job.new(Job.Type.PRODUCE, bed_point if bed_point else self, INF)
		production_jobs.append(j)
		_last_work[j] = 0.0
		j.product = Const.RES_MEDICINE
		j.urgency = medicine_need_score
		j.progressed.connect(_on_production_progressed)
		JobBoard.post(j)

## İlaç üretmenin aciliyeti (üretim binaları ve toplama ile aynı ölçek); üretilemiyorsa -1.
func medicine_need_score() -> float:
	return ResourceManager.need_ratio(Const.RES_MEDICINE) if can_produce_medicine() else -1.0

func _on_production_progressed(j: Job, _ratio: float) -> void:
	var delta: float = j.work_done - float(_last_work.get(j, 0.0))
	_last_work[j] = j.work_done
	add_medicine_work(delta)

## Çalışmayı ilaca çevirir. Depo doluysa veya girdi yoksa iş birikmez.
func add_medicine_work(amount: float) -> void:
	if amount <= 0.0 or not can_produce_medicine():
		return
	stored_work = minf(stored_work + amount * TechManager.modifier(&"production_speed"), work_per_batch)
	if stored_work >= work_per_batch:
		ResourceManager.spend(batch_input)
		ResourceManager.add(Const.RES_MEDICINE, medicine_per_batch)
		stored_work = 0.0

func can_produce_medicine() -> bool:
	return is_medicine_unlocked() and ResourceManager.free_space(Const.RES_MEDICINE) != 0 \
			and ResourceManager.can_afford(batch_input)

# --- Kayıt (BuildSite verisinin "building" alanında) ---
func get_state_data() -> Dictionary:
	return {"stored_work": stored_work}

func apply_state_data(d: Dictionary) -> void:
	stored_work = clampf(float(d.get("stored_work", 0.0)), 0.0, work_per_batch)

## Doktorun çalışacağı konum (y = 0 zemin).
func get_doctor_position() -> Vector2:
	return doctor_point.global_position

## Yaralının tedavi edileceği konum (y = 0 zemin).
func get_bed_position() -> Vector2:
	return bed_point.global_position

## Hastanenin aynı anda çalıştırabileceği doktor sayısı (data.worker_slots).
func doctor_slots() -> int:
	return data.worker_slots if data else 1

## Sahnedeki tüm (yıkılmamış) hastaneler.
static func all(tree: SceneTree) -> Array[Hospital]:
	var out: Array[Hospital] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is Hospital and not n.is_queued_for_deletion():
			out.append(n)
	return out
