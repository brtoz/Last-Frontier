class_name Job
extends RefCounted
## İşçilerin yapacağı bir iş (inşaat, onarım, toplama). B işi oluşturur, D'nin işçileri yapar.

signal progressed(job: Job, ratio: float)
signal completed(job: Job)
signal cancelled(job: Job)

## BUILD: inşaat. REPAIR: onarım. GATHER: toplama. CLEAR: bölge engeli (enkaz, köprü).
## PRODUCE: üretim binasında çalışma; bitmez (work_required = INF), bina add_work'ü üretime çevirir.
enum Type { BUILD, REPAIR, GATHER, CLEAR, PRODUCE, RESEARCH }

## Aynı işte çalışanların arası (px).
const SLOT_SPACING := 16.0

var type: Type
## İşin yapılacağı düğüm; işçi buraya yürür.
var target: Node2D
## Tamamlanması için gereken toplam iş (işçi saniyesi).
var work_required := 1.0
var work_done := 0.0
## Aynı anda bu işte çalışabilecek işçi sayısı (inşaat: `BuildingData.max_builders`; öbür işler 1).
var max_workers := 1
## Bu işi almış işçiler, alma sırasıyla. Tipsiz: silinmiş işçi tipli diziden okunamaz. `add_worker` / `remove_worker` kullan.
var workers: Array = []
## İlk işçi (yoksa null). Yazmak listeyi tek işçiye (null: boşa) çevirir.
var worker: Node:
	get:
		_prune_workers()
		return workers[0] if not workers.is_empty() else null
	set(value):
		workers = [value] if value != null else []
## Boş değilse yalnızca bu roldeki birlik işi alabilir (ör. gelişmiş binalar için Const.ROLE_ENGINEER).
var required_role: StringName = &""
## Uzaktaki ödenmiş iş: alan işçi, daha öncelikli bir iş çıksa da gece olana kadar bırakmaz (yolu boşa gitmesin).
var keep_worker := false
var is_done := false
## PRODUCE ve GATHER: işin getirdiği kaynak (boş olabilir). İşçiler aynı kaynağa yığılmasın diye JobBoard bakar.
var product: StringName = &""
## İsteğe bağlı aciliyet ölçer (PRODUCE, GATHER: ürünün stoğu ne kadar düşükse o kadar yüksek, 0..1; üretemiyorsa < 0).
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

## İşi alan en az bir işçi var mı.
func is_claimed() -> bool:
	return worker_count() > 0

func worker_count() -> int:
	_prune_workers()
	return workers.size()

## Bir işçi daha alınabilir mi.
func has_room() -> bool:
	return worker_count() < max_workers

func has_worker(w: Node) -> bool:
	return w != null and workers.has(w)

## İşçiyi işe ekler. Yer yoksa ya da zaten bu işteyse false.
func add_worker(w: Node) -> bool:
	if w == null or has_worker(w) or not has_room():
		return false
	workers.append(w)
	return true

func remove_worker(w: Node) -> void:
	workers.erase(w)

## Aynı işteki işçilerin üst üste binmemesi için hedefe göre yatay kayma: ilk işçi hedefte, sonrakiler iki yanında.
func slot_offset(w: Node) -> float:
	var i := workers.find(w)
	if i <= 0:
		return 0.0
	return ceilf(i * 0.5) * SLOT_SPACING * (1.0 if i % 2 == 1 else -1.0)

func _prune_workers() -> void:
	for i in range(workers.size() - 1, -1, -1):
		if not is_instance_valid(workers[i]):
			workers.remove_at(i)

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
