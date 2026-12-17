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

## "6 odun, 2 metal" biçiminde maliyet metni.
static func format_cost(c: Dictionary) -> String:
	var parts: PackedStringArray = []
	for type in c:
		parts.append("%d %s" % [int(c[type]), RESOURCE_NAMES.get(StringName(type), String(type))])
	return ", ".join(parts)

## Şu anki kaynaklara göre eksik miktarlar; hepsi yeterliyse boş sözlük.
func missing_resources() -> Dictionary:
	var out := {}
	for type in cost:
		var lack := int(cost[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out
