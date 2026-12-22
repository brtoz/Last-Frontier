extends Node
## İş panosu: B (inşa) iş ilan eder, D (birlikler) işçileri iş alır.

signal job_posted(job: Job)

var _jobs: Array[Job] = []

func post(job: Job) -> void:
	_jobs.append(job)
	job.completed.connect(_remove)
	job.cancelled.connect(_remove)
	job_posted.emit(job)

func cancel(job: Job) -> void:
	job.cancelled.emit(job)

## İşçi yeri olan, `from` konumuna en yakın işi verir ve işçiyi ona ekler. İş yoksa null.
func claim_nearest(worker: Node, from: Vector2, types: Array = []) -> Job:
	var best := peek_best(worker, from, types)
	if best:
		best.add_worker(worker)
	return best

## Uzaklığın aciliyete karşı ağırlığı: 500 px uzaklık 0,1 aciliyet farkına denktir.
const DISTANCE_WEIGHT := 0.0002
## İşte çalışan her işçi, işi bu kadar uzakmış gibi gösterir (px): yakında boş iş varsa işçiler dağılır,
## yoksa aynı inşaatta birleşir.
const CROWD_DISTANCE := 250.0
## Aynı kaynağı (`Job.product`) getiren her işçi, o kaynağın öbür işlerinin aciliyetini bu kadar düşürür.
const PRODUCT_CROWD := 0.1

## `claim_nearest` gibi seçer ama işi almaz. Aciliyeti olmayan işlerde en yakını; aciliyeti olanlarda
## (üretim, toplama) önce stoğu en düşük kaynağın işi. Aciliyeti negatif iş (boşa çalışma) seçilmez.
func peek_best(worker: Node, from: Vector2, types: Array = []) -> Job:
	var best: Job = null
	var best_value := -INF
	var busy := _busy_products(worker)
	for job in _jobs:
		if job.is_done or not job.has_room() or job.has_worker(worker) or not is_instance_valid(job.target):
			continue
		if not types.is_empty() and not types.has(job.type):
			continue
		if not job.accepts(worker):
			continue
		var value := _value(job, worker, from, busy)
		if is_inf(value):
			continue
		if value > best_value:
			best = job
			best_value = value
	return best

## İşi doğrudan bu işçiye verir (bedeli ödenen işe girenler; `UnitManager.send_workers`). Rolü uymuyorsa, yer
## yoksa ya da iş bittiyse false. İşçinin elindeki işi bırakması çağırana aittir (`Unit.start_job`).
func assign(job: Job, worker: Node) -> bool:
	return job != null and not job.is_done and is_instance_valid(job.target) and job.accepts(worker) and job.add_worker(worker)

## İşin bu işçi için seçim puanı (`peek_best` ile aynı ölçü; işçinin kendisi kalabalık sayılmaz). Boşa çalışmaysa -INF.
## Elindeki işi başkasıyla kıyaslayan işçi bunu kullanmalıdır; ham `Job.score()` kalabalığı ve uzaklığı bilmez.
func value_of(job: Job, worker: Node, from: Vector2) -> float:
	return _value(job, worker, from, _busy_products(worker))

## Kaynak -> onu getiren (bu işçi dışındaki) işçi sayısı.
func _busy_products(worker: Node) -> Dictionary:
	var busy := {}
	for job in _jobs:
		if job.product != &"":
			busy[job.product] = int(busy.get(job.product, 0)) + job.worker_count() - int(job.has_worker(worker))
	return busy

func _value(job: Job, worker: Node, from: Vector2, busy: Dictionary) -> float:
	var sc := job.score()
	if sc < 0.0:
		return -INF
	var others := job.worker_count() - int(job.has_worker(worker))
	return sc - int(busy.get(job.product, 0)) * PRODUCT_CROWD - (from.distance_to(job.target.global_position) + others * CROWD_DISTANCE) * DISTANCE_WEIGHT

## İşçi ölürse veya işi bırakırsa çağrılır; yeri yeniden alınabilir olur. `worker` verilmezse bütün işçiler bırakır.
func release(job: Job, worker: Node = null) -> void:
	if job == null:
		return
	if worker != null:
		job.remove_worker(worker)
	else:
		job.worker = null

## İşçi alabilecek (yeri olan, bitmemiş) işler.
func open_jobs() -> Array[Job]:
	return _jobs.filter(func(j: Job) -> bool: return j.has_room() and not j.is_done)

func reset() -> void:
	_jobs.clear()

func _remove(job: Job) -> void:
	_jobs.erase(job)
