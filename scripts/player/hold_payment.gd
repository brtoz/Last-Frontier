class_name HoldPayment
extends RefCounted
## Basılı tutarak ödeme (Aşama 1b). Oyuncu bedelli bir nesnenin yanında `interact` eylemini basılı tutar:
## bedel yuvaları tek tek dolar, hepsi dolunca nesnenin `interact()` işlevi bir kez çağrılır (bedeli o öder).
## Erken bırakınca, lider yürüyünce, hedef ya da bedel değişince yuvalar geri boşalır. Stok yalnız sonda düşer;
## bu yüzden yarım ödemede kaynak kaybolmaz ve kayda girecek bir ara durum yoktur.
## Kaynak yetmiyorsa eldeki kadar yuva dolar, `is_short()` true olur ve nesne bir kez reddeder.
## Süreler `LeaderConfig` ("Ödeme"). Çizim: `CostSlots`. Botlar `Interactable.interact()` ile doğrudan öder.

var target: Interactable = null
## Yuvaların bedeli: {StringName: int}.
var cost: Dictionary = {}
## Reddedilen basışların sayısı (çizim, kısa dokunuşta da kırmızı titremeyi buradan yakalar).
var denials := 0

var _config: LeaderConfig
var _pressed := false
var _units := 0.0
var _short := false
var _denied := false

func _init(config: LeaderConfig) -> void:
	_config = config

## Basış başladı. Hedef bedelsizse (ya da kilitliyse) false: çağıran kısa dokunuş gibi etkileşir.
func begin(t: Interactable, actor: Node) -> bool:
	if t == null or not is_instance_valid(t) or not t.can_interact(actor):
		return false
	var c := t.pay_cost(actor)
	if c.is_empty():
		return false
	target = t
	cost = c
	_units = 0.0
	_pressed = true
	_denied = false
	_check_short()
	return true

## Parmak kalktı: dolan yuvalar `return_sec` içinde geri boşalır.
func release() -> void:
	_pressed = false
	_short = false

## Hemen sıfırlar (oyun duraklayınca).
func cancel() -> void:
	release()
	_units = 0.0
	target = null

## Bir adım ilerletir. `current`: oyuncunun seçili nesnesi; `standing`: lider duruyor mu.
## true: ödeme bu adımda tamamlandı.
func tick(delta: float, actor: Node, current: Interactable, standing: bool) -> bool:
	if target == null:
		return false
	if not is_instance_valid(target):
		cancel()
		return false
	if _pressed:
		var c := target.pay_cost(actor) if current == target and target.can_interact(actor) else {}
		if c.is_empty():
			release()
		elif c != cost:
			# Bedel basılıyken değişti (duvarda kazık yerine yükseltme): yenisi yeni bir basış ister.
			release()
	var total := total_units()
	if not _pressed or not standing:
		_short = false
		_units = maxf(_units - delta * total / maxf(_config.pay_return_sec, 0.01), 0.0)
		if not _pressed and _units <= 0.0:
			target = null
		return false
	_units = minf(_units + delta * total / duration(total), float(_affordable()))
	if _units >= total:
		var t := target
		cancel()
		t.interact(actor)
		return true
	_check_short()
	return false

## Oyuncu şu an bu nesnenin bedelini basılı tutarak ödüyor mu.
func is_holding(t: Node) -> bool:
	return _pressed and target != null and target == t

## `units` birimlik bedelin toplam ödeme süresi (sn).
func duration(units: int) -> float:
	return clampf(units * _config.pay_unit_sec, _config.pay_min_sec, _config.pay_max_sec)

func total_units() -> int:
	var n := 0
	for type in cost:
		n += int(cost[type])
	return n

## Parmak basılı mı (lider yürürken de true).
func is_pressed() -> bool:
	return _pressed

## Eldekiler doldu, kalan yuvalara kaynak yetmiyor.
func is_short() -> bool:
	return _short

## `t` nesnesinin `type` kaynağından şu an dolu birim sayısı. Kaynaklar sırayla dolar; yetmeyen birimler atlanır.
func filled(t: Object, type: StringName) -> int:
	if t == null or t != target:
		return 0
	var left := floori(_units + 0.0001)
	for k in cost:
		var n := mini(left, mini(int(cost[k]), ResourceManager.get_amount(k)))
		if k == type:
			return n
		left -= n
	return 0

## `t` nesnesinin ödemesi ne kadar doldu (0..1).
func progress(t: Object) -> float:
	return clampf(_units / maxf(total_units(), 1.0), 0.0, 1.0) if t != null and t == target else 0.0

func _affordable() -> int:
	var n := 0
	for type in cost:
		n += mini(int(cost[type]), ResourceManager.get_amount(type))
	return n

func _check_short() -> void:
	var can := _affordable()
	_short = can < total_units() and _units >= can
	if _short and not _denied:
		_denied = true
		denials += 1
		target.deny()
