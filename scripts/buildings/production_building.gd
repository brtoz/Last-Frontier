class_name ProductionBuilding
extends Building
## Üretim binası (Gıda Üretim Alanı, Mühimmat Atölyesi). Tamamlanınca `data.worker_slots` adet
## Job.Type.PRODUCE işi ilan eder (bitmez). İşçilerin yaptığı iş birikir; `data.work_per_batch`
## dolunca `data.batch_input` harcanır ve `data.produce_amount` kadar `data.produce_type` eklenir.
## Depo doluysa veya girdi yoksa iş birikmez (üretim durur). Gece işçiler işi bırakır.
## Yuvalar: "WorkPoints" altındaki Marker2D'ler (yoksa binanın kendisi).
## Hız (N): çalışma × seviye üretim çarpanı × `TechManager.modifier("production_speed")`
## (A2: `data.generator_boost` ise çalışan Jeneratör çarpanı da).

const GROUP := &"production_buildings"

enum Status { IDLE, WORKING, FULL, NO_INPUT }

signal produced(building: ProductionBuilding, type: StringName, amount: int)

## D/J işçileri PRODUCE almıyorken test için: sahipsiz işler gündüz kendiliğinden ilerler.
var debug_auto_produce := false
## Otomatik üretimde yuva başına saniyedeki iş.
var debug_produce_speed := 1.0

## Bu binanın ilan ettiği PRODUCE işleri.
var jobs: Array[Job] = []
## Biriken iş (0..work_per_batch).
var stored_work := 0.0
## Bu binanın toplam ürettiği (kaydedilmez, bilgi amaçlı).
var produced_total := 0

var _last_work := {}

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	_post_jobs()

## Üretim hızı çarpanı (seviye × teknoloji × çalışan Jeneratör; Jeneratör yalnız `generator_boost` binalarda).
func production_multiplier() -> float:
	var gen := Generator.workshop_mult(get_tree()) if data != null and data.generator_boost and is_inside_tree() else 1.0
	return level_mult(&"production_mult") * TechManager.modifier(&"production_speed") * gen

func _exit_tree() -> void:
	for j in jobs:
		if j.progressed.is_connected(_on_job_progressed):
			j.progressed.disconnect(_on_job_progressed)
		if not j.is_done:
			JobBoard.cancel(j)
	jobs.clear()
	_last_work.clear()

func _process(delta: float) -> void:
	if not debug_auto_produce or DayNightManager.is_night():
		return
	for j in jobs:
		if not j.is_claimed():
			j.add_work(delta * debug_produce_speed)

func _post_jobs() -> void:
	if data == null or not data.is_producer():
		return
	var points: Array[Node2D] = []
	var wp := get_node_or_null("WorkPoints")
	if wp:
		for c in wp.get_children():
			if c is Node2D:
				points.append(c)
	for i in maxi(data.worker_slots, 0):
		var target: Node2D = points[i % points.size()] if not points.is_empty() else self
		var j := Job.new(Job.Type.PRODUCE, target, INF)
		jobs.append(j)
		_last_work[j] = 0.0
		j.urgency = need_score
		j.progressed.connect(_on_job_progressed)
		JobBoard.post(j)

## Sınırsız depolu üründe "dolu" sayılan stok (aciliyet hesabı için).
const NEED_REFERENCE := 100.0

## Bu binada çalışmanın aciliyeti: ürünün stoğu (bekleyen dahil) ne kadar düşükse o kadar yüksek (0..1).
## Üretemiyorsa (depo dolu, girdi yok) -1: işçi burada boşa beklemez, başka işe gider.
func need_score() -> float:
	if data == null or not can_produce():
		return -1.0
	var cap := ResourceManager.get_capacity(data.produce_type)
	var ref := float(cap) if cap > 0 else NEED_REFERENCE
	var stock := float(ResourceManager.get_amount(data.produce_type) + pending_amount())
	return 1.0 - clampf(stock / ref, 0.0, 1.0)

## Stoğa henüz geçmemiş ürün (atölyelerde gün doğumunu bekleyen miktar).
func pending_amount() -> int:
	return 0

func _on_job_progressed(j: Job, _ratio: float) -> void:
	var delta: float = j.work_done - float(_last_work.get(j, 0.0))
	_last_work[j] = j.work_done
	add_production_work(delta)

## Çalışmayı üretime çevirir. Üretim duruyorsa (depo dolu / girdi yok) iş birikmez.
func add_production_work(amount: float) -> void:
	if amount <= 0.0 or data == null or not data.is_producer():
		return
	if not can_produce():
		return
	stored_work = minf(stored_work + amount * production_multiplier(), data.work_per_batch)
	if stored_work >= data.work_per_batch and can_produce():
		ResourceManager.spend(data.batch_input)
		stored_work = 0.0
		_on_batch_done(data.produce_amount)

## Parti bitti: ürün stoğa girer. Alt sınıf değiştirebilir (A2 atölyeleri gün doğumunda teslim eder).
func _on_batch_done(amount: int) -> void:
	ResourceManager.add(data.produce_type, amount)
	produced_total += amount
	produced.emit(self, data.produce_type, amount)

func can_produce() -> bool:
	return ResourceManager.free_space(data.produce_type) != 0 and ResourceManager.can_afford(data.batch_input)

## Arayüz (K) için: üretim durumu.
func get_status() -> Status:
	if ResourceManager.free_space(data.produce_type) == 0:
		return Status.FULL
	if not ResourceManager.can_afford(data.batch_input):
		return Status.NO_INPUT
	return Status.WORKING if active_workers() > 0 else Status.IDLE

## Şu an işi alıp çalışan işçi sayısı (otomatik üretim sayılmaz).
func active_workers() -> int:
	var n := 0
	for j in jobs:
		if j.is_claimed():
			n += 1
	return n

## Sonraki partiye ilerleme (0..1).
func batch_ratio() -> float:
	return 0.0 if data == null else clampf(stored_work / data.work_per_batch, 0.0, 1.0)

## Sahnedeki tüm üretim binaları.
static func all(tree: SceneTree) -> Array[ProductionBuilding]:
	var out: Array[ProductionBuilding] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is ProductionBuilding and not n.is_queued_for_deletion():
			out.append(n)
	return out

# --- Kayıt (BuildSite verisinin "building" alanında) ---
func get_state_data() -> Dictionary:
	return {"stored_work": stored_work}

func apply_state_data(d: Dictionary) -> void:
	stored_work = clampf(float(d.get("stored_work", 0.0)), 0.0, data.work_per_batch if data else 0.0)
