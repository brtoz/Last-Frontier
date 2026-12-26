class_name Hud
extends Control
## Ana oyun ekranı bilgileri (GDD 15.1, KARARLAR 118). Sol üstte kutusuz tek ince satır: odun, metal, yiyecek.
## Gerisi yalnız gerektiğinde görünür: can eksikken; liderin mermisi azalınca ya da silah kullanılırken; nüfus değişince
## ya da Karargâh'ın yanında; mermi/ilaç/yakıt göstergesi ilk açılınca, stoğu değişince, azalınca ya da
## yanındaki iş isterken; gün ve hava sabah;
## büyük dalga duyurusu bir gün önce sabah, büyük günde akşama kadar; kalan zombi gece. Görev satırı yazıldıktan
## `quest_show_sec` sonra solar; bildirim varken yerini ona bırakır. Satıra dokunmak (`reveal`) hepsini birkaç saniye gösterir; aynı bilgiler yönetim
## ekranında da durur. Sonradan açılanlar `HudUnlocks`'tadır, moral yalnız yönetim ekranındadır.
## Yazılı bildirim (`notify`) yalnız kayıp, görev ve oyuncunun yapabileceği bir şey olduğunda çıkar.
## Ekran kenarında gece dalgasının ve görev hedefinin okları (`WaveArrows`, `QuestArrow`), Karargâh alarmı (`HqAlarm`).

## Görev satırının ya da bildirimlerin yeri değişti; aynı şeritteki ipucu hemen yer değiştirir (`HintOverlay`).
signal band_changed
## Kaçırılan hedef satırı yeniden gösterilip söndü (`HintOverlay` satırın nasıl açılacağını bir kez söyler); oyuncu
## göstergeleri kendi açtı.
signal quest_line_reminded
signal revealed

## Gösterilecek kaynaklar, sırasıyla. `HudUnlocks.KEYS` içindekiler ancak açılınca görünür.
@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD,
		Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL]
## Mermi (yeni silahın ve geliştirmenin bedeli) bu değerin altına inince uyarı renginde görünür; asker varsa bir kez bildirilir.
@export var ammo_low_threshold := HudUnlocks.AMMO_LOW
## Liderin canı bu oranın altına inince çubuk kırmızıdır ve bir kez bildirilir.
@export_range(0.0, 1.0) var health_low_ratio := 0.3
## Aynı hedefin yönlendirme metni (yapılan işe ve kaynağa göre) değişince satır bu kadar sn aynı kalan metne geçer,
## yazılan metin de en az `quest_min_sec` durur: ödeme sırasında bir an görünüp değişen satır yazılmaz. Hedefin
## kendisi, gün ya da gece değişince beklenmez.
@export var quest_settle_sec := 0.5
@export var quest_min_sec := 1.0
## Can bu orana çıkınca azalma bildirimi yeniden kurulur.
@export_range(0.0, 1.0) var health_rearm_ratio := 0.6
## Bildirimin ekranda kalma süresi (sn).
@export var notice_duration := 4.0
## Sırada en çok kaç bildirim bekler; ekranda her zaman yalnız biri durur.
@export var max_notices := 3
## Arkasında bekleyen varsa bildirimin ekranda kaldığı süre (sn).
@export var notice_min_sec := 1.8
## Değişen göstergenin, dokununca açılan satırın ve görev satırının ekranda kaldığı süre (sn).
@export var change_show_sec := 5.0
@export var reveal_sec := 6.0
@export var quest_show_sec := 7.0
## Yazılar arka arkaya dizilmesin: bildirim ya da ipucu bitince görev satırı bu kadar bekler; ilk `quest_talk_days`
## günden sonra aynı görevin değişen yönlendirmesi ancak bu kadar sonra yeniden belirir (ok ve dokununca açılan satır
## her zaman günceldir); araya giren yazıdan önce bu kadar okunmuşsa geri gelmez (sn).
@export var line_gap_sec := 1.5
@export var quest_talk_days := 3
@export var quest_repeat_sec := 20.0
@export var quest_read_sec := 3.0
## İlk `quest_talk_days` günün gündüzünde hedef değişmeden bu kadar geçince satır kendiliğinden yeniden belirir (sn).
@export var quest_remind_sec := 22.0
## Lider Karargâh'a bu kadar yakınken nüfus görünür (px).
@export var population_near := 90.0
## Dokunma alanının en az boyu (px).
@export var touch_min := 44.0
## Güvenli alandan sonra kenar boşluğu (A'nın kontrolleriyle aynı).
@export var edge_margin := 12.0
## Gün numarasının sabah ekranda kaldığı süre (sn).
@export var day_show_sec := 5.0
## Sabah önce gün numarası bu kadar durur, sonra yerini havaya bırakır (sn).
@export var day_first_sec := 2.4

var _panel: PanelContainer
var _day_label: Label
var _phase_icon: TextureRect
var _day_box: HBoxContainer
var _day_left := 0.0
var _left_box: HBoxContainer
var _left_icon: TextureRect
var _left_label: Label
var _horde_box: HBoxContainer
var _horde_when: Label
var _horde_icon: TextureRect
var _horde_label: Label
var _hp_icon: TextureRect
var _res_icons: Dictionary = {}
var _res_labels: Dictionary = {}
var _res_boxes: Dictionary = {}
var _hp_fill: ColorRect
var _ammo_label: Label
var _hp_back: ColorRect
var _quest_label: Label
var _quest_dirty := false
## Görev satırında yazan hedef metni (süslenmemiş); koşulu zamanla değişen metin `POLL_SEC`'te bir yoklanır.
var _quest_desc := ""
## Yazılmayı bekleyen metin, ne kadardır aynı olduğu ve satırdaki metnin yaşı.
var _quest_next := ""
var _quest_next_for := 0.0
var _quest_age := 0.0
var _poll := 0.0
var _notice_box: VBoxContainer
var _weather_box: HBoxContainer
## Son okunan moral kademesi (&"": daha okunmadı).
var _morale_tier: StringName = &""
var _weather_icon: TextureRect
var _forecast_arrow: Label
var _forecast_icon: TextureRect
var _pop_icon: TextureRect
var _pop_label: Label
## Sonradan açılan göstergeler.
var unlocks: HudUnlocks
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
## Göstergelerin kalan görünme süresi (sn): kaynak türü, `LEADER_AMMO`, `POPULATION`.
var _show_left := {}
## Yeni açılan, daha gösterilmemiş göstergeler (küme).
var _new_gauges := {}
var _reveal_left := 0.0
var _quest_left := 0.0
var _quest_quiet := 0.0
## Bekleme süresinde değişen yönlendirme: süre dolunca gösterilir.
var _quest_pending := false
## Satırın görünmediği süre ve şu anki gösterimin hatırlatma olup olmadığı.
var _quest_idle := 0.0
var _quest_reminding := false
var _quest_night := false
var _line_gap := 0.0
var _hp_box: HBoxContainer
var _gun_box: HBoxContainer
var _pop_box: HBoxContainer
var _top_row: HBoxContainer
var _second_row: HBoxContainer
var _more_row: HBoxContainer
var _hint_on := false
var _horde_state: StringName = &""
const LEADER_AMMO := &"leader_ammo"
const POPULATION := &"population"
const QUEST_FADE := 0.6
const GROUP := &"hud"
const POLL_SEC := 0.25
const HP_BAR_SIZE := Vector2(48, 8)
## Kaynak ve nüfus sayılarının sabit genişliği (sütunlar kaymaz).
const RES_LABEL_WIDTH := 20.0
const POP_LABEL_WIDTH := 36.0
## Üst satırdaki sayının sabit genişliği ("18").
const STATUS_NUM_WIDTH := 18.0
## Moral kademesi → ikon adı (yönetim ekranı); hava türü → ikon adı.
const MORALE_ICONS := {&"low": &"morale_low", &"normal": &"morale_normal", &"high": &"morale_high"}
const WEATHER_ICONS := {&"clear": &"weather_clear", &"rain": &"weather_rain", &"fog": &"weather_fog"}

var _health := 0.0
var _max_health := 1.0
var _ammo_total := 0

## Etikette yalnız miktar yazar; erişimciler "miktar/kapasite" metnini buradan verir.
var _res_full := {}
## Deposu dolu diye bildirilmiş kaynaklar.
var _full_stores := {}
const STORE_REARM := 0.8
const AMMO_WORKSHOP := "ammo_workshop"
## Azalan mermi bildirildi mi (stok eşiğin iki katına çıkınca yeniden kurulur).
var _ammo_warned := false
## Liderin azalan canı bildirildi mi (can `health_rearm_ratio`'ya çıkınca ya da lider kalkınca yeniden kurulur).
var _health_warned := false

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
	EventBus.region_unlocked.connect(_on_region_unlocked)
	EventBus.food_distributed.connect(_on_food_distributed)
	EventBus.unit_injured.connect(_on_unit_injured)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.unit_disarmed.connect(func(_u: Node) -> void: notify(tr("Asker silahını düşürdü, içeri kaçıyor"), UiStyle.BAD))
	EventBus.unit_fled.connect(func(u: Node) -> void: notify(tr("%s kampa kaçtı") % _unit_name(u), UiStyle.BAD))
	EventBus.survivor_sent_to_camp.connect(func(_s: Node) -> void: notify(tr("Kampa gitti: yer açılınca oradan işe al"), UiStyle.LAMP))
	EventBus.cache_opened.connect(_on_cache_opened)
	EventBus.interaction_denied.connect(func(_t: Node, reason: String) -> void: notify(reason, UiStyle.WARN))
	EventBus.supply_arrived.connect(func(big: bool) -> void:
		notify(tr("Büyük ikmal geldi: Karargâh'ın yanında bekliyor") if big else tr("Telsiz ikmali geldi: Karargâh'ın yanında bekliyor"), UiStyle.GOOD))
	EventBus.supply_left.connect(func() -> void: notify(tr("İkmal beklemedi, gitti"), UiStyle.WARN))
	EventBus.supply_delivered.connect(_on_supply_delivered)
	EventBus.milestone_bonus_chosen.connect(_on_bonus_chosen)
	EventBus.milestone_reached.connect(func(m: StringName) -> void:
		notify(tr("Dış duvarlar tamam: bir bonus hakkın var") if m == MilestoneManager.OUTER
				else tr("Karargâh büyüdü: bir bonus hakkın var"), UiStyle.GOOD))
	EventBus.quest_started.connect(_on_quest_started)
	EventBus.quest_progressed.connect(func(_q: StringName, _p: int, _g: int) -> void: refresh_quest())
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.quest_failed.connect(func(_q: StringName) -> void: refresh_quest())
	# İlk gece hazırlığının metni yapılan işe ve stoğa göre değişir (`NightPrep`).
	EventBus.resource_changed.connect(func(_t: StringName, _a: int) -> void: _queue_quest_refresh())
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: _queue_quest_refresh())
	EventBus.survivor_rescued.connect(func(_u: Node) -> void: _queue_quest_refresh())
	# Yüklenen görevler için olay yayılmaz.
	EventBus.load_completed.connect(func(_ok: bool) -> void:
		refresh_wave()
		refresh_quest())
	EventBus.morale_changed.connect(_on_morale_changed)
	EventBus.weather_changed.connect(func(_k: StringName) -> void: refresh_weather())
	EventBus.weather_forecast_changed.connect(func(_k: StringName) -> void: refresh_weather())
	EventBus.population_cap_changed.connect(func(_c: int) -> void: refresh_population())
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: refresh_population())
	EventBus.unit_spawned.connect(func(_u: Node) -> void: refresh_population.call_deferred())
	EventBus.survivor_rescued.connect(func(_u: Node) -> void: refresh_population.call_deferred())
	EventBus.unit_infected.connect(_on_unit_infected)
	EventBus.unit_infection_warning.connect(_on_infection_warning)
	EventBus.day_started.connect(func(_d: int) -> void:
		show_day()
		refresh_wave()
		refresh_quest())
	EventBus.night_started.connect(func(_d: int) -> void:
		refresh_wave()
		refresh_quest())
	EventBus.story_chapter_changed.connect(func(_c: int) -> void: refresh_wave())
	EventBus.wave_started.connect(func(_d: int, _n: int) -> void: refresh_wave())
	EventBus.wave_cleared.connect(func(_d: int) -> void: refresh_wave())
	EventBus.zombie_died.connect(func(_z: Node) -> void: refresh_horde())
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: refresh_horde())
	EventBus.equipment_found.connect(func(_e: StringName) -> void: refresh_wave())
	# Sinyaller sahne kurulurken kaçmış olabilir: ilk değerleri doğrudan oku.
	for type in shown_resources:
		_refresh_resource(type)
		_check_store_full(type)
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
	if not DayNightManager.is_night():
		show_day()

func _process(delta: float) -> void:
	refresh_time()
	_day_left = maxf(_day_left - delta, 0.0)
	_reveal_left = maxf(_reveal_left - delta, 0.0)
	_quest_quiet = maxf(_quest_quiet - delta, 0.0)
	if not _notices.is_empty() or _hint_on:
		_line_gap = line_gap_sec
		if quest_show_sec - _quest_left >= quest_read_sec:
			_quest_left = 0.0
	else:
		_line_gap = maxf(_line_gap - delta, 0.0)
		if _line_gap <= 0.0:
			_quest_left = maxf(_quest_left - delta, 0.0)
	for k: StringName in _show_left.keys():
		_show_left[k] = float(_show_left[k]) - delta
		if _show_left[k] <= 0.0:
			_show_left.erase(k)
	_show_new_gauges()
	refresh_presence()
	_track_quest_line(delta)
	tick_notices(delta)
	_quest_age += delta
	_quest_next_for += delta
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_SEC
		_poll_changes()
	_place_below()

## Satır oyuncunun önünden kaçmasın: beklerken değişen metin süre dolunca, ilk günlerde değişmeyen hedef de arada bir
## yeniden yazılır. Gece ve satır zaten okunurken işlemez.
func _track_quest_line(delta: float) -> void:
	if _quest_pending and _quest_quiet <= 0.0:
		_show_quest_line()
	if _quest_label.visible or _quest_left > 0.0:
		_quest_idle = 0.0
		return
	if _quest_reminding:
		_quest_reminding = false
		quest_line_reminded.emit()
	if _quest_label.text == "" or DayNightManager.is_night() or DayNightManager.day > quest_talk_days:
		_quest_idle = 0.0
		return
	_quest_idle += delta
	if _quest_idle >= quest_remind_sec:
		_show_quest_line()
		_quest_reminding = true

func _show_quest_line() -> void:
	_quest_left = quest_show_sec
	_quest_quiet = quest_repeat_sec
	_quest_pending = false
	_quest_reminding = false
	_quest_idle = 0.0

## Sinyali olmayan değişiklikler: gece dalgaya eklenen baskın, saate ya da kurulan binaya bağlı görev metni.
func _poll_changes() -> void:
	if DayNightManager.is_night():
		refresh_horde()
	_settle_quest()

## Değişen yönlendirme metnini, bir süre aynı kaldıysa satıra yazar.
func _settle_quest() -> void:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	if qm == null:
		return
	if _tracked_quest(qm) != quest_arrow.quest_id:
		refresh_quest()
		return
	var text := String(qm.guide(quest_arrow.quest_id).get("description", ""))
	if text != _quest_next:
		_quest_next = text
		_quest_next_for = 0.0
	if text != _quest_desc and _quest_next_for >= quest_settle_sec and _quest_age >= quest_min_sec:
		refresh_quest()

func _build() -> void:
	unlocks = HudUnlocks.new()
	unlocks.name = "Unlocks"
	unlocks.changed.connect(refresh_unlocks)
	unlocks.appeared.connect(func(key: StringName) -> void: _new_gauges[key] = true)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	_panel.add_child(col)
	var top := _row(6)
	col.add_child(top)
	_top_row = top

	# Liderin canı: kalp ve çubuk
	var res_row := _row(6)
	top.add_child(res_row)
	var hp := _row(4)
	_hp_box = hp
	top.add_child(hp)
	_hp_icon = UiIcons.make_icon(UiIcons.icon(&"health"))
	hp.add_child(_hp_icon)
	_hp_back = ColorRect.new()
	_hp_back.custom_minimum_size = HP_BAR_SIZE
	_hp_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_back.color = UiStyle.INK
	hp.add_child(_hp_back)
	_hp_fill = ColorRect.new()
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill.position = Vector2(1, 1)
	_hp_fill.size = HP_BAR_SIZE - Vector2(2, 2)
	_hp_back.add_child(_hp_fill)
	# Liderin üstündeki mermi (şarjör + yedek); silah bedeli olan mermi alt satırda kendi simgesiyledir.
	var ammo := _row(2)
	_gun_box = ammo
	top.add_child(ammo)
	ammo.add_child(UiIcons.make_icon(UiIcons.icon(&"leader_gun")))
	_ammo_label = _number(ammo, STATUS_NUM_WIDTH)
	var pop := _row(2)
	_pop_box = pop
	top.add_child(pop)
	_pop_icon = UiIcons.make_icon(UiIcons.icon(&"population"))
	pop.add_child(_pop_icon)
	_pop_label = _number(pop, POP_LABEL_WIDTH)
	# Hava: bugün → yarın
	_second_row = _row(8)
	col.add_child(_second_row)
	_weather_box = _row(2)
	_second_row.add_child(_weather_box)
	_weather_icon = UiIcons.make_icon(UiIcons.icon(&"weather_clear"))
	_weather_box.add_child(_weather_icon)
	_forecast_arrow = UiStyle.make_label("→", UiStyle.STONE_LIGHT)
	_weather_box.add_child(_forecast_arrow)
	_forecast_icon = UiIcons.make_icon(UiIcons.icon(&"weather_clear"))
	_forecast_icon.modulate = Color(1, 1, 1, 0.8)
	_weather_box.add_child(_forecast_icon)
	# Geçici yer (sonda durur ki belirip kaybolunca öbürleri kaymasın): sabah gün numarası, gece kalan zombi.
	_day_box = _row(4)
	_day_box.visible = false
	top.add_child(_day_box)
	_phase_icon = UiIcons.make_icon(UiIcons.icon(&"day"))
	_day_box.add_child(_phase_icon)
	_day_label = UiStyle.make_label("", UiStyle.LAMP)
	add_shadow(_day_label)
	_day_box.add_child(_day_label)
	_left_box = _row(2)
	top.add_child(_left_box)
	_left_icon = UiIcons.make_icon(UiIcons.icon(&"zombie"))
	_left_box.add_child(_left_icon)
	_left_label = UiStyle.make_label("", UiStyle.PAPER)
	add_shadow(_left_label)
	_left_box.add_child(_left_label)

	# Kaynaklar: ikon + miktar (ad ikonun ipucunda; resource_text() adı ve kapasiteyi de verir)
	var more_row := _row(6)
	_more_row = more_row
	_second_row.add_child(more_row)
	for type in shown_resources:
		var box := _row(2)
		var ic := UiIcons.make_icon(UiIcons.resource_icon(type))
		ic.tooltip_text = UiStyle.resource_name(type)
		ic.set_meta(&"tr_tip", UiStyle.RESOURCE_NAMES.get(type, String(type)))
		box.add_child(ic)
		_res_icons[type] = ic
		_res_labels[type] = _number(box, RES_LABEL_WIDTH)
		(more_row if HudUnlocks.KEYS.has(type) else res_row).add_child(box)
		_res_boxes[type] = box
	# Büyük dalga duyurusu: hava tahmininin zinciriyle karışmasın diye ikinci satırın sonunda, zamanı yazıyla.
	_horde_box = _row(3)
	_second_row.add_child(_horde_box)
	_horde_when = UiStyle.make_label("", UiStyle.WARN)
	add_shadow(_horde_when)
	_horde_box.add_child(_horde_when)
	_horde_icon = UiIcons.make_icon(UiIcons.icon(&"horde"))
	_horde_box.add_child(_horde_icon)
	_horde_label = UiStyle.make_label("", UiStyle.PAPER)
	add_shadow(_horde_label)
	_horde_box.add_child(_horde_label)

	# Görev satırı: panelin dışında, kutusuz, koyu gölgeli. Ekrana sığdıkça tek satırdır (`layout`).
	_quest_label = UiStyle.make_label("", UiStyle.LAMP)
	_quest_label.visible = false
	add_shadow(_quest_label)
	add_plate(_quest_label)
	add_child(_quest_label)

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
	quest_arrow.wave_arrows = wave_arrows
	quest_arrow.name = "QuestArrow"
	add_child(quest_arrow)
	hq_alarm = HqAlarm.new()
	hq_alarm.name = "HqAlarm"
	hq_alarm.raised.connect(_on_hq_alarm)
	add_child(hq_alarm)
	add_child(unlocks)
	refresh_unlocks()

static func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)
	return row

static func _number(row: HBoxContainer, width: float) -> Label:
	var l := UiStyle.make_label("0")
	add_shadow(l)
	l.custom_minimum_size = Vector2(width, 0)
	row.add_child(l)
	return l

## Sonradan açılan göstergeleri `unlocks`'a göre gösterir ya da gizler.
func refresh_unlocks() -> void:
	# Hava göstergesinin yanında ikinci bir güneş, tahmin zincirinin devamı gibi okunuyordu.
	_phase_icon.visible = not unlocks.is_shown(HudUnlocks.WEATHER)
	refresh_presence()

## Hangi göstergenin şimdi görünmesi gerektiğini yazar (sınıf açıklamasındaki kurallar).
func refresh_presence() -> void:
	if _quest_label == null:
		return
	var open := _reveal_left > 0.0
	var night := DayNightManager.is_night()
	var morning := _day_left > 0.0 and not night
	_hp_box.visible = open or health_ratio() < 0.995
	_gun_box.visible = open or _show_left.has(LEADER_AMMO) or _ammo_total <= PlayerGun.CONFIG.magazine_size
	_pop_box.visible = open or _show_left.has(POPULATION) or _is_near_hq()
	# Sabah göstergeleri birikmez: önce gün, sonra yerine hava.
	var has_news := unlocks.is_shown(HudUnlocks.WEATHER)
	var news := morning and _day_left <= day_show_sec - day_first_sec
	_day_box.visible = ((morning and not (news and has_news)) or (open and not night)) and _left_label.text == ""
	_weather_box.visible = unlocks.is_shown(HudUnlocks.WEATHER) and (open or news)
	var wanted := _wanted_resources()
	for type: StringName in _res_boxes:
		(_res_boxes[type] as Control).visible = not HudUnlocks.KEYS.has(type) or wanted.has(type) or (unlocks.is_shown(type)
				and (open or (_show_left.has(type) and not morning) or (type == Const.RES_AMMO and ResourceManager.get_amount(type) < ammo_low_threshold)))
	_left_box.visible = _left_label.text != ""
	_horde_box.visible = _horde_state == &"tonight" or (_horde_state != &"" and (open or morning))
	_place_extras(open)
	var second := false
	for c in _second_row.get_children():
		if c is HBoxContainer and c.get_child_count() > 0:
			second = second or (c.get_children().any(func(n: Node) -> bool: return (n as Control).visible) if c != _weather_box and c != _horde_box else (c as Control).visible)
	_second_row.visible = second and open
	var quest := _quest_label.text != "" and (open or (_quest_left > 0.0 and _line_gap <= 0.0 and _notices.is_empty() and not _hint_on))
	if quest != _quest_label.visible:
		_quest_label.visible = quest
		band_changed.emit()
	_quest_label.modulate.a = 1.0 if open else clampf(_quest_left / QUEST_FADE, 0.0, 1.0)

## Hava, stok ve sürü göstergeleri: dokununca açılan bütün göstergeler iki satırdır; kendiliğinden belirenler üst
## satırın sonuna eklenir, ikinci satır açılmaz.
func _place_extras(open: bool) -> void:
	var row := _second_row if open else _top_row
	if _more_row.get_parent() == row:
		return
	for c: Control in [_weather_box, _more_row, _horde_box]:
		c.reparent(row, false)
	_top_row.move_child(_day_box, -1)
	_top_row.move_child(_left_box, -1)

## İpucu ekrandayken görev satırı bekler: üstte aynı anda tek satır yazı durur (`HintOverlay`).
func set_hint_on(on: bool) -> void:
	if on != _hint_on:
		_hint_on = on
		_line_gap = line_gap_sec
		refresh_presence()
		_place_below()

## İpucunun yeri: bildirimle aynı satır. Satır doluysa (göstergeler dokunularak açılmışsa) onun altı.
func hint_spot() -> Vector2:
	var at := Vector2(_panel.position.x + 2.0, panel_rect().end.y + 3.0)
	for r: Rect2 in [quest_rect(), notice_rect()]:
		if r.has_area():
			at.y = maxf(at.y, r.end.y + 2.0)
	return at.round()

## Liderin yanındaki işin istediği kaynaklar.
func _wanted_resources() -> Dictionary:
	var p := _leader()
	if p == null or not is_instance_valid(p.current_target):
		return {}
	return p.current_target.pay_cost(p)

func _leader() -> Player:
	return get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player if is_inside_tree() else null

func _is_near_hq() -> bool:
	var p := _leader()
	var hq := SettlementBounds.headquarters(get_tree()) if p != null else null
	return hq != null and absf(hq.global_position.x - p.global_position.x) <= population_near

## Göstergeyi değiştiği için bir süre gösterir.
func _touch_indicator(key: StringName) -> void:
	if _status_ready and not SaveManager.is_loading():
		_show_left[key] = change_show_sec

## Yeni açılan stok göstergesi bir süre görünür. Sabah stok göstergeleri gizli olduğundan (`refresh_presence`) gün ve
## havanın bitmesini bekler.
func _show_new_gauges() -> void:
	if _new_gauges.is_empty() or (_day_left > 0.0 and not DayNightManager.is_night()):
		return
	for key: StringName in _new_gauges:
		_touch_indicator(key)
	_new_gauges.clear()

## Gizlenen her göstergeyi ve görev satırını birkaç saniye gösterir (sol üste dokununca).
func reveal(sec := -1.0) -> void:
	_reveal_left = reveal_sec if sec < 0.0 else sec
	_quest_pending = false
	revealed.emit()
	refresh_presence()
	_place_below()

## Dokununca `reveal` olan alan: göstergeler ve görev satırı, en az `touch_min`.
func reveal_rect() -> Rect2:
	var r := panel_rect()
	r.size = r.size.max(Vector2(touch_min, touch_min))
	return r.merge(quest_rect()) if quest_rect().has_area() else r

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and is_visible_in_tree() \
			and reveal_rect().has_point(get_global_transform_with_canvas().affine_inverse() * event.position):
		reveal()
		get_viewport().set_input_as_handled()

## Gün numarasını birkaç saniye gösterir.
func show_day() -> void:
	_day_left = day_show_sec
	refresh_time()
	refresh_presence()

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	_panel.position = Vector2(ins.x + edge_margin, ins.y + edge_margin)
	# Görev satırı: sığıyorsa tek satır, sığmıyorsa (dar ekran, uzun metin) alta sarar.
	var room := vp.x - _panel.position.x - ins.z - edge_margin - 2.0
	var text_width := _quest_label.get_theme_font("font").get_string_size(_quest_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _quest_label.get_theme_font_size("font_size")).x
	var fits := text_width <= room
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_OFF if fits else TextServer.AUTOWRAP_WORD_SMART
	_quest_label.custom_minimum_size.x = 0.0 if fits else room
	_quest_label.size = Vector2(0.0 if fits else room, 0.0)
	_place_below()
	band_changed.emit()

## Görev satırı ve bildirimler panelin altına dizilir (bildirimler görev satırının üstüne binmez).
func _place_below() -> void:
	# Gösterge ya da gün numarası gizlenince panel daralsın.
	if _panel.size != _panel.get_combined_minimum_size():
		_panel.reset_size()
	var below := _panel.position + Vector2(0, _panel.get_combined_minimum_size().y + 3)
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
	# Sağ üstteki menü düğmesinin dokunma alanı (`TouchControls.menu_size`): oraya uzanan geniş kutu altına iner.
	var menu := Rect2(area.end.x + edge_margin - touch_min - 1.0, area.position.y - edge_margin, touch_min, touch_min + 1.0)
	if menu.intersects(Rect2(pos, s)):
		pos.y = menu.end.y + 1.0
	return pos.round()

## Y1: dil değişince kodla yazılan metinler yenilenir (bildirimler kısa ömürlü, dokunulmaz).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		refresh_time()
		refresh_quest()
		refresh_status()

# --- Güncelleme ---
func refresh_time() -> void:
	_day_label.text = tr("Gün %d") % DayNightManager.day

func _on_resource_changed(type: StringName, _amount: int) -> void:
	_touch_indicator(type)
	_refresh_resource(type)
	_check_store_full(type)
	if type == Const.RES_AMMO:
		_check_ammo_low()

## Mermi yeni silahlara yetmeyecek kadar azalınca bir kez bildirir ve nereden geleceğini söyler.
func _check_ammo_low() -> void:
	var amount := ResourceManager.get_amount(Const.RES_AMMO)
	if amount >= ammo_low_threshold:
		_ammo_warned = _ammo_warned and amount < ammo_low_threshold * 2
		return
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if _ammo_warned or not _status_ready or SaveManager.is_loading() or um == null or not um.expects_role(Const.ROLE_SOLDIER):
		return
	_ammo_warned = true
	var has_workshop := get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES).any(func(n: Node) -> bool:
		var s := n as BuildSite
		return s != null and s.state != BuildSite.State.EMPTY and s.building_data != null and s.building_data.id == AMMO_WORKSHOP)
	notify(tr("Silahlar için mermi azaldı: atölye her sabah biraz hazırlar") if has_workshop else tr("Silahlar için mermi azaldı: Mühimmat Atölyesi kur"), UiStyle.WARN)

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
## (dolu: LAMP renk), mermi eşiğin altındaysa uyarı rengi (BAD).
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
	l.text = str(amount)
	l.add_theme_color_override("font_color", color)

## Liderin mermisi: son şarjörde uyarı rengi, bitince kırmızı; ikisinde de bir kez bildirim.
func _on_ammo_changed(total: int, _capacity: int) -> void:
	_ammo_label.text = str(total)
	if total != _ammo_total:
		_touch_indicator(LEADER_AMMO)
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
	var is_loss := current < _health
	_health = current
	_max_health = maxf(maximum, 0.001)
	var ratio := clampf(_health / _max_health, 0.0, 1.0)
	_hp_fill.size.x = (HP_BAR_SIZE.x - 2.0) * ratio
	_hp_fill.color = UiStyle.GOOD if ratio > 0.6 else (UiStyle.WARN if ratio >= health_low_ratio else UiStyle.BAD)
	if ratio >= health_rearm_ratio:
		_health_warned = false
	# Yalnız can azalırken: yaralı yüklenen oyunda iyileşirken çıkmasın.
	elif is_loss and ratio > 0.0 and ratio < health_low_ratio and not _health_warned and _status_ready and not SaveManager.is_loading():
		_health_warned = true
		notify(tr("Canın azaldı: Karargâh'ın yanında dolar"), UiStyle.BAD)

# --- Moral, hava, nüfus ---
## Moral, hava, nüfus ve dalga yönünü autoload'lardan yeniden okur.
func refresh_status() -> void:
	_on_morale_changed(Settlement.morale, Settlement.morale_tier())
	refresh_weather()
	refresh_population()
	refresh_wave()

func _on_morale_changed(_value: float, tier: StringName) -> void:
	var old := _morale_tier
	_morale_tier = tier
	# Moralin düşmesi bir kayıptır (ilk okuma hariç); sayısı ve yükselmesi yönetim ekranından okunur.
	if old != &"" and old != tier and tier == Settlement.TIER_LOW:
		notify(tr("Moral düştü: iş ve savaş yavaşladı"), UiStyle.BAD)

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
	# Yarın da aynıysa tek simge: yan yana iki güneş bir şey anlatmıyordu.
	_forecast_icon.visible = Weather.forecast != Weather.current
	_forecast_arrow.visible = _forecast_icon.visible

func refresh_population() -> void:
	if not is_inside_tree():
		return
	var pop := Settlement.population()
	var cap := Settlement.population_cap()
	if _pop_label.text != "%d/%d" % [pop, cap]:
		_touch_indicator(POPULATION)
	_pop_label.text = "%d/%d" % [pop, cap]
	var full := pop >= cap
	_pop_label.add_theme_color_override("font_color", UiStyle.LAMP if full else UiStyle.PAPER)
	_pop_icon.tooltip_text = tr("Nüfus: %d/%d") % [pop, cap]
	# Sınıra ulaşıldığı an bir kez bildirilir (sınır artınca ya da biri ölünce sıfırlanır).
	if full and not _pop_full and _status_ready:
		notify(tr("Nüfus sınırı doldu (%d/%d): Karargâh'ı geliştir") % [pop, cap], UiStyle.WARN)
	_pop_full = full

## Dalga yönü oklarını (`WaveArrows`), kalan zombi sayısını ve büyük dalga duyurusunu yeniler.
func refresh_wave() -> void:
	_status_ready = true
	wave_arrows.refresh()
	refresh_horde()

func _wave_manager() -> WaveManager:
	return get_tree().get_first_node_in_group(WaveManager.GROUP) as WaveManager if is_inside_tree() else null

## Gece: kalan zombi sayısı (büyük gecede büyük sürü simgesiyle). Gündüz: bu gece ya da yarın gece büyük
## dalga varsa simgesi; Telsiz Yükselticisi varsa yanında o gece gelecek sayı.
func refresh_horde() -> void:
	var wm := _wave_manager()
	var night := DayNightManager.is_night()
	var left := wm.remaining_count() if wm != null and night else 0
	_left_label.text = str(left) if left > 0 else ""
	var tonight := wm != null and wm.is_big_tonight()
	_left_icon.texture = UiIcons.icon(&"horde" if tonight else &"zombie")
	var tomorrow := wm != null and not tonight and wm.is_big_tomorrow()
	_horde_state = &"" if night or not (tonight or tomorrow) else (&"tomorrow" if tomorrow else &"tonight")
	_horde_when.text = tr("Yarın") if tomorrow else tr("Bu gece")
	var count := 0
	if _horde_state != &"" and Equipment.has(WaveArrows.RADIO):
		var tonight_counts := wm.next_wave_counts()
		count = tonight_counts[0] + tonight_counts[1] if tonight else wm.tomorrow_count()
	_horde_label.visible = count > 0
	_horde_label.text = str(count)
	refresh_presence()

## Ok akşam ilk belirdiğinde yönü bir kez yazıyla da söyler.
func _on_wave_warned(sides: Array[int]) -> void:
	var wm := _wave_manager()
	var big := wm != null and wm.is_big_tonight()
	var text := tr("Büyük sürü iki yandan gelecek") if big else tr("Gece sürüsü iki yandan gelecek")
	if sides.size() == 1 and sides[0] == 0:
		text = tr("Büyük sürü soldan gelecek") if big else tr("Gece sürüsü soldan gelecek")
	elif sides.size() == 1:
		text = tr("Büyük sürü sağdan gelecek") if big else tr("Gece sürüsü sağdan gelecek")
	notify(text, UiStyle.BAD if big else UiStyle.WARN)

func _on_wall_alarm(side: int) -> void:
	notify(tr("Sol duvar saldırıda!") if side == 0 else tr("Sağ duvar saldırıda!"), UiStyle.BAD)

func _on_hq_alarm() -> void:
	AudioManager.play_sfx(&"sfx_wave_warning")
	notify(tr("Karargâh saldırıda!"), UiStyle.BAD)

func _on_bonus_chosen(id: StringName) -> void:
	var m := MilestoneManager.find(get_tree())
	var b := m.data.find(id) if m != null else null
	if b != null:
		notify(tr("Bonus: %s (%s)") % [tr(b.title), tr(b.short_effect)], UiStyle.GOOD)

func _on_supply_delivered(reward: Dictionary, person: bool, big: bool) -> void:
	if big:
		var sm := SupplyManager.find(get_tree())
		notify(tr("Büyük ikmal: bu gece asker hasarı +%%%d") % (sm.support_percent() if sm != null else 0), UiStyle.GOOD)
	elif person and reward.is_empty():
		notify(tr("İkmal: bir kişi katıldı"), UiStyle.GOOD)
	elif person:
		notify(tr("İkmal: %s ve bir kişi katıldı") % BuildingData.format_cost(reward), UiStyle.GOOD)
	else:
		notify(tr("İkmal: %s") % BuildingData.format_cost(reward), UiStyle.GOOD)

func _on_player_revived(bag_lost: bool) -> void:
	_health_warned = false
	if bag_lost:
		notify(tr("Çantandakiler kayboldu"), UiStyle.WARN)

func _on_unit_infected(unit: Node) -> void:
	notify(tr("%s enfekte oldu: doktor iyileştirir, ilaç hızlandırır") % UiStyle.unit_label(unit), UiStyle.BAD)

## A1: tedavisiz enfekte birliğin ölümüne `days_left` gün doğumu kaldı.
func _on_infection_warning(unit: Node, days_left: int) -> void:
	if days_left <= 1:
		notify(tr("%s yarın ölebilir: doktor gerekli, ilaç hızlandırır") % UiStyle.unit_label(unit), UiStyle.BAD)
	else:
		notify(tr("%s %d gün sonra ölebilir: doktor gerekli, ilaç hızlandırır") % [UiStyle.unit_label(unit), days_left], UiStyle.BAD)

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
		_settle_quest()).call_deferred()

## Yeni görevin adı ayrıca bildirilmez: ne yapılacağını hemen görev satırı yazar, adı yönetim ekranındadır.
## Görev satırını günceller: "<hedef> p/g" (hedef tek adımlıksa yalnız hedef); görev yoksa gizlenir.
func refresh_quest() -> void:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	var id: StringName = _tracked_quest(qm) if qm != null else &""
	var is_new := id != quest_arrow.quest_id or _quest_desc == "" or _quest_night != DayNightManager.is_night()
	_quest_night = DayNightManager.is_night()
	quest_arrow.quest_id = id
	quest_arrow.refresh()
	var shown := _quest_desc
	_quest_desc = ""
	if id == &"":
		_quest_label.visible = false
		_quest_label.text = ""
		return
	var q := qm.get_quest(id)
	var p := qm.guide(id)
	var text: String = String(p.get("description", ""))
	if text != shown:
		_quest_age = 0.0
		if is_new or DayNightManager.day <= quest_talk_days or _quest_quiet <= 0.0:
			_show_quest_line()
		else:
			_quest_pending = true
	_quest_desc = text
	_quest_next = text
	if text == "":
		text = q.title if q != null else String(id)
	_quest_label.text = QuestPage.objective_progress_text(tr(text), int(p.get("progress", 0)), int(p.get("goal", 1)))
	refresh_presence()
	layout()

func _on_quest_started(_id: StringName) -> void:
	refresh_quest()
	_show_quest_line()

func _on_quest_completed(id: StringName) -> void:
	refresh_quest()
	notify(tr("Görev tamamlandı: %s") % _quest_title(id), UiStyle.GOOD)

func _quest_title(id: StringName) -> String:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	var q := qm.get_quest(id) if qm != null else null
	return tr(q.title) if q != null and q.title != "" else String(id)

## Satırın tam metni. Ekranda "Görev: " yazmaz: kehribar rengi ve ok yeter.
func quest_text() -> String:
	return tr("Görev: %s") % _quest_label.text if _quest_label.text != "" else ""

# --- Bildirimler ---
## Açılan sandığın verdiği, üstünde simgeyle görünür (`GainMarker`); yazı yalnız bir kısmı depoya sığmayıp kaldıysa çıkar.
func _on_cache_opened(cache: Node, _loot: Dictionary) -> void:
	var c := cache as SupplyCache
	if c != null and not c.left.is_empty():
		notify(tr("Depo dolu: %s sandıkta kaldı") % BuildingData.format_cost(c.left), UiStyle.WARN)

func _on_region_unlocked(region: Node) -> void:
	var r := region as Region
	notify(tr("Bölge açıldı: %s") % (tr(r.display_name) if r != null else "?"), UiStyle.LAMP)

func _on_food_distributed(_fed: int, hungry: int) -> void:
	if hungry > 0:
		notify(tr("Yiyecek yetmedi: %d kişi aç kaldı") % hungry, UiStyle.BAD)

func _on_unit_injured(unit: Node) -> void:
	notify(tr("%s yaralandı") % _unit_name(unit), UiStyle.WARN)

## Hikâye karakteri (Kemal, Leyla) adıyla anılır: kimin öldüğü anlaşılır.
func _on_unit_died(unit: Node) -> void:
	var sd := StoryDirector.find(get_tree())
	var who := sd.character_name(unit) if sd != null else ""
	notify(tr("%s öldü") % (who if who != "" else _unit_name(unit)), UiStyle.BAD)

static func _unit_name(unit: Node) -> String:
	var role = unit.get("role") if unit != null else null
	return UiStyle.role_name(role) if role is StringName else UiStyle.tx("Birlik")

## Kısa, kendiliğinden kaybolan bildirim satırı ekler. Aynı metin zaten görünüyorsa yalnızca süresini yeniler.
func notify(text: String, color: Color = UiStyle.PAPER) -> void:
	for n in _notices:
		if (n.label as Label).text == text:
			n.left = notice_duration
			return
	var l := UiStyle.make_label(text, UiStyle.BAD_TEXT if color == UiStyle.BAD else color)
	add_shadow(l)
	add_plate(l)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # zemin yazının eni kadar; önceki uzun satırınki kalmaz
	_notice_box.add_child(l)
	_notices.append({"label": l, "left": notice_duration, "bad": color == UiStyle.BAD})
	# Yer kalmadıysa en eski bekleyen düşer; kayıp bildirimi (kırmızı) en son düşer.
	while _notices.size() > maxi(max_notices, 1):
		var drop := 0
		for i in range(1, _notices.size() - 1):
			if not _notices[i].bad:
				drop = i
				break
		_remove_notice(drop)
	_show_first_notice()
	refresh_presence()
	_place_below()
	band_changed.emit()

## Kutusuz yazı açık gökyüzünde de okunsun.
static func add_shadow(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(UiStyle.INK, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_color_override("font_outline_color", Color(UiStyle.INK, 0.75))
	l.add_theme_constant_override("outline_size", 3)

## Yazı satırının arkasındaki yarı saydam koyu hap (toplanan kaynağın sayısındaki gibi): açık gökyüzünde renkli yazı da
## okunur. Taşma payıyla çizilir, yazının yeri ve boyu değişmez.
static func add_plate(l: Label) -> void:
	var pill := UiStyle.flat_box(Color(UiStyle.INK, 0.72), Color.TRANSPARENT, 0, 0)
	pill.set_corner_radius_all(7)
	pill.set_expand_margin_all(1.0)
	pill.expand_margin_left = 6.0
	pill.expand_margin_right = 6.0
	l.add_theme_stylebox_override("normal", pill)

## Bildirim sürelerini ilerletir (_process çağırır; testler de doğrudan çağırabilir).
func tick_notices(delta: float) -> void:
	while delta > 0.0 and not _notices.is_empty():
		var used := minf(delta, _notices[0].left)
		delta -= used
		_notices[0].left -= used
		if _notices[0].left <= 0.0:
			_remove_notice(0)
			_show_first_notice()

## Bildirimler sırayla, birer birer görünür; arkasında bekleyen varsa ekrandaki erken çekilir.
func _show_first_notice() -> void:
	for i in _notices.size():
		(_notices[i].label as Label).visible = i == 0
	if _notices.size() > 1:
		_notices[0].left = minf(_notices[0].left, notice_min_sec)

func _remove_notice(index: int) -> void:
	var l: Label = _notices[index].label
	_notices.remove_at(index)
	_notice_box.remove_child(l)
	l.queue_free()
	refresh_presence()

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

func is_day_shown() -> bool:
	return _day_box.visible

func health_text() -> String:
	return "%d/%d" % [ceili(_health), int(_max_health)]

## Gece kalan zombi sayısı ("": gündüz ya da dalga bitti).
func zombies_left_text() -> String:
	return _left_label.text

## Büyük dalga duyurusu: &"tonight", &"tomorrow" ya da &"" (yok; gece sayacın simgesi büyür, duyuru kalkar).
func horde_warning() -> StringName:
	return _horde_state

## Duyurunun yanındaki sayı ("": Telsiz Yükselticisi yok).
func horde_count_text() -> String:
	return _horde_label.text if _horde_state != &"" and _horde_label.visible else ""

## Şu an ekranda duran kalıcı göstergeler (gün numarası ve onun yerindeki gece sayacı geçicidir, sayılmaz).
func indicators() -> Array[StringName]:
	var out: Array[StringName] = []
	for e: Array in [[&"health", _hp_icon], [&"leader_ammo", _ammo_label], [&"population", _pop_label],
			[HudUnlocks.WEATHER, _weather_box], [&"horde", _horde_box], [&"quest", _quest_label]]:
		if (e[1] as Control).is_visible_in_tree():
			out.append(e[0])
	for type: StringName in _res_boxes:
		if (_res_boxes[type] as Control).is_visible_in_tree():
			out.append(type)
	return out

func health_ratio() -> float:
	return clampf(_health / _max_health, 0.0, 1.0)

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.get_combined_minimum_size())

## Görev satırının yeri (gizliyken alansız).
func quest_rect() -> Rect2:
	if not _quest_label.visible:
		return Rect2()
	return Rect2(_quest_label.position, _quest_label.get_combined_minimum_size())

func notice_count() -> int:
	return _notices.size()

func notice_text(index: int) -> String:
	return (_notices[index].label as Label).text

func resource_color_now(type: StringName) -> Color:
	var l: Label = _res_labels.get(type)
	return l.get_theme_color("font_color") if l != null else Color.TRANSPARENT

# --- Testler için ---
func weather_shown() -> StringName:
	return _weather_icon.get_meta(&"kind", &"")

func forecast_shown() -> StringName:
	return _forecast_icon.get_meta(&"kind", &"")

func population_text() -> String:
	return _pop_label.text

func wave_sides_shown() -> Array[int]:
	return wave_arrows.sides()

func notice_rect() -> Rect2:
	return Rect2(_notice_box.position, _notice_box.get_combined_minimum_size())
