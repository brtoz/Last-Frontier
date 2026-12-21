class_name BuildSiteVisual
extends Node
## İnşaat görünümü (S, GDD 13.2): inşa noktası BUILDING durumundayken binanın kare dosyasındaki
## `construction` animasyonu ilerlemeye göre karesinde durur (Art Bible 5: iskele, %33, %66, bitmiş).
## İnşaat başlayınca ve her %25'te kısa toz. Kare dosyası yoksa yalnızca mevcut işaret/ilerleme
## çubuğu görünür. Sahnede VisualComponent'ten SONRA eklenir (adı "SiteVisual").

## Toz aralığı (ilerleme oranı).
@export var dust_step := 0.25
## Boş noktada binanın iskele karesi soluk gösterilsin mi (kaba inşaat) ve saydamlığı.
@export var ghost_when_empty := true
@export var ghost_alpha := 1.0

## Kaba inşaatın zemini: taş temel şeridi ve kenarda kalas yığını (iskele karesinin altında, kodla çizilir).
class Foundation extends Node2D:
	var width := 48.0
	func _draw() -> void:
		var half := width * 0.5
		# taş temel (zemin çizgisinin üstünde, 10 px)
		draw_rect(Rect2(-half, -12.0, width, 10.0), Color("433a52"))
		draw_rect(Rect2(-half, -12.0, width, 2.0), Color("9a8f95"))
		draw_rect(Rect2(-half, -4.0, width, 2.0), Color("2b2438"))
		var x := -half + 8.0
		while x < half - 2.0:
			draw_rect(Rect2(x, -10.0, 1.0, 6.0), Color("6a5f72"))
			x += 10.0
		# köşe kazıkları (lamba sarısı uçlu)
		for cx: float in [-half, half - 3.0]:
			draw_rect(Rect2(cx, -24.0, 3.0, 22.0), Color("6e4e34"))
			draw_rect(Rect2(cx, -24.0, 3.0, 2.0), Color("f5c542"))
		# kalas yığını
		var px := half - 26.0
		for i in 3:
			var w := 18.0 - float(i) * 3.0
			var y := -16.0 - float(i) * 4.0
			draw_rect(Rect2(px + float(i) * 1.5, y, w, 4.0), Color("9a7448") if i % 2 == 0 else Color("6e4e34"))
			draw_rect(Rect2(px + float(i) * 1.5, y, w, 1.0), Color("c9a46a"))

var site: Node2D
var visual: VisualComponent
var _foundation: Foundation
var _loaded_id := ""
var _was_building := false
var _last_dust := 0.0

func _ready() -> void:
	site = get_parent() as Node2D
	visual = VisualComponent.of(site)
	if site == null or visual == null:
		set_process(false)
		return
	visual.visible = false
	refresh()

func _process(_delta: float) -> void:
	refresh()

## Bina verisinin kare dosyası (inşa noktasının building_data.id'sine göre).
## İlerleme çubuğu ile bina çiziminin tepesi arasındaki boşluk (px).
@export var progress_bar_gap := 6.0

func expected_frames_path() -> String:
	var d: Variant = site.get("building_data")
	if d == null or not d is Resource:
		return ""
	return VisualKit.frames_path("buildings", String(d.get("id")))

func refresh() -> void:
	var path := expected_frames_path()
	if path != _loaded_id:
		_loaded_id = path
		VisualKit.apply_frames(visual, VisualKit.load_frames(path), false)
	var building := int(site.get("state")) == BuildSite.State.BUILDING
	var job: Variant = site.get("job")
	var ratio: float = job.ratio() if building and job is Job else 0.0
	if building and not _was_building:
		_last_dust = 0.0
		Fx.effect(site, &"dust", site.global_position)
	elif building and ratio - _last_dust >= dust_step:
		_last_dust = ratio
		Fx.effect(site, &"dust", site.global_position)
	_was_building = building
	# Boş (açılmış) nokta kaba inşaat olarak görünür: iskele karesi, soluk. İnşaat başlayınca netleşir.
	var empty: bool = int(site.get("state")) == BuildSite.State.EMPTY and site.get("revealed") != false
	var show: bool = (building or (empty and ghost_when_empty)) and visual.has_frames() and visual.frames.has_animation(&"construction")
	visual.visible = show
	visual.modulate = Color(1, 1, 1, 1.0 if building else ghost_alpha)
	_refresh_foundation(show and empty)
	if show:
		VisualKit.show_frame(visual, &"construction", ratio)
	_place_progress_bar()

## Boş (açılmış) noktada temel şeridini gösterir; genişliği binanın karesinden alınır.
func _refresh_foundation(on: bool) -> void:
	if not on:
		if _foundation:
			_foundation.visible = false
		return
	if _foundation == null:
		_foundation = Foundation.new()
		_foundation.name = "Foundation"
		site.add_child.call_deferred(_foundation)  # sahne kurulurken doğrudan eklenemez
	var tex := visual.frames.get_frame_texture(&"construction", 0) if visual.frames.get_frame_count(&"construction") > 0 else null
	var w := float(tex.get_width()) - 8.0 if tex else 48.0
	if not is_equal_approx(_foundation.width, w):
		_foundation.width = w
		_foundation.queue_redraw()
	_foundation.visible = true

## İlerleme çubuğunu binanın çiziminin üstüne taşır (uzun binalarda çizimin içinde kalmasın).
## Kare yoksa sahnedeki varsayılan konum kalır.
func _place_progress_bar() -> void:
	var bar := site.get_node_or_null("Progress") as Node2D
	if bar == null or not visual.has_frames():
		return
	var anim := &"idle" if visual.frames.has_animation(&"idle") else &"construction"
	if not visual.frames.has_animation(anim) or visual.frames.get_frame_count(anim) == 0:
		return
	var tex := visual.frames.get_frame_texture(anim, 0)
	if tex:
		bar.position.y = -float(tex.get_height()) - progress_bar_gap

func current_ratio() -> float:
	var job: Variant = site.get("job")
	return job.ratio() if job is Job else 0.0
