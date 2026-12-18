class_name BuildingVisual
extends Node2D
## Bina görünümü (S, GDD 13.2, Art Bible 4): `idle` (seviye 2-3: `idle_2`/`idle_3`, yoksa idle),
## can `damaged_ratio` altında `damaged`; yıkılınca bina hemen silinse de kısa süre enkaz
## (`destroyed` animasyonu, kare yoksa yer tutucu yığın) ve toz. Bina tamamlanınca da toz.
## Gece ışıkları: `lights` (bina yerel konumları) için bu düğümün altına NightLight eklenir.
## Sahnede VisualComponent'ten SONRA eklenir (adı "BuildingVisual"). Kare dosyası yüklüyse
## binanın yer tutucu çocukları (`keep` dışındakiler) gizlenir.

## Bu oranın altında `damaged` (GDD 13.2: can %50 altı).
@export_range(0.0, 1.0) var damaged_ratio := 0.5
## Enkazın son karede kalma süresi (sn).
@export var debris_hold := 3.0
## Yer tutucu enkaz genişliği (px; kare yokken).
@export var footprint := 48.0
## Gece ışıkları (bina yerel konumu) ve renkleri: lamba sarısı, ateş turuncusu.
@export var lights: PackedVector2Array = PackedVector2Array()
@export var light_color := Color("#ffe9a0")
@export var light_radius := 72.0
## Kare dosyası yüklüyken gizlenmeyecek çocuklar.
@export var keep: PackedStringArray = PackedStringArray()

var building: Node2D
var visual: VisualComponent
var health: HealthComponent

func _ready() -> void:
	building = get_parent() as Node2D
	visual = VisualComponent.of(building)
	health = HealthComponent.of(building)
	if building == null or visual == null:
		return
	if visual.has_frames():
		VisualKit.set_placeholders_visible(building, false, keep)
		VisualKit.fit_feet(visual)
	if health:
		health.health_changed.connect(func(_c: float, _m: float) -> void: refresh())
		health.died.connect(_on_died)
	if building.has_signal("level_changed"):
		building.level_changed.connect(func(_b: Node, _l: int) -> void: refresh())
	for p in lights:
		var l := NightLight.create(light_color, light_radius)
		l.position = p
		add_child(l)
	refresh()
	# Tamamlanma tozu (kayıttan yüklenirken değil: yükleme sırasında oyun ilk karede değildir).
	if building.is_inside_tree() and building.get_tree().get_frame() > 2:
		Fx.spawn(building, &"dust", building.global_position)

## Durumu animasyona yansıtır.
func refresh() -> void:
	if visual == null:
		return
	visual.play(desired_animation())

func desired_animation() -> StringName:
	var f := visual.frames
	if health and health.max_health > 0.0 and health.health < health.max_health * damaged_ratio:
		var d := VisualKit.pick(f, [&"damaged"])
		if d != &"":
			return d
	var lvl: Variant = building.get("level")
	var level := int(lvl) if lvl != null else 1
	if level >= 3:
		return VisualKit.pick(f, [&"idle_3", &"idle_2", &"idle"]) if f else &"idle"
	if level == 2:
		return VisualKit.pick(f, [&"idle_2", &"idle"]) if f else &"idle"
	return &"idle"

func _on_died() -> void:
	Fx.spawn(building, &"dust", building.global_position)
	var off := visual.sprite.offset if visual.sprite else Vector2.ZERO
	var r: Node = Fx.remains(building, visual.frames, &"destroyed", false, off, debris_hold)
	if r == null:
		Fx.rubble_placeholder(building, footprint, debris_hold)
