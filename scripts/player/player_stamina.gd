class_name PlayerStamina
extends Node
## Oyuncunun dayanıklılığı (GDD 5.3, KARARLAR 59). Oyuncu sahnesinde "Stamina" adlı çocuk.
## Koşarken azalır, yürürken ya da dururken dolar; sıfıra inince `exhaust_cooldown` saniye koşulamaz.
## Üst sınır: `base_max` + `Equipment.bonus(&"stamina_max")` (Sağlam Botlar).
## Değer değişince `EventBus.player_stamina_changed(value, max)` yayılır.

const NODE_NAME := "Stamina"

## Ekipmansız üst sınır.
@export var base_max := 100.0
## Koşarken saniyede azalma.
@export var drain_per_sec := 20.0
## Yürürken ya da dururken saniyede dolma.
@export var regen_per_sec := 12.0
## Sıfıra inince koşulamayan süre (sn).
@export var exhaust_cooldown := 2.0

var value := 100.0
## Tükenme sonrası kalan bekleme (sn).
var cooldown_left := 0.0
var _last_max := -1.0
var _last_emitted := -1.0

static func of(node: Node) -> PlayerStamina:
	return node.get_node_or_null(NODE_NAME) as PlayerStamina if node != null else null

func _ready() -> void:
	value = max_value()
	_last_max = value
	EventBus.equipment_found.connect(func(_id: StringName) -> void: _sync_max())
	_emit(true)

## Şu anki üst sınır.
func max_value() -> float:
	return maxf(base_max + Equipment.bonus(&"stamina_max"), 1.0)

## Koşmaya izin var mı (bekleme bitti ve dayanıklılık kaldı).
func can_run() -> bool:
	return cooldown_left <= 0.0 and value > 0.0

func is_exhausted() -> bool:
	return cooldown_left > 0.0

func ratio() -> float:
	return clampf(value / max_value(), 0.0, 1.0)

## Bir adım ilerletir. `wants_run`: oyuncu koşmak istiyor ve hareket ediyor.
## Gerçekten koşuyorsa true döner.
func tick(delta: float, wants_run: bool) -> bool:
	_sync_max()
	var m := max_value()
	var running := wants_run and can_run()
	if cooldown_left > 0.0:
		cooldown_left = maxf(cooldown_left - delta, 0.0)
	if running:
		value -= drain_per_sec * delta
		if value <= 0.0:
			value = 0.0
			cooldown_left = exhaust_cooldown
	else:
		value = minf(value + regen_per_sec * delta, m)
	_emit()
	return running

## Ekipman üst sınırı değiştirdiyse değeri uyarlar (doluyken dolu kalır).
func _sync_max() -> void:
	var m := max_value()
	if is_equal_approx(m, _last_max):
		return
	if value >= _last_max - 0.001:
		value = m
	value = minf(value, m)
	_last_max = m
	_emit(true)

func refill() -> void:
	value = max_value()
	cooldown_left = 0.0
	_emit(true)

func _emit(force := false) -> void:
	# Her karede değil: yarım birimlik değişimde ya da sınıra varınca yayılır.
	var m := max_value()
	if not force:
		if is_equal_approx(value, _last_emitted):
			return
		var at_bound := value <= 0.0 or value >= m
		if absf(value - _last_emitted) < 0.5 and not at_bound:
			return
	_last_emitted = value
	EventBus.player_stamina_changed.emit(value, m)
