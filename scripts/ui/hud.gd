class_name Hud
extends Control
## Ana oyun ekranı bilgileri (GDD 15.1): gün, saat, gündüz/gece, 6 kaynak (kapasiteyle), oyuncu canı,
## bulunulan bölge, aktif ana görev satırı ve kısa bildirim satırı. B1 (Aşama 9): durum satırı (moral simgesi
## ve değeri, bugünün havası → yarının tahmini, nüfus/sınır), ekran kenarında gece dalgasının yön okları ve
## enfeksiyon, ekipman, gizli oda, nüfus sınırı, hava uyarısı, çanta teslimi bildirimleri. Sol üst köşede durur; sağ üstte
## A'nın menü butonu, alt köşelerde kontroller var. Görev satırı: etkin hedef ve ilerlemesi
## ("Kasaba'da 3 kişiyi kurtar 1/3"); görev başlayınca/bitince kısa bildirim.

## Gösterilecek kaynaklar (iki satır, satırda RES_PER_ROW kaynak). Listeden çıkarılan gizlenir.
@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD,
		Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL]
## Mühimmat bu değerin altına inince uyarı renginde görünür.
@export var ammo_low_threshold := 10
## Bildirim satırlarının ekranda kalma süresi (sn) ve en çok kaç satır görüneceği.
@export var notice_duration := 4.0
@export var max_notices := 3
## Güvenli alandan sonra kenar boşluğu (A'nın kontrolleriyle aynı).
@export var edge_margin := 12.0
## X1: evre adı ("Gündüz"/"Gece") ikonun yanında yazı olarak da gösterilsin mi (varsayılan: yalnız ikon).
@export var show_phase_name := false
## Sade görünüm: ince, yarı saydam iki satır (üstte zaman, can, moral, nüfus; altta kaynaklar ve bölge),
## görev satırı panelin dışında. Kaynaklarda yalnız miktar yazar (dolu depo lamba renginde); "miktar/kapasite"
## ve can sayısı yönetim ekranındadır. false: eski kutulu, beş satırlı görünüm.
@export var compact := true

var _panel: PanelContainer
var _day_label: Label
var _clock_label: Label
var _phase_icon: TextureRect
var _phase_label: Label
var _hp_icon: TextureRect
var _res_icons: Dictionary = {}
var _night := false
var _res_labels: Dictionary = {}
var _hp_fill: ColorRect
var _hp_label: Label
var _ammo_label: Label
var _hp_back: ColorRect
var _region_label: Label
var _quest_label: Label
var _quest_dirty := false
var _notice_box: VBoxContainer
# B1: durum satırı
var _status_row: HBoxContainer
var _morale_icon: TextureRect
var _morale_label: Label
var _weather_icon: TextureRect
var _forecast_icon: TextureRect
var _pop_icon: TextureRect
var _pop_label: Label
## Gece dalgasının yönünü gösteren kenar okları.
var wave_arrows: WaveArrows
## Görev hedefinin yönünü gösteren kenar oku.
var quest_arrow: QuestArrow
## Karargâh dövülürken ekran dışındaysa can çubuğu.
var hq_alarm: HqAlarm
var _pop_full := false
## İlk okuma bitti mi (ilk okumada "sınır doldu" bildirimi verilmez).
var _status_ready := false
## Görünen bildirimler: {label: Label, left: float}
var _notices: Array[Dictionary] = []
const GROUP := &"hud"
const HP_BAR_SIZE := Vector2(48, 8)
## Kaynak sayısının sabit genişliği ("999/999" sığar; sütunlar kaymaz).
const RES_LABEL_WIDTH := 36.0
const RES_PER_ROW := 3
const COMPACT_RES_WIDTH := 20.0
const QUEST_LINE_WIDTH := 240.0
## B1: moral sayısının sabit genişliği ("100").
const STATUS_NUM_WIDTH := 18.0
## Moral kademesi → ikon adı ve renk; hava türü → ikon adı.
const MORALE_ICONS := {&"low": &"morale_low", &"normal": &"morale_normal", &"high": &"morale_high"}
const WEATHER_ICONS := {&"clear": &"weather_clear", &"rain": &"weather_rain", &"fog": &"weather_fog"}

var _health := 0.0
var _max_health := 1.0
var _ammo_total := 0
var _last_clock := ""

## Sade görünümde etikette kısa metin yazar; erişimciler tam metni buradan verir.
var _res_full := {}
## Deposu dolu diye bildirilmiş kaynaklar.
var _full_stores := {}
const STORE_REARM := 0.8
var _region_full := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(GROUP)
	theme = UiStyle.make_theme()
	_build()
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.player_ammo_changed.connect(_on_ammo_changed)
	EventBus.player_died.connect(func() -> void: notify(tr("Düştün! Birazdan Karargâh'ta ayağa kalkacaksın"), UiStyle.BAD))
	EventBus.player_revived.connect(_on_player_revived)
	EventBus.resource_capacity_changed.connect(func(type: StringName, _c: int) -> void: _refresh_resource(type))
	EventBus.region_entered.connect(_on_region_entered)
	EventBus.region_unlocked.connect(_on_region_unlocked)
	EventBus.food_distributed.connect(_on_food_distributed)
	EventBus.cache_opened.connect(_on_cache_opened)
	EventBus.obstacle_cleared.connect(_on_obstacle_cleared)
	EventBus.unit_injured.connect(_on_unit_injured)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.interaction_denied.connect(func(_t: Node, reason: String) -> void: notify(reason, UiStyle.WARN))
	EventBus.quest_started.connect(_on_quest_started)
	EventBus.quest_progressed.connect(func(_q: StringName, _p: int, _g: int) -> void: refresh_quest())
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.quest_failed.connect(func(_q: StringName) -> void: refresh_quest())
	# İlk gece hazırlığının metni yapılan işe ve stoğa göre değişir (`NightPrep`).
	EventBus.resource_changed.connect(func(_t: StringName, _a: int) -> void: _queue_quest_refresh())
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: _queue_quest_refresh())
	EventBus.survivor_rescued.connect(func(_u: Node) -> void: _queue_quest_refresh())
	# Yüklenen görevler için olay yayılmaz.
	EventBus.load_completed.connect(func(_ok: bool) -> void: refresh_quest())
	# B1: Aşama 9 durum satırı ve bildirimleri
	EventBus.morale_changed.connect(_on_morale_changed)
	EventBus.weather_changed.connect(func(_k: StringName) -> void: refresh_weather())
	EventBus.weather_forecast_changed.connect(_on_forecast_changed)
	EventBus.population_cap_changed.connect(func(_c: int) -> void: refresh_population())
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: refresh_population())
	EventBus.unit_spawned.connect(func(_u: Node) -> void: refresh_population.call_deferred())
	EventBus.survivor_rescued.connect(func(_u: Node) -> void: refresh_population.call_deferred())
	EventBus.unit_infected.connect(_on_unit_infected)
	EventBus.unit_cured.connect(_on_unit_cured)
	EventBus.unit_infection_warning.connect(_on_infection_warning)
	EventBus.equipment_found.connect(_on_equipment_found)
	EventBus.secret_found.connect(_on_secret_found)
	EventBus.bag_deposited.connect(_on_bag_deposited)
	EventBus.day_started.connect(func(_d: int) -> void:
		refresh_wave()
		refresh_quest())
	EventBus.night_started.connect(func(_d: int) -> void:
		refresh_wave()
		refresh_quest())
	EventBus.story_chapter_changed.connect(func(_c: int) -> void: refresh_wave())
	EventBus.wave_cleared.connect(_on_wave_cleared)
	# Sinyaller sahne kurulurken kaçmış olabilir: ilk değerleri doğrudan oku.
	for type in shown_resources:
		_refresh_resource(type)
		_check_store_full(type)
	# Önceki sahneden kalmış (silinmiş) bölge başvurusu yok sayılır.
	var cur = RegionManager.current_region
	_show_region(cur if is_instance_valid(cur) else null)
	refresh_quest()
	refresh_status()
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
	var hc := HealthComponent.of(player)
	if hc != null:
		_on_health_changed(hc.health, hc.max_health)
	else:
		_on_health_changed(Balance.PLAYER_MAX_HEALTH, Balance.PLAYER_MAX_HEALTH)
	var gun := PlayerGun.of(player)
	if gun != null:
		_on_ammo_changed(gun.total(), gun.config.ammo_max)
	get_viewport().size_changed.connect(layout)
	layout()
	refresh_time()

func _process(delta: float) -> void:
	refresh_time()
	tick_notices(delta)
	_place_below()

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if compact:
		_panel.add_theme_stylebox_override("panel", UiStyle.flat_box(Color(UiStyle.INK, 0.5), Color(UiStyle.INK, 0.0), 0, 4))
	add_child(_panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2 if compact else 3)
	_panel.add_child(col)

	# Gün, saat, gündüz/gece (X1: güneş/ay ikonu; evre adı ikonun ipucunda)
	var time_row := HBoxContainer.new()
	time_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_theme_constant_override("separation", 4)
	col.add_child(time_row)
	_phase_icon = UiIcons.make_icon(UiIcons.icon(&"day"))
	time_row.add_child(_phase_icon)
	_day_label = UiStyle.make_label(tr("Gün %d") % 1, UiStyle.PAPER)
	time_row.add_child(_day_label)
	_clock_label = UiStyle.make_label("06:00", UiStyle.BONE)
	time_row.add_child(_clock_label)
	_phase_label = UiStyle.make_label(tr("Gündüz"), UiStyle.LAMP)
	_phase_label.visible = show_phase_name
	time_row.add_child(_phase_label)
	# Can: kalp ikonu + çubuk + sayı (aynı satırda, saatin sağında)
	var hp_gap := Control.new()
	hp_gap.custom_minimum_size = Vector2(6, 0)
	hp_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_child(hp_gap)
	_hp_icon = UiIcons.make_icon(UiIcons.icon(&"health"))
	time_row.add_child(_hp_icon)
	_hp_back = ColorRect.new()
	_hp_back.custom_minimum_size = HP_BAR_SIZE
	_hp_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_back.color = UiStyle.INK
	time_row.add_child(_hp_back)
	_hp_fill = ColorRect.new()
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill.position = Vector2(1, 1)
	_hp_fill.size = HP_BAR_SIZE - Vector2(2, 2)
	_hp_back.add_child(_hp_fill)
	_hp_label = UiStyle.make_label("")
	_hp_label.visible = not compact
	time_row.add_child(_hp_label)
	# Liderin üstündeki mermi (şarjör + yedek); stoktaki mermi alt satırdadır.
	time_row.add_child(UiIcons.make_icon(UiIcons.resource_icon(Const.RES_AMMO)))
	_ammo_label = UiStyle.make_label("0")
	_ammo_label.custom_minimum_size = Vector2(STATUS_NUM_WIDTH, 0)
	time_row.add_child(_ammo_label)

	# Kaynaklar: iki satır, 16 px ikon + "miktar/kapasite" (ad ikonun ipucunda; resource_text() adı da verir)
	var res_grid := GridContainer.new()
	res_grid.columns = maxi(shown_resources.size(), 1) if compact else RES_PER_ROW
	res_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_grid.add_theme_constant_override("h_separation", 6 if compact else 8)
	res_grid.add_theme_constant_override("v_separation", 0)
	var res_row := HBoxContainer.new()
	res_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_row.add_theme_constant_override("separation", 8)
	col.add_child(res_row)
	res_row.add_child(res_grid)
	for type in shown_resources:
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 2)
		var tex := UiIcons.resource_icon(type)
		if tex != null:
			var ic := UiIcons.make_icon(tex)
			ic.tooltip_text = UiStyle.resource_name(type)
			ic.set_meta(&"tr_tip", UiStyle.RESOURCE_NAMES.get(type, String(type)))
			box.add_child(ic)
			_res_icons[type] = ic
		else:
			var sw := ColorRect.new()
			sw.custom_minimum_size = Vector2(8, 8)
			sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sw.color = UiStyle.resource_color(type)
			box.add_child(sw)
		var l := UiStyle.make_label("0")
		l.custom_minimum_size = Vector2(COMPACT_RES_WIDTH if compact else RES_LABEL_WIDTH, 0)
		box.add_child(l)
		res_grid.add_child(box)
		_res_labels[type] = l

	_build_status_row(time_row if compact else col)

	# Bölge adı (sade görünümde kaynak satırının sonunda, soluk)
	_region_label = UiStyle.make_label("", UiStyle.STONE_LIGHT if compact else UiStyle.BONE)
	if compact:
		_region_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		res_row.add_child(_region_label)
	else:
		col.add_child(_region_label)

	# Görev satırı (etkin ana görevin hedefi)
	_quest_label = UiStyle.make_label("", UiStyle.LAMP)
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_label.custom_minimum_size = Vector2(QUEST_LINE_WIDTH, 0)
	_quest_label.visible = false
	if compact:
		# Panelin dışında, kutusuz: koyu gölgeli tek satır.
		_add_shadow(_quest_label)
		add_child(_quest_label)
	else:
		col.add_child(_quest_label)

	# Bildirim satırları (panelin altında, kendiliğinden kaybolur)
	_notice_box = VBoxContainer.new()
	_notice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_box.add_theme_constant_override("separation", 1)
	add_child(_notice_box)

	wave_arrows = WaveArrows.new()
	wave_arrows.name = "WaveArrows"
	wave_arrows.warned.connect(_on_wave_warned)
	wave_arrows.wall_alarm.connect(_on_wall_alarm)
	add_child(wave_arrows)
	quest_arrow = QuestArrow.new()
	quest_arrow.name = "QuestArrow"
	add_child(quest_arrow)
	hq_alarm = HqAlarm.new()
	hq_alarm.name = "HqAlarm"
	hq_alarm.raised.connect(_on_hq_alarm)
	add_child(hq_alarm)

## B1: durum satırı: [moral simgesi] değer · [bugün] → [yarın] · [nüfus] n/sınır
## (simge + kısa sayı; ayrıntı yönetim ekranında).
func _build_status_row(col: BoxContainer) -> void:
	_status_row = HBoxContainer.new()
	_status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_row.add_theme_constant_override("separation", 2)
	col.add_child(_status_row)
	_morale_icon = UiIcons.make_icon(UiIcons.icon(&"morale_normal"))
	_status_row.add_child(_morale_icon)
	_morale_label = UiStyle.make_label("60")
	_morale_label.custom_minimum_size = Vector2(STATUS_NUM_WIDTH, 0)
	_status_row.add_child(_morale_label)
	_weather_icon = UiIcons.make_icon(UiIcons.icon(&"weather_clear"))
	_status_row.add_child(_weather_icon)
	_status_row.add_child(UiStyle.make_label("→", UiStyle.STONE_LIGHT))
	_forecast_icon = UiIcons.make_icon(UiIcons.icon(&"weather_clear"))
	_forecast_icon.modulate = Color(1, 1, 1, 0.8)
	_status_row.add_child(_forecast_icon)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_row.add_child(gap)
	_pop_icon = UiIcons.make_icon(UiIcons.icon(&"population"))
	_status_row.add_child(_pop_icon)
	_pop_label = UiStyle.make_label("0/0")
	_pop_label.custom_minimum_size = Vector2(RES_LABEL_WIDTH, 0)
	_status_row.add_child(_pop_label)

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	_panel.position = Vector2(ins.x + edge_margin, ins.y + edge_margin)
	_place_below()

## Görev satırı ve bildirimler panelin altına dizilir (bildirimler görev satırının üstüne binmez).
func _place_below() -> void:
	var below := _panel.position + Vector2(0, _panel.get_combined_minimum_size().y + 3)
	if compact:
		_quest_label.position = below + Vector2(2, 0)
		if _quest_label.visible and _quest_label.text != "":
			below.y += _quest_label.get_combined_minimum_size().y + 2
	_notice_box.position = below

## İpucu ve telsiz altyazısının şeridi: panelin altında, görev satırının sağında, `area`nın sağ kenarına kadar.
func message_band(area: Rect2) -> Rect2:
	var at := Vector2(area.position.x, panel_rect().end.y + 4.0)
	if quest_rect().has_area():
		at.x = quest_rect().end.x + 8.0
	return Rect2(at, (area.end - at).max(Vector2.ZERO))

## `s` boyundaki kutunun şeritteki yeri; görev satırına, bildirimlere ve Karargâh alarmına binmez, altlarına iner.
func message_spot(area: Rect2, s: Vector2) -> Vector2:
	var band := message_band(area)
	var pos := Vector2(minf(maxf(area.position.x + (area.size.x - s.x) * 0.5, band.position.x), area.end.x - s.x), band.position.y)
	var busy: Array[Rect2] = [quest_rect(), notice_rect()]
	if hq_alarm.is_bar_visible():
		busy.append(hq_alarm.bar_rect().grow_side(SIDE_TOP, 16.0))
	for i in busy.size():
		for r in busy:
			if r.has_area() and r.intersects(Rect2(pos, s)):
				pos.y = r.end.y + 4.0
	return pos.round()

## Y1: dil değişince kodla yazılan metinler yenilenir (bildirimler kısa ömürlü, dokunulmaz).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		_night = not DayNightManager.is_night()
		refresh_time()
		var r: Variant = RegionManager.current_region
		_show_region(r if is_instance_valid(r) else null)
		refresh_quest()
		refresh_status()

# --- Güncelleme ---
func refresh_time() -> void:
	var night := DayNightManager.is_night()
	_day_label.text = tr("Gün %d") % DayNightManager.day
	var clock := UiStyle.format_clock(DayNightManager.clock_hours())
	if clock != _last_clock:
		_last_clock = clock
		_clock_label.text = clock
	_phase_label.text = tr("Gece") if night else tr("Gündüz")
	if night != _night or _phase_icon.texture == null:
		_night = night
		_phase_label.add_theme_color_override("font_color", UiStyle.MOON if night else UiStyle.LAMP)
		_phase_icon.texture = UiIcons.icon(&"night" if night else &"day")
		_phase_icon.tooltip_text = _phase_label.text

func _on_resource_changed(type: StringName, _amount: int) -> void:
	_refresh_resource(type)
	_check_store_full(type)

## Köylülerin topladığı bir kaynağın deposu dolunca (bir yük daha sığmıyorsa) bir kez bildirir. Stok kapasitenin
## `STORE_REARM` oranının altına inmeden aynı kaynak yeniden bildirilmez.
func _check_store_full(type: StringName) -> void:
	if not ResourcePickup.CONFIG.types.has(type):
		return
	var cap := ResourceManager.get_capacity(type)
	var full := cap >= 0 and ResourceManager.free_space(type) < ResourcePickup.CONFIG.carry_amount
	if not full:
		if cap < 0 or ResourceManager.get_amount(type) < cap * STORE_REARM:
			_full_stores.erase(type)
		return
	if _full_stores.has(type):
		return
	_full_stores[type] = true
	if _status_ready and not SaveManager.is_loading():
		notify(tr("Depo doldu: %s") % UiStyle.resource_name(type), UiStyle.WARN)

## Kaynak etiketini miktar, kapasite ve duruma göre günceller: kapasite varsa "Odun 12/50"
## (dolu: LAMP renk), mühimmat eşiğin altındaysa uyarı rengi (BAD).
func _refresh_resource(type: StringName) -> void:
	var l: Label = _res_labels.get(type)
	if l == null:
		return
	var amount := ResourceManager.get_amount(type)
	var cap := ResourceManager.get_capacity(type)
	var text := "%d" % amount
	var color := UiStyle.PAPER
	if cap >= 0:
		text += "/%d" % cap
		if amount >= cap:
			color = UiStyle.LAMP
	if type == Const.RES_AMMO and amount < ammo_low_threshold:
		color = UiStyle.BAD
	_res_full[type] = text
	l.text = ("%d" % amount) if compact else text
	l.add_theme_color_override("font_color", color)

## Liderin mermisi: son şarjörde uyarı rengi, bitince kırmızı; ikisinde de bir kez bildirim.
func _on_ammo_changed(total: int, _capacity: int) -> void:
	_ammo_label.text = str(total)
	var c := UiStyle.BAD if total <= 0 else (UiStyle.WARN if total <= PlayerGun.CONFIG.magazine_size else UiStyle.PAPER)
	_ammo_label.add_theme_color_override("font_color", c)
	if total <= 0 and _ammo_total > 0:
		notify(tr("Mermin bitti: Karargâh'ın yanında dolar"), UiStyle.WARN)
	elif total > 0 and total <= PlayerGun.CONFIG.magazine_size and _ammo_total > PlayerGun.CONFIG.magazine_size:
		notify(tr("Mermin azalıyor: Karargâh'ın yanında dolar"), UiStyle.WARN)
	_ammo_total = total

func ammo_text() -> String:
	return _ammo_label.text

func _on_health_changed(current: float, maximum: float) -> void:
	_health = current
	_max_health = maxf(maximum, 0.001)
	var ratio := clampf(_health / _max_health, 0.0, 1.0)
	_hp_fill.size.x = (HP_BAR_SIZE.x - 2.0) * ratio
	_hp_fill.color = UiStyle.GOOD if ratio > 0.6 else (UiStyle.WARN if ratio > 0.3 else UiStyle.BAD)
	_hp_label.text = "%d/%d" % [ceili(_health), int(_max_health)]

# --- B1: durum satırı ---
## Moral, hava, nüfus ve dalga yönünü autoload'lardan yeniden okur.
func refresh_status() -> void:
	_on_morale_changed(Settlement.morale, Settlement.morale_tier())
	refresh_weather()
	refresh_population()
	refresh_wave()

func _on_morale_changed(value: float, tier: StringName) -> void:
	var old: StringName = _morale_icon.get_meta(&"tier") if _morale_icon.has_meta(&"tier") else &""
	_morale_icon.texture = UiIcons.icon(MORALE_ICONS.get(tier, &"morale_normal"))
	_morale_icon.set_meta(&"tier", tier)
	_morale_label.text = "%d" % roundi(value)
	_morale_label.add_theme_color_override("font_color", morale_color(tier))
	_morale_icon.tooltip_text = tr("Moral: %d (%s)") % [roundi(value), morale_tier_name(tier)]
	# Kademe değişince kısa bildirim (ilk okuma hariç).
	if old != &"" and old != tier:
		if tier == Settlement.TIER_LOW:
			notify(tr("Moral düştü: iş ve savaş yavaşladı"), UiStyle.BAD)
		elif tier == Settlement.TIER_HIGH:
			notify(tr("Moral yükseldi: iş ve savaş hızlandı"), UiStyle.GOOD)
		else:
			notify(tr("Moral normale döndü"), UiStyle.PAPER)

static func morale_color(tier: StringName) -> Color:
	match tier:
		&"low":
			return UiStyle.BAD
		&"high":
			return UiStyle.GOOD
	return UiStyle.LAMP

static func morale_tier_name(tier: StringName) -> String:
	match tier:
		&"low":
			return UiStyle.tx("Düşük")
		&"high":
			return UiStyle.tx("Yüksek")
	return UiStyle.tx("Normal")

static func weather_name(kind: StringName) -> String:
	match kind:
		&"rain":
			return UiStyle.tx("Yağmurlu")
		&"fog":
			return UiStyle.tx("Sisli")
	return UiStyle.tx("Açık")

func refresh_weather() -> void:
	_weather_icon.texture = UiIcons.icon(WEATHER_ICONS.get(Weather.current, &"weather_clear"))
	_weather_icon.set_meta(&"kind", Weather.current)
	_weather_icon.tooltip_text = tr("Bugün: %s") % weather_name(Weather.current)
	_forecast_icon.texture = UiIcons.icon(WEATHER_ICONS.get(Weather.forecast, &"weather_clear"))
	_forecast_icon.set_meta(&"kind", Weather.forecast)
	_forecast_icon.tooltip_text = tr("Yarın: %s") % weather_name(Weather.forecast)

## Hava tahmini değişti: tahmini yeniler; yarın yağmur/sis varsa bir gün önceden uyarır (KARARLAR 58).
func _on_forecast_changed(kind: StringName) -> void:
	refresh_weather()
	if kind == Weather.RAIN:
		notify(tr("Yarın yağmur bekleniyor: iş yavaşlar"), UiStyle.MOON)
	elif kind == Weather.FOG:
		notify(tr("Yarın sis bekleniyor: gece askerlerin menzili kısalır"), UiStyle.MOON)

func refresh_population() -> void:
	if not is_inside_tree():
		return
	var pop := Settlement.population()
	var cap := Settlement.population_cap()
	_pop_label.text = "%d/%d" % [pop, cap]
	var full := pop >= cap
	_pop_label.add_theme_color_override("font_color", UiStyle.LAMP if full else UiStyle.PAPER)
	_pop_icon.tooltip_text = tr("Nüfus: %d/%d") % [pop, cap]
	# Sınıra ulaşıldığı an bir kez bildirilir (sınır artınca ya da biri ölünce sıfırlanır).
	if full and not _pop_full and _status_ready:
		notify(tr("Nüfus sınırı doldu (%d/%d): Karargâhı geliştir") % [pop, cap], UiStyle.WARN)
	_pop_full = full

## Dalga yönü oklarını yeniler (`WaveArrows`).
func refresh_wave() -> void:
	_status_ready = true
	wave_arrows.refresh()

func _on_wave_cleared(_day: int) -> void:
	refresh_wave()
	notify(tr("Sürü temizlendi, şafak söküyor") if DayNightManager.is_early_dawn() else tr("Sürü temizlendi"), UiStyle.GOOD)

## Ok akşam ilk belirdiğinde yönü bir kez yazıyla da söyler.
func _on_wave_warned(sides: Array[int]) -> void:
	var text := tr("Gece sürüsü iki yandan gelecek")
	if sides.size() == 1:
		text = tr("Gece sürüsü soldan gelecek") if sides[0] == 0 else tr("Gece sürüsü sağdan gelecek")
	notify(text, UiStyle.WARN)

func _on_wall_alarm(side: int) -> void:
	notify(tr("Sol duvar saldırıda!") if side == 0 else tr("Sağ duvar saldırıda!"), UiStyle.BAD)

func _on_hq_alarm() -> void:
	AudioManager.play_sfx(&"sfx_wave_warning")
	notify(tr("Karargâh saldırıda!"), UiStyle.BAD)

func _on_player_revived(bag_lost: bool) -> void:
	if bag_lost:
		notify(tr("Çantandakiler kayboldu"), UiStyle.WARN)

# --- B1: bildirimler ---
func _on_unit_infected(unit: Node) -> void:
	notify(tr("%s enfekte oldu: doktor ve ilaç gerekli") % UiStyle.unit_label(unit), UiStyle.BAD)

func _on_unit_cured(unit: Node) -> void:
	notify(tr("%s iyileşti") % UiStyle.unit_label(unit), UiStyle.GOOD)

## A1: tedavisiz enfekte birliğin ölümüne `days_left` gün doğumu kaldı.
func _on_infection_warning(unit: Node, days_left: int) -> void:
	if days_left <= 1:
		notify(tr("%s yarın ölecek, ilaç gerekli") % UiStyle.unit_label(unit), UiStyle.BAD)
	else:
		notify(tr("%s %d gün sonra ölecek, ilaç gerekli") % [UiStyle.unit_label(unit), days_left], UiStyle.BAD)

func _on_equipment_found(id: StringName) -> void:
	var data := Equipment.get_data(id)
	notify(tr("Ekipman bulundu: %s") % (tr(data.display_name) if data != null else String(id)), UiStyle.LAMP)
	refresh_wave()

func _on_secret_found(_region_id: StringName, _secret_id: StringName) -> void:
	notify(tr("Gizli oda bulundu"), UiStyle.LAMP)

## A3: çanta depoya boşaldı ("Depoya: +6 Odun, +2 Metal").
func _on_bag_deposited(contents: Dictionary) -> void:
	var parts: PackedStringArray = []
	for type in contents:
		if int(contents[type]) > 0:
			parts.append("+%d %s" % [int(contents[type]), UiStyle.resource_name(StringName(type))])
	if not parts.is_empty():
		notify(tr("Depoya: %s") % ", ".join(parts), UiStyle.GOOD)

# --- Görev ---
## Etkin ana görev (yoksa ilk etkin görev); QuestManager yoksa null.
func _tracked_quest(qm: QuestManager) -> StringName:
	var first: StringName = &""
	for id in qm.active_quests():
		var q := qm.get_quest(id)
		if q != null and q.is_main:
			return id
		if first == &"":
			first = id
	return first

## Görev satırını olayın işi bitince (askıya biri çağrılınca) bir kez yeniler.
func _queue_quest_refresh() -> void:
	if _quest_dirty:
		return
	_quest_dirty = true
	(func() -> void:
		_quest_dirty = false
		refresh_quest()).call_deferred()

## Görev satırını günceller: "<hedef> p/g" (hedef tek adımlıksa yalnız hedef); görev yoksa gizlenir.
func refresh_quest() -> void:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	var id: StringName = _tracked_quest(qm) if qm != null else &""
	quest_arrow.quest_id = id
	quest_arrow.refresh()
	if id == &"":
		_quest_label.visible = false
		_quest_label.text = ""
		return
	var q := qm.get_quest(id)
	var p := qm.progress(id)
	var text: String = String(p.get("description", ""))
	if text == "":
		text = q.title if q != null else String(id)
	_quest_label.text = tr("Görev: %s") % QuestPage.objective_progress_text(tr(text), int(p.get("progress", 0)), int(p.get("goal", 1)))
	_quest_label.visible = true
	if compact and _panel != null:
		layout()

func _on_quest_started(id: StringName) -> void:
	refresh_quest()
	notify(tr("Yeni görev: %s") % _quest_title(id), UiStyle.LAMP)

func _on_quest_completed(id: StringName) -> void:
	refresh_quest()
	notify(tr("Görev tamamlandı: %s") % _quest_title(id), UiStyle.GOOD)

func _quest_title(id: StringName) -> String:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	var q := qm.get_quest(id) if qm != null else null
	return tr(q.title) if q != null and q.title != "" else String(id)

func quest_text() -> String:
	return _quest_label.text if _quest_label.visible else ""

# --- Bölge ve bildirimler ---
func _on_region_entered(region: Node) -> void:
	_show_region(region as Region)

func _show_region(region: Region) -> void:
	_region_label.visible = region != null
	_region_full = (tr("Bölge: %s") % tr(region.display_name)) if region != null else ""
	if region != null:
		_region_label.text = tr(region.display_name) if compact else _region_full

func _on_region_unlocked(region: Node) -> void:
	var r := region as Region
	notify(tr("Bölge açıldı: %s") % (tr(r.display_name) if r != null else "?"), UiStyle.LAMP)

func _on_food_distributed(fed: int, hungry: int) -> void:
	if hungry > 0:
		notify(tr("Yiyecek yetmedi: %d kişi aç kaldı") % hungry, UiStyle.BAD)
	elif fed > 0:
		notify(tr("Yiyecek dağıtıldı: %d kişi doydu") % fed, UiStyle.GOOD)

func _on_cache_opened(_cache: Node, loot: Dictionary) -> void:
	var parts: PackedStringArray = []
	for type in loot:
		parts.append("+%d %s" % [int(loot[type]), UiStyle.resource_name(StringName(type))])
	notify(tr("Depo açıldı: %s") % (", ".join(parts) if not parts.is_empty() else tr("boş")), UiStyle.WARN)

func _on_obstacle_cleared(obstacle: Node) -> void:
	var n = obstacle.get("display_name") if obstacle != null else null
	notify(tr("Engel temizlendi: %s") % tr(n) if n is String and n != "" else tr("Engel temizlendi"), UiStyle.GOOD)

func _on_unit_injured(unit: Node) -> void:
	notify(tr("%s yaralandı") % _unit_name(unit), UiStyle.WARN)

func _on_unit_died(unit: Node) -> void:
	notify(tr("%s öldü") % _unit_name(unit), UiStyle.BAD)

static func _unit_name(unit: Node) -> String:
	var role = unit.get("role") if unit != null else null
	return UiStyle.role_name(role) if role is StringName else UiStyle.tx("Birlik")

## Kısa, kendiliğinden kaybolan bildirim satırı ekler. Aynı metin zaten görünüyorsa yalnızca süresini yeniler.
func notify(text: String, color: Color = UiStyle.PAPER) -> void:
	for n in _notices:
		if (n.label as Label).text == text:
			n.left = notice_duration
			return
	var l := UiStyle.make_label(text, color)
	_add_shadow(l)
	_notice_box.add_child(l)
	_notices.append({"label": l, "left": notice_duration})
	while _notices.size() > maxi(max_notices, 1):
		_remove_notice(0)

## Kutusuz yazı açık gökyüzünde de okunsun.
static func _add_shadow(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(UiStyle.INK, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)

## Bildirim sürelerini ilerletir (_process çağırır; testler de doğrudan çağırabilir).
func tick_notices(delta: float) -> void:
	var i := _notices.size() - 1
	while i >= 0:
		_notices[i].left -= delta
		if _notices[i].left <= 0.0:
			_remove_notice(i)
		i -= 1

func _remove_notice(index: int) -> void:
	var l: Label = _notices[index].label
	_notices.remove_at(index)
	_notice_box.remove_child(l)
	l.queue_free()

## Testler için: gösterilen metinler.
func resource_text(type: StringName) -> String:
	var l: Label = _res_labels.get(type)
	return "%s %s" % [UiStyle.resource_name(type), String(_res_full.get(type, l.text))] if l != null else ""

## X1: kaynağın ikon düğümü (yoksa null).
func resource_icon_node(type: StringName) -> TextureRect:
	return _res_icons.get(type)

func phase_icon() -> TextureRect:
	return _phase_icon

func health_icon() -> TextureRect:
	return _hp_icon

## Testler için: HUD'daki dolu ikon sayısı.
func icon_count() -> int:
	return UiIcons.count_icons(_panel)

func day_text() -> String:
	return _day_label.text

func clock_text() -> String:
	return _clock_label.text

func phase_text() -> String:
	return _phase_label.text

func health_text() -> String:
	return _hp_label.text

func health_ratio() -> float:
	return clampf(_health / _max_health, 0.0, 1.0)

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.get_combined_minimum_size())

## Görev satırının yeri (gizliyken alansız).
func quest_rect() -> Rect2:
	if not _quest_label.visible or not compact:
		return Rect2()
	return Rect2(_quest_label.position, _quest_label.get_combined_minimum_size())

func region_text() -> String:
	return _region_full if _region_label.visible else ""

func notice_count() -> int:
	return _notices.size()

func notice_text(index: int) -> String:
	return (_notices[index].label as Label).text

func resource_color_now(type: StringName) -> Color:
	var l: Label = _res_labels.get(type)
	return l.get_theme_color("font_color") if l != null else Color.TRANSPARENT

# --- B1: testler için ---
func morale_text() -> String:
	return _morale_label.text

func morale_tier_shown() -> StringName:
	return _morale_icon.get_meta(&"tier", &"")

func weather_shown() -> StringName:
	return _weather_icon.get_meta(&"kind", &"")

func forecast_shown() -> StringName:
	return _forecast_icon.get_meta(&"kind", &"")

func population_text() -> String:
	return _pop_label.text

func wave_sides_shown() -> Array[int]:
	return wave_arrows.sides()

func status_row() -> HBoxContainer:
	return _status_row

func notice_rect() -> Rect2:
	return Rect2(_notice_box.position, _notice_box.get_combined_minimum_size())
