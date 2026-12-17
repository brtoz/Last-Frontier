class_name Building
extends StaticBody2D
## Tamamlanmış binaların temeli. "HealthComponent" adlı alt düğüm taşır.
## Can sıfırlanınca EventBus.building_destroyed yayar ve kendini siler.
## Kayıt: binalar çalışma anında oluşur; durumlarını kendi inşa noktaları (BuildSite) kaydeder.

signal destroyed(building: Building)

var data: BuildingData
## Binayı kuran inşa noktası (yoksa null).
var site: Node = null

@onready var health: HealthComponent = HealthComponent.of(self)

func _ready() -> void:
	add_to_group(Const.GROUP_BUILDINGS)
	health.died.connect(_on_died)

## Ağaca eklenmeden ÖNCE çağrılır; HealthComponent _ready'de canı doldurur.
func setup(p_data: BuildingData, p_site: Node) -> void:
	data = p_data
	site = p_site
	var hc := HealthComponent.of(self)
	if hc and p_data:
		hc.max_health = p_data.max_health

func _on_died() -> void:
	EventBus.building_destroyed.emit(self)
	destroyed.emit(self)
	queue_free()
