class_name Workshop
extends ProductionBuilding
## Odun ve Metal Atölyesi (Aşama 9, A2, GDD 8.2). Çiftlik üretim modeli (ProductionBuilding): işçi gündüz
## PRODUCE işinde çalışır, iş `production_multiplier()` (seviye × `production_speed` × Jeneratör) ile birikir.
## Fark: biten partiler hemen stoğa girmez, `pending` olarak bekler ve **her gün doğumunda** stoğa geçer.
## Depo doluysa sığmayan kısım bekler; bekleyen `data.produce_amount × max_pending_batches`'i aşarsa
## çalışma birikmez (FULL). Kayıt: biriken iş, bekleyen ürün ve son teslim günü.

## En çok bu kadar partilik ürün bekler (depo doluyken üretim durur).
@export var max_pending_batches := 12

## Gün doğumunda teslim edilecek ürün.
var pending := 0
## En son teslim yapılan gün (kayıt yüklemesinde day_started yeniden yayılır; aynı gün iki kez teslim yok).
var last_delivery_day := 0

func _ready() -> void:
	last_delivery_day = DayNightManager.day
	super._ready()
	EventBus.day_started.connect(_on_day_started)

func _on_batch_done(amount: int) -> void:
	pending += amount

func pending_amount() -> int:
	return pending

func can_produce() -> bool:
	return data != null and pending < data.produce_amount * maxi(max_pending_batches, 1) \
		and ResourceManager.can_afford(data.batch_input)

func get_status() -> Status:
	if data != null and pending >= data.produce_amount * maxi(max_pending_batches, 1):
		return Status.FULL
	return super.get_status()

func _on_day_started(day: int) -> void:
	deliver(day)

## Bekleyen ürünü stoğa koyar (gün başına bir kez). Teslim edilen miktarı döner.
func deliver(day: int) -> int:
	if day <= last_delivery_day or data == null:
		return 0
	last_delivery_day = day
	if pending <= 0:
		return 0
	var space := ResourceManager.free_space(data.produce_type)
	var n := pending if space < 0 else mini(pending, space)
	if n <= 0:
		return 0
	ResourceManager.add(data.produce_type, n)
	pending -= n
	produced_total += n
	produced.emit(self, data.produce_type, n)
	return n

func get_state_data() -> Dictionary:
	var d := super.get_state_data()
	d["pending"] = pending
	d["last_delivery_day"] = last_delivery_day
	return d

func apply_state_data(d: Dictionary) -> void:
	super.apply_state_data(d)
	pending = maxi(int(d.get("pending", 0)), 0)
	last_delivery_day = int(d.get("last_delivery_day", last_delivery_day))
