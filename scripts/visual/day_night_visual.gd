class_name DayNightVisual
extends Node
## Gündüz → akşam → gece → şafak renk geçişi (S, GDD 4, Art Bible 3.2). Haritanın CanvasModulate'ini
## ve gökyüzünü saate (`DayNightManager.clock_hours()`) göre ayarlar; gece ışıklarına (NightLight)
## karanlık düzeyini verir; oyuncuya küçük bir gece ışığı ekler (okunabilirlik).
## Düşük kalitede ışıklar kapalı olduğu için gece rengi `low_quality_lift` kadar açılır.
## test_map → Visuals altında durur. `process_priority` yüksek: haritanın eski renk kodundan sonra
## çalışır (çekirdek değişiklik isteği: test_map.gd'deki renk kodu kaldırılmalı).

## Saat → modulate (Art Bible 3.2). Daire üzerinde sıralı; aradaki saatler doğrusal karışır.
const KEYS: Array = [
	[5.4, Color("#5f73b5")],   # gece
	[6.0, Color("#c8d2e8")],   # şafak
	[7.2, Color("#ffffff")],   # gün
	[17.6, Color("#ffffff")],
	[19.2, Color("#ffc9a0")],  # akşam
	[20.6, Color("#5f73b5")],  # gece
]
## Saat → gökyüzü rengi (modulate'ten önce; palet: gökyüzü rampası).
const SKY_KEYS: Array = [
	[5.4, Color("#2e3f7a")],
	[6.0, Color("#8a4a6a")],
	[7.2, Color("#6fa8c8")],
	[17.6, Color("#6fa8c8")],
	[19.2, Color("#d9744a")],
	[20.6, Color("#2e3f7a")],
]
const NIGHT_COLOR := Color("#5f73b5")

## Karanlık düzeyi (0 gündüz, 1 gece); NightLight'lar okur.
static var darkness := 0.0
## Karakterlerin gece karartmasından kurtulan payı ve onun çarpanı (`CharacterAnimator` çizime yazar): lider, asker ve
## zombi koyu duvarın ve ormanın önünde seçilir. Gündüz beyazdır, etkisi yoktur.
const FIGURE_LIFT := 0.36
static var figure_tint := Color.WHITE
## `CharacterAnimator`ı olmayan kişi çizimleri (kurtarılacaklar): çarpanı buradan alır.
const GROUP_FIGURE := &"night_figures"
## Kenar ışığının en son yazıldığı karartma.
var _rim_for := Color.BLACK

## Kapalı mekân (yer altı): gün ışığı girmez, hep aynı loş sıcak renk ve yanan lambalar.
const INDOOR_COLOR := Color("#c4b6a2")
const INDOOR_DARKNESS := 0.6

@export var modulate_path: NodePath = ^"../../CanvasModulate"
@export var sky_path: NodePath = ^"../../Sky"
## Düşük kalitede gece renginin beyaza doğru açılma oranı.
@export_range(0.0, 1.0) var low_quality_lift := 0.35
## Oyuncunun gece ışığı.
@export var player_light_radius := 72.0
@export var player_light_energy := 0.55

var _modulate: CanvasModulate
var _sky: CanvasItem
var _player_light: NightLight

func _ready() -> void:
	process_priority = 100
	_modulate = get_node_or_null(modulate_path) as CanvasModulate
	_sky = get_node_or_null(sky_path) as CanvasItem
	_apply()

func _physics_process(_delta: float) -> void:
	_ensure_player_light()
	set_physics_process(not is_instance_valid(_player_light))

func _process(_delta: float) -> void:
	_apply()

func _apply() -> void:
	var indoor := RegionAmbienceView.indoor_at(_camera_x())
	var c := current_color().lerp(INDOOR_COLOR, indoor)
	if _modulate:
		_modulate.color = c
	if _sky is ColorRect:
		(_sky as ColorRect).color = sky_color()
		var half := _sky.get_viewport_rect().size.x * 0.5 + 8.0
		_sky.visible = not RegionAmbienceView.covers(_camera_x() - half, _camera_x() + half)
	darkness = lerpf(darkness_of(color_at(_hours())), INDOOR_DARKNESS, indoor)
	figure_tint = figure_tint_for(c)
	if c != _rim_for:
		_rim_for = c
		RimLight.set_darkness(darkness, c * figure_tint)
		for s in get_tree().get_nodes_in_group(GROUP_FIGURE):
			(s as CanvasItem).self_modulate = figure_tint
	for l in get_tree().get_nodes_in_group(NightLight.GROUP):
		(l as NightLight).set_darkness(darkness)
	for w in get_tree().get_nodes_in_group(WindowLight.GROUP):
		(w as WindowLight).set_darkness(darkness)

func _camera_x() -> float:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	return cam.get_screen_center_position().x if cam != null else 0.0

## `c` karartmasında karakter çiziminin çarpanı: karartmanın `FIGURE_LIFT` payını geri alır.
static func figure_tint_for(c: Color) -> Color:
	var back := func(v: float) -> float: return lerpf(v, 1.0, FIGURE_LIFT) / maxf(v, 0.05)
	return Color(back.call(c.r), back.call(c.g), back.call(c.b)) if c.get_luminance() < 0.995 else Color.WHITE

func _hours() -> float:
	return visual_hours()

## Çizimin saati. Gece tutma (KARARLAR 38): saat şafaktan önce bekler ama hava gece kalır.
static func visual_hours() -> float:
	if DayNightManager.is_night() and DayNightManager.night_hold:
		return 2.0
	return DayNightManager.clock_hours()

## Şu anki modulate rengi (kalite düzeltmesi dahil).
func current_color() -> Color:
	return adjust_for_quality(color_at(_hours()), VisualKit.quality())

func adjust_for_quality(c: Color, q: int) -> Color:
	if q == Settings.Quality.LOW:
		return c.lerp(Color.WHITE, low_quality_lift * darkness_of(c))
	return c

func sky_color() -> Color:
	return _sample(SKY_KEYS, _hours())

static func color_at(hours: float) -> Color:
	return _sample(KEYS, hours)

## Bir rengin karanlık düzeyi: beyaz 0, gece rengi 1.
static func darkness_of(c: Color) -> float:
	var full := 1.0 - NIGHT_COLOR.get_luminance()
	return clampf((1.0 - c.get_luminance()) / full, 0.0, 1.0)

static func _sample(keys: Array, hours: float) -> Color:
	var h := fposmod(hours, 24.0)
	var n := keys.size()
	for i in n:
		var a: Array = keys[i]
		var b: Array = keys[(i + 1) % n]
		var ha: float = a[0]
		var hb: float = b[0]
		if hb <= ha:
			hb += 24.0
		var hh := h
		if hh < ha:
			hh += 24.0
		if hh >= ha and hh <= hb:
			var t := (hh - ha) / maxf(hb - ha, 0.001)
			return (a[1] as Color).lerp(b[1] as Color, t)
	return keys[0][1]

func _ensure_player_light() -> void:
	if is_instance_valid(_player_light):
		return
	var p := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if p == null:
		return
	_player_light = NightLight.create(Color("#ffe9a0"), player_light_radius, 0.0, player_light_energy)
	_player_light.name = "PlayerNightLight"
	_player_light.position = Vector2(0, -16)
	p.add_child(_player_light)
