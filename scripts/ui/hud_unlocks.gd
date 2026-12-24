class_name HudUnlocks
extends Node
## HUD'un sonradan açılan göstergeleri (KARARLAR 94, 108): mermi, ilaç, yakıt ve hava. Kaynak, ilgili binası
## kurulunca bu kayıt için açılır ve bir daha kapanmaz. Bina kurulmadan o kaynağı isteyen iş çıkarsa da açılır, oyuncu
## görmediği bir şeye takılmasın: mermi yeni bir silaha ya da araştırmaya yetmeyecek kadar azalınca, ilaç Dr. Leyla
## katılınca, yakıt askerî kayıtlar bulununca (araç ve Jeneratör araştırması yakıt ister). İlk günler sade kalsın diye
## `from_day`'den önce gösterilmez, hava ondan bir gün sonra çıkar (`LATER_DAYS`). Moral HUD'da yoktur, yönetim
## ekranındadır. Hud'un çocuğudur, kayıt kimliği `hud`.

## Açılan göstergeler değişti (ya da `from_day` geldi).
signal changed

const WEATHER := &"weather"
const KEYS: Array[StringName] = [Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL, WEATHER]
## Kaynağı anlamlı kılan binalar.
const BUILDINGS := {&"ammo_workshop": Const.RES_AMMO, &"hospital": Const.RES_MEDICINE, &"medicine_depot": Const.RES_MEDICINE, &"generator": Const.RES_FUEL}
## Hepsi aynı sabah belirmesin: bu göstergeler `from_day`'den şu kadar gün sonra çıkabilir.
const LATER_DAYS := {WEATHER: 1}
## Kaynağı isteyen işleri başlatan hikâye bayrakları.
const FLAGS := {&"leyla_katildi": Const.RES_MEDICINE, &"askeri_kayitlari": Const.RES_FUEL, &"arac_onarildi": Const.RES_FUEL}
## Mermi bunun altına inince gösterge açılır ve uyarı renginde yazar: atölye dışındaki en pahalı mermi bedeli.
const AMMO_LOW := 15

## Göstergelerin ekrana çıkabildiği ilk gün. Öncesinde anlam kazanan gösterge o sabah belirir.
@export var from_day := 4

var _open := {}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	EventBus.resource_changed.connect(func(type: StringName, _a: int) -> void: if type == Const.RES_AMMO: _check_ammo())
	EventBus.building_completed.connect(func(_b: Node) -> void: scan())
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: scan())
	EventBus.weather_changed.connect(func(_k: StringName) -> void: scan())
	EventBus.weather_forecast_changed.connect(func(_k: StringName) -> void: scan())
	EventBus.load_completed.connect(func(_ok: bool) -> void: scan())
	EventBus.day_started.connect(func(_d: int) -> void: changed.emit())
	scan()

## Gösterge şimdi ekranda durmalı mı.
func is_shown(key: StringName) -> bool:
	return is_open(key) and DayNightManager.day >= from_day + int(LATER_DAYS.get(key, 0))

## Gösterge bu kayıtta anlam kazandı mı.
func is_open(key: StringName) -> bool:
	return _open.has(key)

func unlock(key: StringName) -> void:
	if _open.has(key):
		return
	_open[key] = true
	changed.emit()

func _check_ammo() -> void:
	if ResourceManager.get_amount(Const.RES_AMMO) < AMMO_LOW:
		unlock(Const.RES_AMMO)

## Şu anki duruma bakıp anlam kazanmış göstergeleri açar.
func scan() -> void:
	if not is_inside_tree():
		return
	if Weather.current != Weather.CLEAR or Weather.forecast != Weather.CLEAR:
		unlock(WEATHER)
	_check_ammo()
	for flag: StringName in FLAGS:
		if StoryState.has_flag(flag):
			unlock(FLAGS[flag])
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		var data: BuildingData = (b as Building).data if b is Building else null
		if data != null and BUILDINGS.has(data.id):
			unlock(BUILDINGS[data.id])

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "hud"

func get_save_data() -> Dictionary:
	return {"open": _open.keys().map(func(k: StringName) -> String: return String(k))}

func load_save_data(data: Dictionary) -> void:
	_open.clear()
	for k: Variant in data.get("open", []):
		if KEYS.has(StringName(str(k))):
			_open[StringName(str(k))] = true
	changed.emit()

## 1.2.0 ve öncesinin kaydında bu bilgi yok: o oyunda bütün göstergeler zaten görünüyordu.
func on_missing_from_save() -> void:
	for k in KEYS:
		unlock(k)
