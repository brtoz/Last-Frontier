class_name BuildingData
extends Resource
## Bir binanın denge verisi (GDD 8, 21: değerler tahmindir). Dosyalar: data/buildings/*.tres

## Görünen kaynak adları (prompt metinleri için).
const RESOURCE_NAMES := {
	Const.RES_WOOD: "odun",  # i18n
	Const.RES_METAL: "metal",  # i18n
	Const.RES_FOOD: "yiyecek",  # i18n
	Const.RES_AMMO: "mühimmat",  # i18n
	Const.RES_MEDICINE: "ilaç",  # i18n
	Const.RES_FUEL: "yakıt",  # i18n
}

## Kayıtta kullanılan sabit kimlik (ör. "wall").
@export var id := ""
@export var display_name := ""
## Maliyet: {Const.RES_WOOD: 6, Const.RES_METAL: 2}
@export var cost: Dictionary = {}
## Tamamlanması için gereken iş (işçi saniyesi).
@export var work_required := 10.0
## Aynı inşaatta (ve geliştirmede) birlikte çalışabilecek en çok işçi.
@export var max_builders := 3
@export var max_health := 100.0
## Tamamlanınca oluşturulacak sahne (kökü Building olmalı).
@export var scene: PackedScene

## Azami canın okunacağı teknoloji anahtarı (TechManager): duvarlar `wall_health`, diğerleri `building_health`.
@export var health_modifier_key: StringName = &"building_health"

@export_group("Ön şart")
## Bu bina yalnızca bu bina (tamamlanmış hâlde) varken inşa edilebilir (GDD 6.4: gelişmiş binalar).
@export var prerequisite: BuildingData
## Boş değilse inşa işini yalnızca bu roldeki birlik alır (Job.required_role), ör. &"engineer".
@export var builder_role: StringName = &""

## Boş değilse bu araştırma tamamlanmadan inşa edilemez (ResearchData.id).
@export var required_research: StringName = &""

@export_group("Seviyeler (GDD 8.3)")
## 2., 3. ... seviyeler (boş: geliştirilemez). levels[0] = 2. seviye.
@export var levels: Array[BuildingLevel] = []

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
## Jeneratör çalışırken bu binanın üretimi hızlanır (atölyeler, A2; `Generator.workshop_mult`).
@export var generator_boost := false

@export_group("Bina etkisi (Aşama 9, A2)")
## Binaya özgü etki (1. seviye; seviyede `BuildingLevel.effect_mult` ile çarpılır):
## Kışla ve Mühimmat Atölyesi asker hasarı bonusu (0.10 = +%10), Tamir İstasyonu bina başına saniyede onarım (can),
## Jeneratör atölye hız bonusu (0.15 = +%15).
@export var effect_value := 0.0
## Etki alanı (px, binanın konumundan; 0: sınırsız). Tamir İstasyonu.
@export var effect_radius := 0.0
## Günlük bakım, gün doğumunda harcanır (Jeneratör: {&"fuel": 2}). Ödenemezse bina o gün çalışmaz.
@export var upkeep: Dictionary = {}
## Her gün doğumunda işçisiz ve girdisiz eklenen kaynak (Mühimmat Atölyesi: {&"ammo": 5}).
@export var daily_yield: Dictionary = {}
## Kaynak kapasitesi katkısı (İlaç Deposu: {&"medicine": 15}); seviyede `capacity_mult` ile, ayrıca
## `storage_capacity` teknolojisiyle çarpılır (EconomyManager).
@export var capacity_bonus: Dictionary = {}

## "6 odun, 2 metal" biçiminde maliyet metni.
static func format_cost(c: Dictionary) -> String:
	var parts: PackedStringArray = []
	for type in c:
		parts.append("%d %s" % [int(c[type]), TranslationServer.translate(RESOURCE_NAMES.get(StringName(type), String(type)))])
	return ", ".join(parts)

func is_advanced() -> bool:
	return prerequisite != null or builder_role != &""

# --- Seviyeler ---
## En yüksek seviye (seviye verisi yoksa 1).
func max_level() -> int:
	return 1 + levels.size()

## `level` seviyesinin verisi (1. seviye ve geçersiz seviye için null).
func level_data(level: int) -> BuildingLevel:
	var i := level - 2
	return levels[i] if i >= 0 and i < levels.size() else null

## Seviye çarpanı: alan adı "health_mult", "production_mult", "capacity_mult", "range_mult" veya "effect_mult".
func level_mult(level: int, field: StringName) -> float:
	var ld := level_data(level)
	return 1.0 if ld == null else float(ld.get(field))

## Araştırma şartı sağlanıyor mu (ResearchManager yoksa şartlı bina kurulamaz).
func research_met(tree: SceneTree) -> bool:
	return required_research == &"" or ResearchManager.is_research_done(tree, required_research)

## `level` seviyesindeki bina etkisi (`effect_value` × seviye `effect_mult`).
func effect_at(level: int) -> float:
	return effect_value * level_mult(level, &"effect_mult")

func is_producer() -> bool:
	return produce_type != &""

## Ön şart sağlanıyor mu (ön şart binası sahnede tamamlanmış hâlde var mı).
func prerequisite_met(tree: SceneTree) -> bool:
	return prerequisite == null or Building.exists(tree, prerequisite.id)

## Şu anki kaynaklara göre eksik miktarlar; hepsi yeterliyse boş sözlük. `c` boşsa inşa maliyeti.
func missing_resources(c: Dictionary = {}) -> Dictionary:
	if c.is_empty():
		c = cost
	var out := {}
	for type in c:
		var lack := int(c[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out
