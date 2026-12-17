class_name Hud
extends Control
## Ana oyun ekranı bilgileri (GDD 15.1): gün, saat, gündüz/gece, 6 kaynak (kapasiteyle), oyuncu canı,
## bulunulan bölge ve kısa bildirim satırı. Sol üst köşede durur; sağ üstte A'nın menü butonu,
## alt köşelerde kontroller var. Aktif görev alanı yok (görev sistemi MVP'de yok).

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

var _panel: PanelContainer
var _day_label: Label
var _clock_label: Label
var _phase_swatch: ColorRect
var _phase_label: Label
var _res_labels: Dictionary = {}
var _hp_fill: ColorRect
var _hp_label: Label
var _hp_back: ColorRect
var _region_label: Label
var _notice_box: VBoxContainer
## Görünen bildirimler: {label: Label, left: float}
var _notices: Array[Dictionary] = []
const HP_BAR_SIZE := Vector2(96, 8)
const RES_PER_ROW := 3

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
	# Sinyaller sahne kurulurken kaçmış olabilir: ilk değerleri doğrudan oku.
	for type in shown_resources:
		_refresh_resource(type)
	_show_region(RegionManager.current_region)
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

	# Gün, saat, gündüz/gece
	var time_row := HBoxContainer.new()
	time_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_theme_constant_override("separation", 6)
	col.add_child(time_row)
	_phase_swatch = ColorRect.new()
	_phase_swatch.custom_minimum_size = Vector2(10, 10)
	_phase_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_phase_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_child(_phase_swatch)
	_day_label = UiStyle.make_label("Gün 1", UiStyle.PAPER)
	time_row.add_child(_day_label)
	_clock_label = UiStyle.make_label("06:00", UiStyle.BONE)
	time_row.add_child(_clock_label)
	_phase_label = UiStyle.make_label("Gündüz", UiStyle.LAMP)
	time_row.add_child(_phase_label)

	# Kaynaklar: iki satır, simge (renkli kare) + "Ad miktar/kapasite"
	var res_grid := GridContainer.new()
	res_grid.columns = RES_PER_ROW
	res_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_grid.add_theme_constant_override("h_separation", 10)
	res_grid.add_theme_constant_override("v_separation", 1)
	col.add_child(res_grid)
	for type in shown_resources:
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 3)
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(8, 8)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.color = UiStyle.resource_color(type)
		box.add_child(sw)
		var l := UiStyle.make_label("%s 0" % UiStyle.resource_name(type))
		box.add_child(l)
		res_grid.add_child(box)
		_res_labels[type] = l

	# Can çubuğu
	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 6)
	col.add_child(hp_row)
	_hp_back = ColorRect.new()
	_hp_back.custom_minimum_size = HP_BAR_SIZE
	_hp_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_back.color = UiStyle.INK
	hp_row.add_child(_hp_back)
	_hp_fill = ColorRect.new()
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill.position = Vector2(1, 1)
	_hp_fill.size = HP_BAR_SIZE - Vector2(2, 2)
	_hp_back.add_child(_hp_fill)
	_hp_label = UiStyle.make_label("")
	hp_row.add_child(_hp_label)

	# Bölge adı
	_region_label = UiStyle.make_label("", UiStyle.BONE)
	col.add_child(_region_label)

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

# --- Güncelleme ---
func refresh_time() -> void:
	var night := DayNightManager.is_night()
	_day_label.text = "Gün %d" % DayNightManager.day
	var clock := UiStyle.format_clock(DayNightManager.clock_hours())
	if clock != _last_clock:
		_last_clock = clock
		_clock_label.text = clock
	_phase_label.text = "Gece" if night else "Gündüz"
	_phase_label.add_theme_color_override("font_color", UiStyle.MOON if night else UiStyle.LAMP)
	_phase_swatch.color = UiStyle.MOON if night else UiStyle.LAMP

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
	var text := "%s %d" % [UiStyle.resource_name(type), amount]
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

# --- Bölge ve bildirimler ---
func _on_region_entered(region: Node) -> void:
	_show_region(region as Region)

func _show_region(region: Region) -> void:
	_region_label.visible = region != null
	if region != null:
		_region_label.text = "Bölge: %s" % region.display_name

func _on_region_unlocked(region: Node) -> void:
	var r := region as Region
	notify("Bölge açıldı: %s" % (r.display_name if r != null else "?"), UiStyle.LAMP)

func _on_food_distributed(fed: int, hungry: int) -> void:
	if hungry > 0:
		notify("Yiyecek yetmedi: %d kişi aç kaldı" % hungry, UiStyle.BAD)
	elif fed > 0:
		notify("Yiyecek dağıtıldı: %d kişi doydu" % fed, UiStyle.GOOD)

func _on_cache_opened(_cache: Node, loot: Dictionary) -> void:
	var parts: PackedStringArray = []
	for type in loot:
		parts.append("+%d %s" % [int(loot[type]), UiStyle.resource_name(StringName(type))])
	notify("Depo açıldı: %s" % (", ".join(parts) if not parts.is_empty() else "boş"), UiStyle.WARN)

func _on_obstacle_cleared(obstacle: Node) -> void:
	var n = obstacle.get("display_name") if obstacle != null else null
	notify("Engel temizlendi: %s" % n if n is String and n != "" else "Engel temizlendi", UiStyle.GOOD)

func _on_unit_injured(unit: Node) -> void:
	notify("%s yaralandı" % _unit_name(unit), UiStyle.WARN)

func _on_unit_died(unit: Node) -> void:
	notify("%s öldü" % _unit_name(unit), UiStyle.BAD)

static func _unit_name(unit: Node) -> String:
	var role = unit.get("role") if unit != null else null
	return UiStyle.role_name(role) if role is StringName else "Birlik"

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
	return l.text if l != null else ""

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
