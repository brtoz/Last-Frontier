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
## Kilitli noktanın saydamlığı.
@export var locked_alpha := 0.4
## Kilit ve mühendis simgesinin yüksekliği (yerel y).
@export var badge_y := -36.0

## Kaba inşaatın zemini: taş temel şeridi ve kenarda kalas yığını (iskele karesinin altında, kodla çizilir).
class Foundation extends Node2D:
	var width := 48.0
	func _draw() -> void:
		var half := width * 0.5
		# taş temel (zemin çizgisinin üstünde, 10 px)
		draw_rect(Rect2(-half, -12.0, width, 10.0), Color("4b413b"))
		draw_rect(Rect2(-half, -12.0, width, 2.0), Color("998c7d"))
		draw_rect(Rect2(-half, -4.0, width, 2.0), Color("2e2623"))
		var x := -half + 8.0
		while x < half - 2.0:
			draw_rect(Rect2(x, -10.0, 1.0, 6.0), Color("70645a"))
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

## "İşçi yok" simgesi: işi yapacak rolün ikonu, üstünde kırmızı çizgi. İlerleme çubuğunun üstünde yanıp söner.
class NoWorkerSign extends Node2D:
	var role: StringName = Const.ROLE_WORKER:
		set(value):
			if role != value:
				role = value
				queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(-11, -11, 22, 22), Color("2b2438"))
		draw_rect(Rect2(-10, -10, 20, 20), Color("f2ead8"))
		var tex := UiIcons.role_icon(role)
		if tex != null:
			draw_texture(tex, Vector2(-8, -8))
		draw_line(Vector2(-8, 8), Vector2(8, -8), Color("d6453d"), 3.0)
	func _process(_delta: float) -> void:
		modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.006)

## Boş noktanın simgesi: kilitliyse asma kilit, yoksa işi yapacak özel rol (mühendis). Kurulu duvarda çekiç: büyük
## onarım onay bekliyor (KARARLAR 110). Karakterlerin arkasında kalır: önünden geçenin yüzünü örtmez.
class SiteBadge extends Node2D:
	var role: StringName = &"":
		set(value):
			if role != value:
				role = value
				queue_redraw()
	func _draw() -> void:
		# Bedel halkalarıyla aynı koyu daire: açık renkli kutu resmin içinde sırıtıyordu.
		draw_circle(Vector2.ZERO, 12.0, Color("0d0b14", 0.72))
		draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 28, Color("a68566", 0.7), 1.5)
		if role != &"":
			var tex := UiIcons.icon(&"build") if role == REPAIR else UiIcons.role_icon(role)
			if tex != null:
				draw_texture(tex, Vector2(-8, -8))
			return
		draw_rect(Rect2(-4, -7, 8, 8), Color("ab9e8f"), false, 2.0)
		draw_rect(Rect2(-6, -1, 12, 8), Color("2b2438"))
		draw_rect(Rect2(-5, 0, 10, 6), Color("d9973c"))
		draw_rect(Rect2(-1, 1, 2, 4), Color("2b2438"))

## Görev hedefi işareti: ana görevin istediği (gizliyse onu açacak) boş noktanın ya da güçlendirilecek kurulu binanın
## üstünde inip kalkan lamba sarısı ok.
class GoalMark extends Node2D:
	var base_y := -60.0
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -9), Vector2(6, -9), Vector2(0, 2)]), Color("2b1f1b"))
		draw_colored_polygon(PackedVector2Array([Vector2(-4, -8), Vector2(4, -8), Vector2(0, 0)]), Color("eec063"))
	func _process(_delta: float) -> void:
		position.y = base_y + roundf(3.0 * sin(Time.get_ticks_msec() * 0.005))

const GOAL_POLL_SEC := 0.3
const GOAL_GAP := 12.0
## `SiteBadge.role`: onay bekleyen büyük duvar onarımı.
const REPAIR := &"repair"

## İşçisiz kalan iş bu kadar sürünce simge çıkar (işçiler iş değiştirirken yanıp sönmesin).
@export var no_worker_delay := 1.0

var _sign: NoWorkerSign
var _idle_time := 0.0
var _badge: SiteBadge
## Nokta kilitli mi (`BuildSite.is_gated`; aralıklarla yoklanır).
var _gated := false
var _goal: GoalMark
var _goal_tex: Texture2D
var _goal_poll := 0.0
var _targeted := false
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
	EventBus.interaction_target_changed.connect(_on_target_changed)
	refresh()

func _process(delta: float) -> void:
	refresh()
	_refresh_sign(delta)
	_goal_poll -= delta
	if _goal_poll <= 0.0:
		_goal_poll = GOAL_POLL_SEC
		refresh_goal()
		refresh_badge()

## Kilit durumunu ve noktanın simgesini tazeler.
func refresh_badge() -> void:
	var s := site as BuildSite
	var empty := s != null and s.revealed and s.state == BuildSite.State.EMPTY and s.building_data != null
	_gated = empty and s.is_gated()
	var role: StringName = &"" if not empty or _gated else s.building_data.builder_role
	if s != null and s.repair_wall() != null and not _targeted:
		role = REPAIR
	var on := _gated or role != &""
	if on and _badge == null:
		_badge = SiteBadge.new()
		_badge.name = "SiteBadge"
		site.add_child(_badge)
	if _badge != null:
		_badge.visible = on
		_badge.position.y = s.top_y() - GOAL_GAP - 4.0 if role == REPAIR else badge_y
		_badge.role = role

## Noktadaki simge: &"lock", rol adı, `REPAIR` ya da boş.
func badge() -> StringName:
	if _badge == null or not _badge.visible:
		return &""
	return &"lock" if _gated else _badge.role

## Oyuncu yanına gelince görev oku yerini bedel yuvalarına bırakır.
func _on_target_changed(t: Node) -> void:
	var on := t == site
	if on != _targeted:
		_targeted = on
		refresh_goal()
		refresh_badge()

func refresh_goal() -> void:
	var s := site as BuildSite
	var qm := QuestManager.find(get_tree())
	var on: bool = s != null and not _targeted and qm != null and s.state != BuildSite.State.BUILDING \
			and qm.main_build_sites().has(s)
	if on and _goal == null:
		_goal = GoalMark.new()
		_goal.name = "GoalMark"
		_goal.z_index = 5
		site.add_child(_goal)
	if _goal != null:
		_goal.visible = on
		if on and s.state == BuildSite.State.BUILT:
			_goal.base_y = s.top_y() - GOAL_GAP
			_goal_tex = null
		elif on and visual.has_frames() and visual.frames.has_animation(&"construction"):
			var tex := visual.frames.get_frame_texture(&"construction", 0)
			if tex != null and tex != _goal_tex:
				_goal_tex = tex
				_goal.base_y = _frame_top(tex) - GOAL_GAP

## Karenin çizili alanının tepesi (yerel y): üstündeki saydam boşluk sayılmaz, işaret çizimin hemen üstünde durur.
static func _frame_top(tex: Texture2D) -> float:
	return VisualKit.blank_top(tex) - float(tex.get_height())

func is_goal_mark_visible() -> bool:
	return _goal != null and _goal.visible

func _refresh_sign(delta: float) -> void:
	var s := site as BuildSite
	_idle_time = _idle_time + delta if s != null and s.needs_worker() else 0.0
	var show := _idle_time > no_worker_delay
	if show and _sign == null:
		var bar := site.get_node_or_null("Progress")
		if bar == null:
			return
		_sign = NoWorkerSign.new()
		_sign.name = "NoWorkerSign"
		_sign.position = Vector2(0, -16)
		bar.add_child(_sign)
	if _sign != null:
		_sign.visible = show
		if show:
			_sign.role = s.job.required_role if s.job.required_role != &"" else Const.ROLE_WORKER

func is_no_worker_sign_visible() -> bool:
	return _sign != null and _sign.visible

## İlerleme çubuğu ile bina çiziminin tepesi arasındaki boşluk (px).
@export var progress_bar_gap := 6.0
## Alçak iskelede çubuk en az bu yükseklikte durur (yerel y): önünde çalışanların başı örtmez.
@export var progress_bar_low := -50.0

## Bina verisinin kare dosyası (inşa noktasının building_data.id'sine göre).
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
	visual.modulate = Color(1, 1, 1, 1.0 if building else (locked_alpha if _gated else ghost_alpha))
	_refresh_foundation(show and empty)
	if _foundation != null:
		_foundation.modulate.a = locked_alpha if _gated else 1.0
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

## İlerleme çubuğunu (ve üstündeki "işçi yok" simgesini) görünen çizimin hemen üstüne koyar: inşaatta iskelenin o anki
## karesi, yükseltmede kurulu bina. Kare yoksa sahnedeki varsayılan konum kalır.
func _place_progress_bar() -> void:
	var bar := site.get_node_or_null("Progress") as Node2D
	if bar == null or not visual.has_frames():
		return
	var top := NAN
	var s := site as BuildSite
	if s != null and s.state == BuildSite.State.BUILT:
		if s.is_upgrading():
			top = s.top_y()
	elif visual.frames.has_animation(&"construction") and visual.frames.get_frame_count(&"construction") > 0:
		var i := visual.sprite.frame if visual.sprite.animation == &"construction" else 0
		top = _frame_top(visual.frames.get_frame_texture(&"construction", i))
	if not is_nan(top):
		bar.position.y = minf(top - progress_bar_gap, progress_bar_low)

func current_ratio() -> float:
	var job: Variant = site.get("job")
	return job.ratio() if job is Job else 0.0
