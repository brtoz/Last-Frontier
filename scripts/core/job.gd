class_name Job
extends RefCounted
## İşçilerin yapacağı bir iş (inşaat, onarım, toplama). B işi oluşturur, D'nin işçileri yapar.

signal progressed(job: Job, ratio: float)
signal completed(job: Job)
signal cancelled(job: Job)

## BUILD: inşaat. REPAIR: onarım. GATHER: toplama. CLEAR: bölge engeli (enkaz, köprü).
## PRODUCE: üretim binasında çalışma; bitmez (work_required = INF), bina add_work'ü üretime çevirir.
enum Type { BUILD, REPAIR, GATHER, CLEAR, PRODUCE, RESEARCH }

var type: Type
## İşin yapılacağı düğüm; işçi buraya yürür.
var target: Node2D
## Tamamlanması için gereken toplam iş (işçi saniyesi).
var work_required := 1.0
var work_done := 0.0
var worker: Node = null
## Boş değilse yalnızca bu roldeki birlik işi alabilir (ör. gelişmiş binalar için Const.ROLE_ENGINEER).
var required_role: StringName = &""
var is_done := false
## İsteğe bağlı aciliyet ölçer (PRODUCE: ürünün stoğu ne kadar düşükse o kadar yüksek, 0..1; üretemiyorsa < 0).
## Boşsa aciliyet 0'dır ve işler yalnız uzaklığa göre seçilir.
var urgency: Callable = Callable()

func _init(p_type: Type, p_target: Node2D, p_work_required: float) -> void:
	type = p_type
	target = p_target
	work_required = maxf(p_work_required, 0.01)

## Bu işçi bu işi alabilir mi (rol şartı).
func accepts(p_worker: Node) -> bool:
	return required_role == &"" or (p_worker != null and p_worker.get("role") == required_role)

## İşin aciliyeti. Negatifse iş şu an boşa çalışmadır (depo dolu, girdi yok): kimse almaz.
func score() -> float:
	return float(urgency.call()) if urgency.is_valid() else 0.0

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
	return 0.0 if is_inf(work_required) else work_done / work_required
