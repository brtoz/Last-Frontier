class_name BuildingData
extends Resource
## Bir binanın denge verisi (GDD 8, 21: değerler tahmindir). Dosyalar: data/buildings/*.tres

## Görünen kaynak adları (prompt metinleri için).
const RESOURCE_NAMES := {
	Const.RES_WOOD: "odun",
	Const.RES_METAL: "metal",
	Const.RES_FOOD: "yiyecek",
	Const.RES_AMMO: "mühimmat",
	Const.RES_MEDICINE: "ilaç",
	Const.RES_FUEL: "yakıt",
}

## Kayıtta kullanılan sabit kimlik (ör. "wall").
@export var id := ""
@export var display_name := ""
## Maliyet: {Const.RES_WOOD: 6, Const.RES_METAL: 2}
@export var cost: Dictionary = {}
## Tamamlanması için gereken iş (işçi saniyesi).
@export var work_required := 10.0
@export var max_health := 100.0
## Tamamlanınca oluşturulacak sahne (kökü Building olmalı).
@export var scene: PackedScene

@export_group("Ön şart")
## Bu bina yalnızca bu bina (tamamlanmış hâlde) varken inşa edilebilir (GDD 6.4: gelişmiş binalar).
@export var prerequisite: BuildingData
## Boş değilse inşa işini yalnızca bu roldeki birlik alır (Job.required_role), ör. &"engineer".
@export var builder_role: StringName = &""

@export_group("Üretim")
## Üretilen kaynak; boşsa üretim binası değildir.
@export var produce_type: StringName = &""
## Bir partide üretilen miktar.
@export var produce_amount := 1
## Bir parti için gereken iş (işçi saniyesi).
@export var work_per_batch := 10.0
## Parti başına harcanan girdi, ör. {&"metal": 1}. Yoksa üretim durur.
@export var batch_input: Dictionary = {}
## Aynı anda çalışabilecek işçi sayısı (PRODUCE işi yuvası).
@export var worker_slots := 2

## "6 odun, 2 metal" biçiminde maliyet metni.
static func format_cost(c: Dictionary) -> String:
	var parts: PackedStringArray = []
	for type in c:
		parts.append("%d %s" % [int(c[type]), RESOURCE_NAMES.get(StringName(type), String(type))])
	return ", ".join(parts)

func is_advanced() -> bool:
	return prerequisite != null or builder_role != &""

func is_producer() -> bool:
	return produce_type != &""

## Ön şart sağlanıyor mu (ön şart binası sahnede tamamlanmış hâlde var mı).
func prerequisite_met(tree: SceneTree) -> bool:
	return prerequisite == null or Building.exists(tree, prerequisite.id)

## Şu anki kaynaklara göre eksik miktarlar; hepsi yeterliyse boş sözlük.
func missing_resources() -> Dictionary:
	var out := {}
	for type in cost:
		var lack := int(cost[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out
