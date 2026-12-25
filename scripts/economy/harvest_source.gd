class_name HarvestSource
extends Resource
## Kaynağın geldiği yer (kuru ağaç, hurda araba, böğürtlen çalısı): `ResourcePickup.source`. Doku yan yana üç karedir:
## dolu, yarı, boş. Toplandıkça kare değişir, sabah yenilenince geri döner; nesne hiçbir hâlde kaybolmaz.
## Çizimler: `tools/art/ortam/<bölge>.py` (`kaynak_*`), ayarlar `data/ambience/<bölge>/kaynak/*.tres`.

enum Look { FULL, HALF, EMPTY }

@export var texture: Texture2D
## Düzenleyen için açıklama (oyunda yazmaz).
@export var note := ""
## İstem şeridinin duracağı yükseklik (yerel y): uzun ağaçta taca değil gövdeye yakın.
@export var label_y := -52.0
## Binaların arkasında dursun (ağaç, direk): tacı çatıların üstünden görünür, cepheyi örtmez.
@export var behind := false
## Yarı kare, kalan bu orana inince görünür.
@export_range(0.0, 1.0) var half_at := 0.67

func frame_size() -> Vector2:
	return Vector2(floorf(texture.get_width() / 3.0), texture.get_height()) if texture != null else Vector2.ZERO

func look(ratio: float) -> Look:
	if ratio <= 0.0:
		return Look.EMPTY
	return Look.HALF if ratio <= half_at else Look.FULL
