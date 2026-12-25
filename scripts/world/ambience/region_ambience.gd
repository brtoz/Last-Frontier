class_name RegionAmbience
extends Resource
## Bir bölgenin bütün ortamı: gökyüzü, pus ve ışık (saate göre), derinlik katmanları, zemin, ön plan, süsler ve
## yerleşimin binalarını bağlayan parçalar. `RegionBackground.ambience`'a atanır; atanmayan bölge eski arka planıyla
## çizilir. Yeni bölge ortak dosyalara dokunmadan eklenir: üretici `tools/art/ortam/<bölge>.py`, çizimler
## `assets/environment/<bölge>/ortam/`, ayarlar `data/ambience/<bölge>/` (kurallar: docs/ART-BIBLE.md, "Bölge ortamı").

@export var layers: Array[AmbienceLayer] = []
@export var props: Array[AmbienceProp] = []
## Süslerin tonu: kaynak, sandık ve belge öne çıksın diye etkileşimsiz süs bir kademe geride durur.
@export var props_tint := Color(0.90, 0.89, 0.88)

@export_group("Renk")
## Saate göre gökyüzü, pus ve ışık: bütün açık hava bölgelerinde `data/ambience/ortak/saatler.tres`.
@export var palette: AmbiencePalette
## Bölgenin o ortak renkten farkı (çarpan; her kanal `TINT_MIN`..`TINT_MAX`): gökyüzü, pus, katman ışığı.
@export var sky_tint := Color.WHITE
@export var haze_tint := Color.WHITE
@export var light_tint := Color.WHITE
## Güneş, ay ve yıldızlar görünür mü (kapalı mekânda hayır).
@export var open_sky := true

@export_group("Zemin")
@export var ground: Texture2D
## Ayakların önünde duran seyrek ot; dokunun alt kenarı `ground_front_bottom`.
@export var ground_front: Texture2D
@export var ground_front_bottom := 5.0
## Kameranın lidere göre yüksekliği: küçüldükçe (daha negatif) zemin bandı daralır. Ortamı olan her bölgede aynıdır
## (sınırda kamera zıplamasın); ortamı olmayanda -90.
@export var camera_offset_y := -114.0

## Zemin dokusunun üstündeki kabartı payı: doku bu kadar yukarıdan başlar, tümsekler ayakların arkasında kalır.
@export var ground_rise := 3.0

@export_group("Bölge sınırı")
## Ortamı olmayan (eski arka planlı) komşuya bu kadar taşar (px): duvarın dibindeyken komşunun arka planı ekrana girmez.
## Taşmanın sonunda ortam `border_fade` yarı genişliğinde silinir, orayı `border` çizimi örter. Komşunun da ortamı
## varsa taşma yoktur: geçiş tam sınır çizgisindedir (`RegionAmbienceView`).
@export var overlap := 480.0
@export var border_fade := 80.0
@export var border: Texture2D
## Ortamı olmayan komşunun taşma alanındaki eski yığınlarının yerine geçecek kaynak yerleri: tür adı -> `HarvestSource`. Yalnız görünüştür.
## Bölgenin karşılaşma ödülleri de bunları giyer (`EncounterPoint`).
@export var border_sources: Dictionary = {}

@export_group("Yerleşim bağları")
## Yan yana kurulu binaların arkasındaki çit ve önlerindeki çiğnenmiş toprak (yatayda dikişsiz).
@export var yard_fence: Texture2D
@export var yard_ground: Texture2D
## Gece kapı ve pencerelerin önüne düşen ışık lekesi (beyaz; rengini `SettlementYard` verir).
@export var light_pool: Texture2D
## Fener ipinin direk yüksekliği (0: ip yok).
@export var rope_height := 70.0

## Uzak bölgenin bırakılmış dokuları: [nesne, alan, dosya yolu]; nesne null ise kaynağın kendisi (kendini tutarsa bellekten hiç çıkmaz). Kaynak bellekte kalır, yalnız dokuları gider.
var _dropped: Array = []

func is_loaded() -> bool:
	return _dropped.is_empty()

## Bölge uzaktayken dokuları bırakır (yalnız dosyası olanları; başka yerde kullanılan doku bellekte kalır).
func release() -> void:
	var owners: Array[Resource] = [self]
	owners.append_array(layers)
	owners.append_array(props)
	for o in owners:
		if o == null:
			continue
		for field: StringName in ([&"ground", &"ground_front", &"border"] if o == self else [&"texture"]):
			var t := o.get(field) as Texture2D
			if t != null and t.resource_path.begins_with("res://") and not t.resource_path.contains("::"):
				_dropped.append([null if o == self else o, field, t.resource_path])
				o.set(field, null)

## Dokuları arka planda okumaya başlar; `ready_to_restore` olunca `restore` beklemeden döner.
func request() -> void:
	for d: Array in _dropped:
		ResourceLoader.load_threaded_request(d[2])

func ready_to_restore() -> bool:
	for d: Array in _dropped:
		if ResourceLoader.load_threaded_get_status(d[2]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true

func restore() -> void:
	for d: Array in _dropped:
		var asked := ResourceLoader.load_threaded_get_status(d[2]) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		var o: Resource = d[0] if d[0] != null else self
		o.set(d[1], ResourceLoader.load_threaded_get(d[2]) if asked else load(d[2]))
	_dropped.clear()

const TINT_MIN := 0.8
const TINT_MAX := 1.15
