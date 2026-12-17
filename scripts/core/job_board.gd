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
	var best: Job = null
	var best_dist := INF
	for job in _jobs:
		if job.is_claimed() or job.is_done or not is_instance_valid(job.target):
			continue
		if not types.is_empty() and not types.has(job.type):
			continue
		if not job.accepts(worker):
			continue
		var d := from.distance_to(job.target.global_position)
		if d < best_dist:
			best = job
			best_dist = d
	if best:
		best.worker = worker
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
