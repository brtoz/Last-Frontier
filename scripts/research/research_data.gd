class_name ResearchData
extends Resource
## Bir araştırmanın verisi (GDD 10, KARARLAR #26). Dosyalar: data/research/*.tres; ağaç listesi
## data/research/research_tree.tres. Değerler tahmindir (GDD 21).

## Sabit kimlik (kayıt, ön şart ve bina şartlarında kullanılır), ör. &"gelismis_duvarlar".
@export var id: StringName = &""
## Dal: &"defense", &"production", &"health", &"engineering", &"military" (ResearchTree.BRANCHES).
@export var branch: StringName = &""
@export var title := ""
@export_multiline var description := ""
## Araştırma balonundaki kısa etki, ör. "Duvar canı +%50".
@export var short_effect := ""
## Başlatma maliyeti: {Const.RES_WOOD: 10, Const.RES_METAL: 5}
@export var cost: Dictionary = {}
## Gereken iş (işçi saniyesi; mühendis 2 kat hızlı).
@export var work_required := 30.0
## Önce tamamlanması gereken araştırmalar (id).
@export var prerequisites: Array[StringName] = []
## Gereken hikâye bayrakları (StoryState; görev/bölgeyle açılır).
@export var required_flags: Array[StringName] = []
## Etkiler: {TechManager anahtarı: çarpan}, ör. {&"wall_health": 1.5}. Anahtarlar: docs/MIMARI.md.
@export var effects: Dictionary = {}
## Bu araştırmanın açtığı bina (bilgi amaçlı, arayüz için; şartın kendisi BuildingData/BuildingLevel'da).
@export var unlocks_building: BuildingData
## Günlük bakım (her gün doğumunda harcanır, ör. jeneratör yakıtı). Ödenemezse o gün etkiler durur.
@export var upkeep: Dictionary = {}
