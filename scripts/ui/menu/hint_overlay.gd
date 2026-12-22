class_name HintOverlay
extends Control
## İlk oyun ipuçları (GDD 15.1): Bölüm 1 sırasında sırayla kısa dokunmatik ipuçları gösterir
## (hareket, dokunarak etkileşim, inşa, yönetim menüsü). Her ipucu bir kez gösterilir (`HintStore`);
## Ayarlar'dan sıfırlanabilir. Dokunuşları engellemez; oyun duraklıyken (menü, diyalog) ilerlemez.
## B1 (Aşama 9): bağlamsal tek seferlik ipuçları (`CONTEXT_HINTS`): moral, enfeksiyon, hava, gizli oda, ekipman,
## nüfus. İlgili olay ilk kez olunca sıraya girer (`request_hint`), bölüm sınırı olmadan, sıradaki ilk oyun
## ipucundan önce gösterilir. Çanta ipucu A3'ün dokunmatik göstergesinde kalır (aynı `bag` kimliği, Settings).

const HINTS: Array = [
	[&"move", "Sol alttaki çubuğu sürükleyerek yürü."],  # i18n
	[&"interact", "Bir nesnenin yanında ekrana dokun; üstünde yuvalar varsa basılı tut."],  # i18n
	[&"build", "Kaba inşaatın yanında ekrana basılı tut: yuvalar dolunca köylüler kurar."],  # i18n
	[&"menu", "Sağ üstteki Menü düğmesi birlikleri ve kaynakları gösterir."],  # i18n
]
## B1: olaya bağlı ipuçları (kimlik, metin). Kimlikler Settings'te ilk oyun ipuçlarıyla aynı yerde tutulur.
const CONTEXT_HINTS: Array = [
	[&"morale", "Moral iş hızını ve savaşı etkiler. Ayrıntı: Menü > Birlikler."],  # i18n
	[&"infection", "Enfekte birlik çalışmaz, savaşmaz. Doktor ve ilaçla iyileşir; tedavi edilmezse ölür."],  # i18n
	[&"weather", "Yağmurda iş yavaşlar, sisli gecede askerlerin menzili kısalır. Yarının havası sol üstte."],  # i18n
	[&"secret", "Çatlak duvarlar ve kapaklar gizli odalara açılır. Bazıları mühendis ya da ışık ister."],  # i18n
	[&"equipment", "Bulduğun ekipman kalıcıdır. Hepsi Menü > Ekipman'da."],  # i18n
	[&"population", "Nüfus sınırı doldu. Yeni insanlar için Karargâhı geliştir."],  # i18n
]
## B1: sağ üstteki Menü düğmesi için ayrılan genişlik (balon HUD'un sağına kaçarken).
const RIGHT_RESERVE := 56.0
## B1: bağlamsal ipucu istendikten sonra ve iki ipucu arasında bekleme (oyun saniyesi).
@export var context_delay := 1.0
## İlk ipucuna kadar ve ipuçları arası bekleme (oyun saniyesi).
@export var first_delay := 3.0
@export var gap_delay := 12.0
@export var show_time := 7.0
## Yalnızca bu bölüme kadar (StoryState.chapter <= bu değer; hikâye 0'dan başlar) gösterilir.
@export var max_chapter := 1
@export var edge_margin := MenuLayout.DEFAULT_MARGIN

## Altyazı yüzünden gizlenen ipucu geri gelince en az bu kadar kalır (sn).
@export var min_after_hold := 4.0

var _panel: PanelContainer
## Altyazı bitene kadar gizlenmiş ipucu var mı.
var _held := false
var _label: Label
var _wait := 0.0
var _left := 0.0
var _shown_ids: Array[StringName] = []
## B1: gösterilmeyi bekleyen bağlamsal ipuçları.
var _queue: Array[StringName] = []
var _ctx_wait := 0.0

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
	# B1: bağlamsal ipuçlarının tetikleri
	EventBus.morale_changed.connect(_on_morale_changed)
	EventBus.unit_infected.connect(func(_u: Node) -> void: request_hint(&"infection"))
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
	_panel.reset_size()
	var s := _panel.get_combined_minimum_size()
	_panel.size = s
	_panel.position = Vector2(area.position.x + (area.size.x - s.x) * 0.5, area.position.y + 4.0)
	# X1: HUD paneliyle çakışıyorsa kaçar. B1: önce HUD'un sağına (yer varsa), yoksa HUD ve bildirim
	# satırlarının altına iner (HUD'a durum satırı eklendi; bildirimlerin üstüne binmesin).
	var hud := get_parent().get_node_or_null("Hud") if get_parent() != null else null
	if hud is Hud:
		var hr: Rect2 = (hud as Hud).panel_rect()
		if Rect2(_panel.position, s).intersects(hr):
			var right_x := hr.end.x + 8.0
			if right_x + s.x <= area.end.x - RIGHT_RESERVE:
				_panel.position.x = maxf(_panel.position.x, right_x)
			else:
				var nr: Rect2 = (hud as Hud).notice_rect()
				_panel.position.y = maxf(hr.end.y, nr.end.y if nr.size.y > 0.0 else hr.end.y) + 4.0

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

## Telsiz ya da ses kaydı altyazısı aynı yere çizilir: o sürerken ipucu gizlenir, süresi işlemez.
func _is_subtitle_on() -> bool:
	var rp := get_tree().get_first_node_in_group(RecordingPlayer.GROUP) as RecordingPlayer if is_inside_tree() else null
	return rp != null and rp.is_playing()

func _process(delta: float) -> void:
	if _is_subtitle_on():
		if _panel.visible:
			_panel.visible = false
			_held = true
		return
	if _held:
		_held = false
		_left = maxf(_left, min_after_hold)
		_panel.visible = true
		layout.call_deferred()
	# Oyun duraklıyken ya da bir pencere açıkken _process zaten çalışmaz (duraklatılabilir düğüm).
	if _panel.visible:
		_left -= delta
		if _left <= 0.0:
			_panel.visible = false
			_wait = maxf(_wait, gap_delay)
			_ctx_wait = context_delay
		return
	# B1: bekleyen bağlamsal ipucu önce gösterilir.
	if not _queue.is_empty() and not GameState.is_game_over:
		_ctx_wait -= delta
		if _ctx_wait <= 0.0:
			show_hint(_queue.pop_front())
		return
	_wait -= delta
	if _wait <= 0.0:
		var id := next_hint()
		if id == &"":
			_wait = gap_delay
			return
		show_hint(id)

func show_hint(id: StringName) -> void:
	for h: Array in HINTS + CONTEXT_HINTS:
		if h[0] == id:
			UiStyle.set_key(_label, h[1])
			break
	HintStore.mark_seen(id)
	_shown_ids.append(id)
	_left = show_time
	_panel.visible = true
	layout.call_deferred()

# --- B1: bağlamsal ipuçları ---
## Olaya bağlı ipucunu sıraya koyar (görülmüşse, gösterilmişse ya da zaten sıradaysa yok sayılır).
func request_hint(id: StringName) -> bool:
	if HintStore.is_seen(id) or _shown_ids.has(id) or _queue.has(id):
		return false
	if not CONTEXT_HINTS.any(func(h: Array) -> bool: return h[0] == id):
		return false
	if _queue.is_empty():
		_ctx_wait = context_delay
	_queue.append(id)
	return true

func queued_hints() -> Array[StringName]:
	return _queue.duplicate()

static func context_text(id: StringName) -> String:
	for h: Array in CONTEXT_HINTS:
		if h[0] == id:
			return h[1]
	return ""

func _on_morale_changed(_value: float, tier: StringName) -> void:
	# İlk gerçek moral olayı (nedenli) ya da kademe değişimi.
	if tier != Settlement.TIER_NORMAL or not Settlement.recent.is_empty():
		request_hint(&"morale")

func _on_weather(kind: StringName) -> void:
	if kind != Weather.CLEAR:
		request_hint(&"weather")

func _on_target_changed(target: Node) -> void:
	if target != null and is_instance_valid(target) and target.is_in_group(SecretRoom.GROUP):
		request_hint(&"secret")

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

func current_text() -> String:
	return _label.text
