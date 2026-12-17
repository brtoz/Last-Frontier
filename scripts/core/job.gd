class_name Job
extends RefCounted
## İşçilerin yapacağı bir iş (inşaat, onarım, toplama). B işi oluşturur, D'nin işçileri yapar.

signal progressed(job: Job, ratio: float)
signal completed(job: Job)
signal cancelled(job: Job)

enum Type { BUILD, REPAIR, GATHER }

var type: Type
## İşin yapılacağı düğüm; işçi buraya yürür.
var target: Node2D
## Tamamlanması için gereken toplam iş (işçi saniyesi).
var work_required := 1.0
var work_done := 0.0
var worker: Node = null
var is_done := false

func _init(p_type: Type, p_target: Node2D, p_work_required: float) -> void:
	type = p_type
	target = p_target
	work_required = maxf(p_work_required, 0.01)

func is_claimed() -> bool:
	return worker != null and is_instance_valid(worker)

## İşçi her karede çağırır. İş bittiğinde true döner.
func add_work(amount: float) -> bool:
	if is_done:
		return true
	work_done = minf(work_done + amount, work_required)
	progressed.emit(self, work_done / work_required)
	if work_done >= work_required:
		is_done = true
		completed.emit(self)
	return is_done

func ratio() -> float:
	return work_done / work_required
