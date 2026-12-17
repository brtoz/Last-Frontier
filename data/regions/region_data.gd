class_name RegionData
extends Resource
## Bir bölgenin denge verisi (GDD 3, 21: değerler tahmindir). Dosyalar: data/regions/<id>.tres
## Kullanım: `RegionData.for_id(region.id)`.

const DIR := "res://data/regions/"

## Region.id ile aynı.
@export var id: StringName = &""
@export var display_name := ""
## Önerilen tehlike seviyesi (0 güvenli … 5 çok tehlikeli). L (keşif tehlikeleri) gündüz
## zombi gruplarının sayısı/gücü için kullanır.
@export_range(0, 5) var danger_level := 0
## Bölgedeki toplanabilir kaynakların ve depoların miktar çarpanı (GDD 3.4 risk-ödül).
@export var resource_multiplier := 1.0
## Bölgede öne çıkan kaynaklar (bilgi; arayüz/harita için).
@export var featured_resources: Array[StringName] = []
## Açılma şartı metni (kilitli bölgeler için; arayüz kullanabilir).
@export var unlock_hint := ""

static var _cache: Dictionary = {}

## Bölge verisini yükler; dosya yoksa null.
static func for_id(region_id: StringName) -> RegionData:
	if _cache.has(region_id):
		return _cache[region_id]
	var path := DIR + String(region_id) + ".tres"
	var data: RegionData = null
	if ResourceLoader.exists(path):
		data = load(path) as RegionData
	_cache[region_id] = data
	return data
