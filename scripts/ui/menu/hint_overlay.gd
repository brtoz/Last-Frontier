class_name HintOverlay
extends Control
## İlk oyun ipuçları (GDD 15.1): Bölüm 1 sırasında sırayla kısa dokunmatik ipuçları gösterir
## (hareket, Kullan düğmesi, inşa, yönetim menüsü). Her ipucu bir kez gösterilir (`HintStore`);
## Ayarlar'dan sıfırlanabilir. Dokunuşları engellemez; oyun duraklıyken (menü, diyalog) ilerlemez.

const HINTS: Array = [
	[&"move", "Sol alttaki çubuğu sürükleyerek yürü."],  # i18n
	[&"interact", "Sağ alttaki Kullan düğmesiyle nesnelerle etkileşime gir."],  # i18n
	[&"build", "İnşa noktalarında Kullan'a basarak bina kur."],  # i18n
	[&"menu", "Sağ üstteki Menü düğmesi birlikleri ve kaynakları gösterir."],  # i18n
]
## İlk ipucuna kadar ve ipuçları arası bekleme (oyun saniyesi).
@export var first_delay := 3.0
@export var gap_delay := 12.0
@export var show_time := 7.0
## Yalnızca bu bölüme kadar (StoryState.chapter <= bu değer; hikâye 0'dan başlar) gösterilir.
@export var max_chapter := 1
@export var edge_margin := MenuLayout.DEFAULT_MARGIN

var _panel: PanelContainer
var _label: Label
var _wait := 0.0
var _left := 0.0
var _shown_ids: Array[StringName] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.make_theme()
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UiStyle.flat_box(Color(UiStyle.DUSK_SHADOW, 0.92), UiStyle.LAMP, 1, 6))
	add_child(_panel)
	_label = UiStyle.make_label("", UiStyle.PAPER)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(240, 0)
	_panel.add_child(_label)
	_panel.visible = false
	_wait = first_delay
	get_viewport().size_changed.connect(layout)

func layout() -> void:
	var vp := get_viewport_rect().size
	var area := MenuLayout.content_rect(vp, UiStyle.safe_insets(vp), edge_margin)
	_panel.reset_size()
	var s := _panel.get_combined_minimum_size()
	_panel.size = s
	_panel.position = Vector2(area.position.x + (area.size.x - s.x) * 0.5, area.position.y + 4.0)
	# X1: HUD paneliyle yatayda çakışıyorsa altına iner (dar ekranlarda HUD'un üstüne binmesin).
	var hud := get_parent().get_node_or_null("Hud") if get_parent() != null else null
	if hud is Hud:
		var hr: Rect2 = (hud as Hud).panel_rect()
		if Rect2(_panel.position, s).intersects(hr):
			_panel.position.y = hr.end.y + 4.0

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

## Gösterilecek bir sonraki ipucu kimliği ("" = kalmadı ya da bu bölümde gösterilmez).
func next_hint() -> StringName:
	if StoryState.chapter > max_chapter or GameState.is_game_over:
		return &""
	for h: Array in HINTS:
		if not HintStore.is_seen(h[0]) and not _shown_ids.has(h[0]):
			return h[0]
	return &""

func _process(delta: float) -> void:
	# Oyun duraklıyken ya da bir pencere açıkken _process zaten çalışmaz (duraklatılabilir düğüm).
	if _panel.visible:
		_left -= delta
		if _left <= 0.0:
			_panel.visible = false
			_wait = gap_delay
		return
	_wait -= delta
	if _wait <= 0.0:
		var id := next_hint()
		if id == &"":
			_wait = gap_delay
			return
		show_hint(id)

func show_hint(id: StringName) -> void:
	for h: Array in HINTS:
		if h[0] == id:
			UiStyle.set_key(_label, h[1])
			break
	HintStore.mark_seen(id)
	_shown_ids.append(id)
	_left = show_time
	_panel.visible = true
	layout.call_deferred()

## Y1: dil değişince görünen ipucu yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if _panel.visible:
			layout.call_deferred()

func is_showing() -> bool:
	return _panel.visible

func current_text() -> String:
	return _label.text
