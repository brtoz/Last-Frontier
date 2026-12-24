class_name BuildingLevel
extends Resource
## Bir binanın 2. ve sonraki seviyesinin verisi (GDD 8.3). `BuildingData.levels[i]` = seviye i + 2.
## Çarpanlar 1. seviyeye göredir (birikmez): 2. seviye can ×1.5, 3. seviye can ×2.0 gibi.
## Değerler tahmindir (GDD 21).

## Yükseltme maliyeti: {Const.RES_WOOD: 10, Const.RES_METAL: 4}
@export var cost: Dictionary = {}
## Yükseltme işi (işçi saniyesi; BUILD işi).
@export var work_required := 10.0
## Boş değilse bu araştırma tamamlanmadan bu seviyeye geçilemez (ResearchData.id).
@export var required_research: StringName = &""

@export_group("Etkiler (1. seviyeye göre)")
## Azami can çarpanı.
@export var health_mult := 1.0
## Üretim hızı çarpanı (üretim binaları).
@export var production_mult := 1.0
## Depo kapasitesi çarpanı (bu deponun eklediği kapasite).
@export var capacity_mult := 1.0
## Kule menzil çarpanı (kuledeki askerlerin atış menzili).
@export var range_mult := 1.0
## Bina etkisi çarpanı (Kışla ve Mühimmat Atölyesi hasar bonusu, Tamir İstasyonu hızı, Jeneratör bonusu, Karargâh).
@export var effect_mult := 1.0

## 1. seviyeye göre etkiler: "can ×1.5, kapasite ×2" (1.0 olanlar yazılmaz); etki yoksa "".
func effect_text() -> String:
	var parts: PackedStringArray = []
	for e in [["can", health_mult], ["üretim", production_mult], ["kapasite", capacity_mult], ["menzil", range_mult]]:  # i18n
		if not is_equal_approx(float(e[1]), 1.0):
			parts.append("%s ×%s" % [UiStyle.tx(e[0]), str(snappedf(float(e[1]), 0.01))])
	return ", ".join(parts)
