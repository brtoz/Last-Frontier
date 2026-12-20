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

## Sahipsiz, `from` konumuna en yakın işi verir ve işçiye atar. İş yoksa null.
func claim_nearest(worker: Node, from: Vector2, types: Array = []) -> Job:
	var best := peek_best(worker, from, types)
	if best:
		best.worker = worker
	return best

## Uzaklığın aciliyete karşı ağırlığı: 500 px uzaklık 0,1 aciliyet farkına denktir.
const DISTANCE_WEIGHT := 0.0002

## `claim_nearest` gibi seçer ama işi almaz. Aciliyeti olmayan işlerde en yakını; aciliyeti olanlarda
## (üretim) önce stoğu en düşük ürünün işi. Aciliyeti negatif iş (boşa çalışma) seçilmez.
func peek_best(worker: Node, from: Vector2, types: Array = []) -> Job:
	var best: Job = null
	var best_value := -INF
	for job in _jobs:
		if job.is_claimed() or job.is_done or not is_instance_valid(job.target):
			continue
		if not types.is_empty() and not types.has(job.type):
			continue
		if not job.accepts(worker):
			continue
		var sc := job.score()
		if sc < 0.0:
			continue
		var value := sc - from.distance_to(job.target.global_position) * DISTANCE_WEIGHT
		if value > best_value:
			best = job
			best_value = value
	return best

## İşçi ölürse veya işi bırakırsa çağrılır; iş yeniden alınabilir olur.
func release(job: Job) -> void:
	if job:
		job.worker = null

func open_jobs() -> Array[Job]:
	return _jobs.filter(func(j: Job) -> bool: return not j.is_claimed() and not j.is_done)

func reset() -> void:
	_jobs.clear()

func _remove(job: Job) -> void:
	_jobs.erase(job)
