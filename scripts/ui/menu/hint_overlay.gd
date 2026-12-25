class_name HintOverlay
extends Control
## İpuçları (GDD 15.1): kısa, tek seferlik metinler. Her ipucu bir kez gösterilir (`HintStore`); Ayarlar'dan
## sıfırlanabilir. Dokunuşları engellemez; oyun duraklıyken (menü, karar diyaloğu) ilerlemez.
## - Kontrol ipuçları (`HINTS`): zamana değil, yapılacak işe bağlıdır. Lider ilgili nesneye ilk kez yaklaşınca
##   (`near_hint`: kaba inşaat, yığın, kamp, silah askısı, zombi) ya da koşul oluşunca çıkar. Oyuncu o işi zaten
##   yaptıysa ipucu görülmüş sayılır; ekrandaki ipucu da iş yapılınca ya da nesneden ayrılınca kapanır.
## - Olay ipuçları (`CONTEXT_HINTS`, B1): moral, enfeksiyon, Mühimmat Atölyesi, hava, gizli oda, ekipman, nüfus,
##   yarınki büyük sürü, sabah yerde duran silah ve kampa kaçan köylü. Hava ipucu, HUD'daki göstergesi
##   belirene kadar bekler (`HudUnlocks`). İlgili olay ilk kez olunca sıraya girer (`request_hint`). Çanta ipucu dokunmatik göstergede kalır (`bag` kimliği, Settings).
## Yer (KARARLAR 118): kutusuz tek satır, bildirimin durduğu yerde (`Hud.hint_spot`). Üstte aynı anda tek yazı durur:
## bildirim varken ipucu bekler, ipucu varken görev satırı bekler.

const GROUP := &"hint_overlay"
const MOVE := &"move"
const PAY := &"pay"
const GATHER := &"gather"
const CAMP := &"camp"
const STAND := &"stand"
const FIRE := &"fire"
const ORDER := &"order"
const CALL := &"call"
const RUN := &"run"
const HORDE := &"horde"
const AMMO := &"ammo_workshop"
const WEAPON := &"dropped_weapon"
const REFUGEE := &"refugee"
const GOAL := &"goal"
const HINTS: Array = [
	[MOVE, "Soldaki çubukla yürü."],  # i18n
	[PAY, "Halkalar dolana kadar basılı tut; köylüler kurar."],  # i18n
	[GATHER, "Dokun: çantana al. Köylüler de toplar."],  # i18n
	[CAMP, "Basılı tut: yemek verdiğin kişi yerleşime katılır."],  # i18n
	[STAND, "Basılı tut: bir köylü silahı alır, asker olur."],  # i18n
	[FIRE, "Durunca kendiliğinden ateş edersin, yürürken edemezsin."],  # i18n
	[CALL, "Bayrak: köylüler kısa süre peşine takılır."],  # i18n
	[ORDER, "Bayrak: askerler peşine takılır; yeniden basınca orada durur."],  # i18n
	[RUN, "Koşmak için çubuğu dış halkada tut."],  # i18n
]
const ZOMBIES: Array[StringName] = [Const.GROUP_ZOMBIES]
## Yanındaki nesneyi anlatan ipuçları: lider ayrılınca kapanır.
const OBJECT_HINTS: Array[StringName] = [PAY, GATHER, CAMP, STAND]
## B1: olaya bağlı ipuçları (kimlik, metin). Kimlikler Settings'te ilk oyun ipuçlarıyla aynı yerde tutulur.
const CONTEXT_HINTS: Array = [
	[&"morale", "Moral, iş hızını ve savaşı etkiler."],  # i18n
	[&"infection", "Enfekte birliği doktor iyileştirir; ilaç hızlandırır."],  # i18n
	[AMMO, "Atölye, asker hasarını artırır ve her sabah mermi hazırlar."],  # i18n
	[&"weather", "Yağmur işi yavaşlatır, sis asker menzilini kısaltır."],  # i18n
	[&"secret", "Çatlak duvar ve kapaklar gizli odalara açılır."],  # i18n
	[&"equipment", "Bulduğun ekipman kalıcıdır: Menü > Birlikler."],  # i18n
	[WEAPON, "Yerdeki silaha dokun: bir köylü alır, yeniden asker olur."],  # i18n
	[REFUGEE, "Köylün kampa kaçtı: yiyecek verip geri çağır."],  # i18n
	[HORDE, "Yarın gece büyük sürü: duvarı güçlendir, asker topla."],  # i18n
	[GOAL, "Hedefi görmek için sol üste dokun."],  # i18n
	[&"population", "Nüfus doldu: yeni insanlar için Karargâh'ı geliştir."],  # i18n
]
## B1: olay ipucu istendikten sonra ve iki ipucu arasında bekleme (oyun saniyesi).
@export var context_delay := 1.0
## Yürümeyen oyuncuya hareket ipucu çıkana kadar geçen süre (oyun saniyesi).
@export var first_delay := 3.0
## Yaklaşınca çıkan ipucunun gecikmesi. Yürürken süre `passing_rate` hızında işler: yanından geçilen nesnenin
## ipucu harcanmasın.
@export var near_delay := 0.3
@export var passing_rate := 0.3
@export var show_time := 4.5
## Sonunda solma süresi (sn).
@export var fade_time := 0.6
## İş yapılınca, nesneden ayrılınca ya da başka bir nesneye varılınca ekrandaki ipucu en az bu kadar görünmüş olarak kapanır.
@export var min_read := 2.0
## Nesneden bu kadar (sn) uzak kalınca ipucusu kapanır; bir anlık seçim değişimi kapatmaz.
@export var leave_delay := 0.5
## Lider bu kadar yürüyünce "yürüdü" sayılır; bu kadar koşmadan yürüyünce koşu ipucu istenir (px).
@export var walked_enough := 24.0
@export var run_after := 700.0
## Ateş ipucu için zombinin uzaklığı (px): görünür ama henüz menzilde değil.
@export var fire_range := 280.0
## Moral ipucu bu günden önce yalnız moral düşük kademeye inerse çıkar.
@export var morale_from_day := 4
## Hareket ipucu yalnız bu bölüme kadar (StoryState.chapter <= bu değer) gösterilir.
@export var max_chapter := 1
@export var edge_margin := MenuLayout.DEFAULT_MARGIN

## Altyazı yüzünden gizlenen ipucu geri gelince en az bu kadar kalır (sn).
@export var min_after_hold := 3.0

var _panel: PanelContainer
## Altyazı bitene kadar gizlenmiş ipucu var mı.
var _held := false
var _label: Label
var _left := 0.0
var _shown_for := 0.0
## Ekrandaki ipucunun nesnesinden ayrılalı geçen süre.
var _away := 0.0
## Ekrandaki (ya da son gösterilen) ipucu.
var _shown: StringName = &""
var _wait := 0.0
var _near: StringName = &""
var _near_time := 0.0
var _walked := 0.0
var _last_ammo := 0
## Şu an yakınında durulan nesne; kullanılınca ipucusu yapılmış sayılır.
var _target: Interactable = null
## Bu karede reddeden nesne: reddedilen dokunuş iş yapmış sayılmaz.
var _refused: Node = null
## B1: gösterilmeyi bekleyen ipuçları.
var _queue: Array[StringName] = []
var _ctx_wait := 0.0
## Son bilinen moral; kayıt yüklenirken gelen değişim düşüş sayılmaz.
var _morale := 0.0

func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.make_theme()
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_panel)
	_label = UiStyle.make_label("", UiStyle.PAPER)
	Hud.add_shadow(_label)
	Hud.add_plate(_label)
	_panel.add_child(_label)
	_panel.visible = false
	_wait = first_delay
	get_viewport().size_changed.connect(layout)
	EventBus.interaction_denied.connect(func(t: Node, _reason: String) -> void: _refused = t)
	_panel.minimum_size_changed.connect(func() -> void: layout.call_deferred())
	EventBus.player_ammo_changed.connect(_on_ammo_changed)
	EventBus.unit_orders_changed.connect(_check_orders)
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: _check_orders())
	EventBus.building_completed.connect(_on_building_completed)
	_sync.call_deferred()
	# B1: olay ipuçlarının tetikleri
	_morale = Settlement.morale
	EventBus.morale_changed.connect(_on_morale_changed)
	EventBus.unit_infected.connect(func(_u: Node) -> void: request_hint(&"infection"))
	EventBus.day_started.connect(func(_d: int) -> void:
		_check_horde()
		_check_losses.call_deferred())
	EventBus.unit_disarmed.connect(func(_u: Node) -> void: _check_losses.call_deferred())
	EventBus.weather_changed.connect(_on_weather)
	EventBus.weather_forecast_changed.connect(_on_weather)
	EventBus.interaction_target_changed.connect(_on_target_changed)
	EventBus.secret_found.connect(func(_r: StringName, _s: StringName) -> void: request_hint(&"secret"))
	EventBus.equipment_found.connect(func(_e: StringName) -> void: request_hint(&"equipment"))
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: _check_population.call_deferred())
	EventBus.survivor_rescued.connect(func(_u: Node) -> void: _check_population.call_deferred())
	EventBus.population_cap_changed.connect(func(_c: int) -> void: _check_population.call_deferred())

func layout() -> void:
	var vp := get_viewport_rect().size
	var area := MenuLayout.content_rect(vp, UiStyle.safe_insets(vp), edge_margin)
	var hud := _hud()
	var on_hud := hud != null and hud.is_visible_in_tree()
	var at := hud.hint_spot() if on_hud else area.position + Vector2(2.0, 4.0)
	# Sığıyorsa tek satır; dar ekranda, uzun çeviride alta sarar. Sağda menü düğmesinin yeri boş kalır.
	var room := maxf(area.end.x - at.x - (hud.touch_min if on_hud else 0.0), 120.0)
	var width := _label.get_theme_font("font").get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")).x + 2.0
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF if width <= room else TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = 0.0 if width <= room else room
	_panel.reset_size()
	_panel.size = _panel.get_combined_minimum_size()
	_panel.position = at

## Yeni bildirim ya da uzayan görev satırı ipucunun üstüne binmesin: aynı karede yer değiştirir.
func _on_band_changed() -> void:
	if _panel.visible:
		layout()

func _hud() -> Hud:
	return get_parent().get_node_or_null("Hud") as Hud if get_parent() != null else null

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

## Oyuncu bu işi yaptı: ipucusu bir daha çıkmaz, ekrandaysa kapanır.
func mark_done(id: StringName) -> void:
	_queue.erase(id)
	if not HintStore.is_seen(id):
		HintStore.mark_seen(id)
	if _shown == id and is_showing():
		_left = minf(_left, maxf(min_read - _shown_for, 0.0))

## Liderin yakınındaki şeyin görülmemiş ipucusu (yoksa &""). Yaklaşan zombi her şeyden önce gelir.
func near_hint() -> StringName:
	var p := _leader()
	if p == null or p.is_dead:
		return &""
	if not HintStore.is_seen(FIRE) and TargetIndex.nearest_in_groups(get_tree(), ZOMBIES, p.global_position, fire_range) != null:
		return FIRE
	if p.is_in_night_fight():
		return &""
	# Bina yıkılınca seçili nesne bir kare silinmiş kalabilir.
	var id := hint_for(p.current_target, p) if is_instance_valid(p.current_target) else &""
	return id if id != &"" and not HintStore.is_seen(id) else &""

## Nesnenin kontrol ipucusu. Kilitli nesnede yoktur: engeli kendi istemi söyler.
static func hint_for(t: Interactable, actor: Node) -> StringName:
	if t is ResourcePickup:
		return GATHER
	if t.pay_cost(actor).is_empty():
		return &""
	if t is BuildSite:
		return PAY if (t as BuildSite).desk_research() == null else &""  # balon kendisi anlatır
	if t is Survivor:
		return CAMP
	return STAND if t is RoleStand and (t as RoleStand).to_role == Const.ROLE_SOLDIER else &""

## Ekrandaki ipucu bir nesneyi anlatıyor ama lider artık öyle bir nesnenin yanında değil.
func _left_object() -> bool:
	if not OBJECT_HINTS.has(_shown):
		return false
	var p := _leader()
	return p == null or not is_instance_valid(p.current_target) or hint_for(p.current_target, p) != _shown

func _leader() -> Player:
	return get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player if is_inside_tree() else null

## Yürüme ve koşma: yapılınca ipuçları düşer; hiç yürümeyene hareket, uzun süre koşmayana koşu ipucusu çıkar.
func _track_leader(delta: float) -> void:
	var p := _leader()
	if p == null:
		return
	_walked += absf(p.velocity.x) * delta
	if p.is_running:
		mark_done(RUN)
	if _walked >= walked_enough:
		mark_done(MOVE)
	if _walked >= run_after:
		request_hint(RUN)
	_wait += delta
	if _wait >= first_delay and StoryState.chapter <= max_chapter:
		request_hint(MOVE)

## Sahne kurulurken kaçmış olabilecek ilk değerler.
func _sync() -> void:
	var gun := PlayerGun.of(_leader())
	if gun != null:
		_last_ammo = gun.total()
	_check_orders()
	var hud := _hud()
	if hud != null:
		hud.unlocks.changed.connect(_check_gauges)
		hud.band_changed.connect(_on_band_changed)
		hud.quest_line_reminded.connect(func() -> void: request_hint(GOAL))
		hud.revealed.connect(func() -> void: mark_done(GOAL))
	_check_gauges()
	_check_horde()

func _on_ammo_changed(total: int, _capacity: int) -> void:
	if total < _last_ammo:
		mark_done(FIRE)
	_last_ammo = total

## Emir düğmesinin iki ipucusu: köylüler için düğme belirince (Karargâh kurulunca), askerler için ilk askerle.
func _check_orders() -> void:
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager if is_inside_tree() else null
	if um == null:
		return
	if not um.called().is_empty():
		mark_done(CALL)
	if not um.escorts().is_empty():
		mark_done(ORDER)
	elif not um.get_units(Const.ROLE_SOLDIER).is_empty():
		request_hint(ORDER)
	elif um.can_order():
		request_hint(CALL)

## Gece dövüşünde ateş ipucundan başkası görünmez; ekrandaki gizlenir, sıradakiler bekler.
func _is_fight_quiet() -> bool:
	var p := _leader()
	if p == null or not p.is_in_night_fight():
		return false
	return not (_shown == FIRE and (_panel.visible or _held)) and near_hint() != FIRE

## Telsiz ya da ses kaydı altyazısı aynı yere çizilir: o sürerken ipucu gizlenir, süresi işlemez.
func _is_subtitle_on() -> bool:
	var rp := get_tree().get_first_node_in_group(RecordingPlayer.GROUP) as RecordingPlayer if is_inside_tree() else null
	return rp != null and rp.is_playing()

## Ekrandaki ipucunu gizler, sonra geri gelsin diye saklar. Altyazı açılınca `RecordingPlayer` aynı anda çağırır:
## ipucu bir kare bile (ya da oyun duraklıyken) yarı saydam kutunun altında okunmaz.
func hold() -> void:
	if _panel.visible:
		_panel.visible = false
		_held = true

func _process(delta: float) -> void:
	_tick(delta)
	var hud := _hud()
	if hud != null:
		hud.set_hint_on(_panel.visible)
	_panel.modulate.a = clampf(_left / maxf(fade_time, 0.01), 0.0, 1.0)

## Ekranda bildirim var mı: aynı satırı kullanır, kaybolana kadar ipucu bekler.
func _is_notice_on() -> bool:
	var hud := _hud()
	return hud != null and hud.is_visible_in_tree() and hud.notice_count() > 0

func _tick(delta: float) -> void:
	_refused = null
	if _is_subtitle_on() or _is_fight_quiet() or _is_notice_on():
		hold()
		return
	if _held:
		_held = false
		if near_hint() == FIRE and _is_context(_shown):
			_queue.append(_shown)
		elif near_hint() != FIRE:
			_left = maxf(_left, min_after_hold)
			_panel.visible = true
			layout.call_deferred()
	# Oyun duraklıyken ya da bir pencere açıkken _process zaten çalışmaz (duraklatılabilir düğüm).
	if GameState.is_game_over:
		return
	_track_leader(delta)
	var id := near_hint()
	var passing := id != FIRE and id != &"" and absf(_leader().velocity.x) > _leader().gun.config.stand_speed
	_near_time = _near_time + delta * (passing_rate if passing else 1.0) if id == _near else 0.0
	_near = id
	var near_ready := _near != &"" and _near_time >= near_delay
	if _panel.visible:
		layout()
		_shown_for += delta
		_left -= delta
		_away = _away + delta if _left_object() else 0.0
		if _away >= leave_delay:
			_left = minf(_left, min_read - _shown_for)
		if _left <= 0.0:
			_panel.visible = false
			_ctx_wait = context_delay
		elif near_ready and (_near == FIRE or _shown_for >= min_read):
			# Yarıda kalan olay ipucu sonra yeniden çıkar.
			if _is_context(_shown):
				_queue.append(_shown)
			show_hint(_near)
	elif near_ready:
		show_hint(_near)
	elif not _queue.is_empty():
		_ctx_wait -= delta
		if _ctx_wait <= 0.0:
			var next: StringName = _queue.pop_front()
			# Sırada beklerken günü geçen duyuru gösterilmez; sonraki büyük dalgada yeniden istenir.
			if next != HORDE or _is_horde_tomorrow():
				show_hint(next)

func show_hint(id: StringName) -> void:
	UiStyle.set_key(_label, hint_text(id))
	HintStore.mark_seen(id)
	_shown = id
	_shown_for = 0.0
	_away = 0.0
	_left = show_time
	_panel.visible = true
	layout()
	layout.call_deferred()

static func _is_context(id: StringName) -> bool:
	return CONTEXT_HINTS.any(func(h: Array) -> bool: return h[0] == id)

static func hint_text(id: StringName) -> String:
	for h: Array in HINTS + CONTEXT_HINTS:
		if h[0] == id:
			return h[1]
	return ""

# --- Sıra ---
## İpucunu sıraya koyar (görülmüşse ya da zaten sıradaysa yok sayılır). Kontrol ipuçları olay ipuçlarının önündedir.
func request_hint(id: StringName) -> bool:
	if _queue.has(id) or HintStore.is_seen(id) or hint_text(id) == "":
		return false
	if _queue.is_empty():
		_ctx_wait = context_delay
	if _is_context(id):
		_queue.append(id)
	else:
		_queue.push_front(id)
	return true

func queued_hints() -> Array[StringName]:
	return _queue.duplicate()

## Moral ipucu ilk düşüşte çıkar (kademe değişmesini beklemez, yükselişte çıkmaz): oyuncu nedenini o an merak eder.
## İlk günlerde yalnız düşük kademeye inerse: o günler sade kalır.
func _on_morale_changed(value: float, tier: StringName) -> void:
	var is_drop := value < _morale - 0.01 and not SaveManager.is_loading()
	_morale = value
	if is_drop and (DayNightManager.day >= morale_from_day or tier == Settlement.TIER_LOW):
		request_hint(&"morale")

func _on_building_completed(b: Node) -> void:
	_check_orders()
	if b is AmmoWorkshop:
		request_hint(AMMO)

func _on_weather(kind: StringName) -> void:
	if kind != Weather.CLEAR and _is_gauge_shown(HudUnlocks.WEATHER):
		request_hint(&"weather")

## İpucunun anlattığı gösterge ekranda mı (HUD'suz sahnede hep).
func _is_gauge_shown(key: StringName) -> bool:
	var hud := _hud()
	return hud == null or hud.unlocks.is_shown(key)

## Gösterge sonradan belirince bekleyen ipucusu istenir.
func _check_gauges() -> void:
	_on_weather(Weather.current)
	_on_weather(Weather.forecast)

func _is_horde_tomorrow() -> bool:
	var wm := get_tree().get_first_node_in_group(WaveManager.GROUP) as WaveManager if is_inside_tree() else null
	return wm != null and not DayNightManager.is_night() and not wm.is_big_tonight() and wm.is_big_tomorrow()

## Büyük dalganın bir gün öncesi: bir kez yazıyla da söylenir, öbür olay ipuçlarının önüne geçer.
func _check_horde() -> void:
	if _is_horde_tomorrow() and request_hint(HORDE):
		_queue.erase(HORDE)
		_queue.push_front(HORDE)

## Gündüz yerde silah varsa ya da kaçan biri kampta bekliyorsa ne yapılacağını bir kez anlatır.
func _check_losses() -> void:
	if not is_inside_tree() or DayNightManager.is_night():
		return
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um != null and not um.weapons().is_empty():
		request_hint(WEAPON)
	if NightPrep.camp_people(get_tree(), false).any(func(i: Interactable) -> bool: return (i as Survivor).returning):
		request_hint(REFUGEE)

func _on_target_changed(target: Node) -> void:
	if is_instance_valid(_target) and _target.interacted.is_connected(_on_target_used):
		_target.interacted.disconnect(_on_target_used)
	_target = target as Interactable if is_instance_valid(target) else null
	if _target != null:
		_target.interacted.connect(_on_target_used)
	if target != null and is_instance_valid(target) and target.is_in_group(SecretRoom.GROUP):
		request_hint(&"secret")

## Bedel ödendikten sonra nesnenin ipucusu değişir (kurulan nokta, işe alınan kişi): türüne bakılır.
func _on_target_used(_actor: Node) -> void:
	if _refused == _target:
		return
	if _target is ResourcePickup:
		mark_done(GATHER)
	elif _target is BuildSite:
		mark_done(PAY)
	elif _target is Survivor:
		mark_done(CAMP)
		if (_target as Survivor).returning:
			mark_done(REFUGEE)
	elif _target is DroppedWeapon:
		mark_done(WEAPON)
	elif _target is RoleStand and (_target as RoleStand).to_role == Const.ROLE_SOLDIER:
		mark_done(STAND)

func _check_population() -> void:
	if is_inside_tree() and Settlement.population() >= Settlement.population_cap():
		request_hint(&"population")

## Y1: dil değişince görünen ipucu yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if _panel.visible:
			layout.call_deferred()

func is_showing() -> bool:
	return _panel.visible

## Ekrandaki ipucu (yoksa &"").
func current_id() -> StringName:
	return _shown if is_showing() else &""

func current_text() -> String:
	return _label.text
