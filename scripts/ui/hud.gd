class_name Hud
extends Control
## Ana oyun ekranı bilgileri (GDD 15.1): gün, saat, gündüz/gece, 6 kaynak (kapasiteyle), oyuncu canı,
## bulunulan bölge, aktif ana görev satırı ve kısa bildirim satırı. Sol üst köşede durur; sağ üstte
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
var _hp_back: ColorRect
var _region_label: Label
var _quest_label: Label
var _notice_box: VBoxContainer
## Görünen bildirimler: {label: Label, left: float}
var _notices: Array[Dictionary] = []
const HP_BAR_SIZE := Vector2(64, 8)
## Kaynak sayısının sabit genişliği ("999/999" sığar; sütunlar kaymaz).
const RES_LABEL_WIDTH := 36.0
const RES_PER_ROW := 3
const QUEST_LINE_WIDTH := 240.0

var _health := 0.0
var _max_health := 1.0
var _last_clock := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.make_theme()
	_build()
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.resource_capacity_changed.connect(func(type: StringName, _c: int) -> void: _refresh_resource(type))
	EventBus.region_entered.connect(_on_region_entered)
	EventBus.region_unlocked.connect(_on_region_unlocked)
	EventBus.food_distributed.connect(_on_food_distributed)
	EventBus.cache_opened.connect(_on_cache_opened)
	EventBus.obstacle_cleared.connect(_on_obstacle_cleared)
	EventBus.unit_injured.connect(_on_unit_injured)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.quest_started.connect(_on_quest_started)
	EventBus.quest_progressed.connect(func(_q: StringName, _p: int, _g: int) -> void: refresh_quest())
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.quest_failed.connect(func(_q: StringName) -> void: refresh_quest())
	# Sinyaller sahne kurulurken kaçmış olabilir: ilk değerleri doğrudan oku.
	for type in shown_resources:
		_refresh_resource(type)
	_show_region(RegionManager.current_region)
	refresh_quest()
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
	var hc := HealthComponent.of(player)
	if hc != null:
		_on_health_changed(hc.health, hc.max_health)
	else:
		_on_health_changed(Balance.PLAYER_MAX_HEALTH, Balance.PLAYER_MAX_HEALTH)
	get_viewport().size_changed.connect(layout)
	layout()
	refresh_time()

func _process(delta: float) -> void:
	refresh_time()
	tick_notices(delta)
	_notice_box.position = _panel.position + Vector2(0, _panel.get_combined_minimum_size().y + 3)

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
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
	time_row.add_child(_hp_label)

	# Kaynaklar: iki satır, 16 px ikon + "miktar/kapasite" (ad ikonun ipucunda; resource_text() adı da verir)
	var res_grid := GridContainer.new()
	res_grid.columns = RES_PER_ROW
	res_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_grid.add_theme_constant_override("h_separation", 8)
	res_grid.add_theme_constant_override("v_separation", 0)
	col.add_child(res_grid)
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
		l.custom_minimum_size = Vector2(RES_LABEL_WIDTH, 0)
		box.add_child(l)
		res_grid.add_child(box)
		_res_labels[type] = l

	# Bölge adı
	_region_label = UiStyle.make_label("", UiStyle.BONE)
	col.add_child(_region_label)

	# Görev satırı (etkin ana görevin hedefi)
	_quest_label = UiStyle.make_label("", UiStyle.LAMP)
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_label.custom_minimum_size = Vector2(QUEST_LINE_WIDTH, 0)
	_quest_label.visible = false
	col.add_child(_quest_label)

	# Bildirim satırları (panelin altında, kendiliğinden kaybolur)
	_notice_box = VBoxContainer.new()
	_notice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_box.add_theme_constant_override("separation", 1)
	add_child(_notice_box)

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	_panel.position = Vector2(ins.x + edge_margin, ins.y + edge_margin)
	_notice_box.position = _panel.position + Vector2(0, _panel.get_combined_minimum_size().y + 3)

## Y1: dil değişince kodla yazılan metinler yenilenir (bildirimler kısa ömürlü, dokunulmaz).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		_night = not DayNightManager.is_night()
		refresh_time()
		var r: Variant = RegionManager.current_region
		_show_region(r if is_instance_valid(r) else null)
		refresh_quest()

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
	l.text = text
	l.add_theme_color_override("font_color", color)

func _on_health_changed(current: float, maximum: float) -> void:
	_health = current
	_max_health = maxf(maximum, 0.001)
	var ratio := clampf(_health / _max_health, 0.0, 1.0)
	_hp_fill.size.x = (HP_BAR_SIZE.x - 2.0) * ratio
	_hp_fill.color = UiStyle.GOOD if ratio > 0.6 else (UiStyle.WARN if ratio > 0.3 else UiStyle.BAD)
	_hp_label.text = "%d/%d" % [ceili(_health), int(_max_health)]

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

## Görev satırını günceller: "<hedef> p/g" (hedef tek adımlıksa yalnız hedef); görev yoksa gizlenir.
func refresh_quest() -> void:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	var id: StringName = _tracked_quest(qm) if qm != null else &""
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
	if region != null:
		_region_label.text = tr("Bölge: %s") % tr(region.display_name)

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
	_notice_box.add_child(l)
	_notices.append({"label": l, "left": notice_duration})
	while _notices.size() > maxi(max_notices, 1):
		_remove_notice(0)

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
	return "%s %s" % [UiStyle.resource_name(type), l.text] if l != null else ""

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

func region_text() -> String:
	return _region_label.text if _region_label.visible else ""

func notice_count() -> int:
	return _notices.size()

func notice_text(index: int) -> String:
	return (_notices[index].label as Label).text

func resource_color_now(type: StringName) -> Color:
	var l: Label = _res_labels.get(type)
	return l.get_theme_color("font_color") if l != null else Color.TRANSPARENT

func notice_rect() -> Rect2:
	return Rect2(_notice_box.position, _notice_box.get_combined_minimum_size())
