class_name HudUnlocks
extends Node
## HUD'un sonradan açılan göstergeleri (KARARLAR 94, 108): mermi, ilaç, yakıt ve hava. Kaynak, ilgili binası
## kurulunca bu kayıt için açılır ve bir daha kapanmaz. Bina kurulmadan o kaynağı isteyen iş çıkarsa da açılır, oyuncu
## görmediği bir şeye takılmasın: mermi yeni bir silaha ya da araştırmaya yetmeyecek kadar azalınca, ilaç yerleşime
## bir doktor katılınca (KARARLAR 121: ilacı o harcar), yakıt askerî kayıtlar bulununca (araç ve Jeneratör araştırması
## yakıt ister). İlk günler sade kalsın diye
## `from_day`'den önce gösterilmez, hava ondan bir gün sonra çıkar (`LATER_DAYS`). Moral HUD'da yoktur, yönetim
## ekranındadır. Hud'un çocuğudur, kayıt kimliği `hud`.

## Açılan göstergeler değişti (ya da `from_day` geldi).
signal changed
## Gösterge ilk kez ekrana çıkabilir oldu; `Hud` onu bir süre gösterir. Kayıttan açık gelen gösterge için yayılmaz.
signal appeared(key: StringName)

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
## Ekrana çıkabildiği daha önce görülen göstergeler.
var _seen := {}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	EventBus.resource_changed.connect(func(type: StringName, _a: int) -> void: if type == Const.RES_AMMO: _check_ammo())
	EventBus.building_completed.connect(func(_b: Node) -> void: scan())
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: scan())
	EventBus.weather_changed.connect(func(_k: StringName) -> void: scan())
	EventBus.weather_forecast_changed.connect(func(_k: StringName) -> void: scan())
	# Kurtarma, işe alma, rol değişimi ve yükleme hep bu sinyali yayar; yalnız yerleşimin canlı üyeleri sayılır.
	EventBus.population_changed.connect(_check_doctor)
	EventBus.load_completed.connect(func(_ok: bool) -> void:
		_note_shown(false)
		scan())
	EventBus.day_started.connect(func(_d: int) -> void:
		changed.emit()
		_note_shown(true))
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
	_note_shown(not SaveManager.is_loading())

## Ekrana yeni çıkabilen göstergeleri not eder; `announce` ise duyurur.
func _note_shown(announce: bool) -> void:
	for key in KEYS:
		if is_shown(key) and not _seen.has(key):
			_seen[key] = true
			if announce:
				appeared.emit(key)

## Yükleme sürerken bakılmaz: önceki oyunun birlikleri sayılmasın, `load_completed` yeniden tarar.
func _check_doctor(counts: Dictionary) -> void:
	if not SaveManager.is_loading() and int(counts.get(Const.ROLE_DOCTOR, 0)) > 0:
		unlock(Const.RES_MEDICINE)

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
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um != null:
		_check_doctor(um.get_counts())

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "hud"

func get_save_data() -> Dictionary:
	return {"open": _open.keys().map(func(k: StringName) -> String: return String(k))}

func load_save_data(data: Dictionary) -> void:
	_open.clear()
	_seen.clear()
	for k: Variant in data.get("open", []):
		if KEYS.has(StringName(str(k))):
			_open[StringName(str(k))] = true
	changed.emit()

## 1.2.0 ve öncesinin kaydında bu bilgi yok: o oyunda bütün göstergeler zaten görünüyordu.
func on_missing_from_save() -> void:
	for k in KEYS:
		unlock(k)
