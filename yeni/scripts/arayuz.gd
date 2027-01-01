class_name Arayuz
extends CanvasLayer
## Ekrandaki her şey: çanta, öde düğmesi, duraklat, konuşma balonu ve sade perde yazıları.

signal secildi(ne: StringName)

const HURDA := preload("res://assets/arayuz/hurda.png")
const KREM := Color("d8cba8")
## Çantadaki sıraların parça sayısı, alttan yukarı.
const YIGIN: Array[int] = [6, 5, 4, 3, 2]

var girdi: Girdi
var oyun: Oyun:
	set(o):
		oyun = o
		_balon.visible = false
		_goster = 0
		if o != null:
			o.konus.connect(_konus)

var _kok := Control.new()
var _cizim := Control.new()
var _ode := Sprite2D.new()
var _dur := Sprite2D.new()
var _perde := ColorRect.new()
var _perde_tw: Tween
var _menu := VBoxContainer.new()
var _balon := PanelContainer.new()
var _soz := Label.new()
var _konusan: Node2D
## Balonun ucu, balonun soluna göre.
var _uc := 0.0
var _balon_sure := 0.0
var _telsiz := false
var _goster := 0
## Son parçanın düşüşü ve çantanın esnemesi için kalan süre.
var _dusen := 0.0
var _esne := 0.0
var _zaman := 0.0
## Çentikli ekranlarda kenar payı (görünüm pikseli).
var _pay := Vector2(0, 0)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kok)
	_cizim.draw.connect(_canta_ciz)
	_kok.add_child(_cizim)
	_ode.texture = preload("res://assets/arayuz/ode.png")
	_ode.hframes = 2
	_kok.add_child(_ode)
	_dur.texture = preload("res://assets/arayuz/duraklat.png")
	_kok.add_child(_dur)
	_balon_kur()
	_perde.color = Color(0.03, 0.04, 0.07, 0.0)
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kok.add_child(_perde)
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.offset_bottom = -84                               # yazı gökyüzünde kalsın, sahneyi örtmesin
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_theme_constant_override("separation", 6)
	_kok.add_child(_menu)


func _balon_kur() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("241915e8")
	s.border_color = Color("968f6d")
	s.set_border_width_all(1)
	s.set_content_margin_all(5)
	s.content_margin_left = 8
	s.content_margin_right = 8
	_balon.add_theme_stylebox_override("panel", s)
	_soz.add_theme_font_size_override("font_size", 14)
	_soz.add_theme_color_override("font_color", KREM)
	_balon.add_child(_soz)
	_balon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balon.visible = false
	_balon.draw.connect(func() -> void:
		var x := clampf(_uc, 9.0, _balon.size.x - 9.0)      # kenara dayanan balonun ucu yine konuşandadır
		_balon.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, _balon.size.y - 1), Vector2(x + 5, _balon.size.y - 1), Vector2(x, _balon.size.y + 6)]), Color("241915e8"))
		if _telsiz:                                     # telsizden gelen söz: köşede iki dalga
			for r: float in [4.0, 7.0]:
				_balon.draw_arc(Vector2(2, 2), r, PI, PI * 1.5, 6, Color("f5c542"), 1.0))
	_kok.add_child(_balon)


func _konus(soz: String, kim: Node2D, telsiz: bool) -> void:
	_soz.text = soz
	_konusan = kim
	_telsiz = telsiz
	_balon_sure = 3.6
	_balon.size = Vector2.ZERO
	_balon.visible = true


func _process(dt: float) -> void:
	_zaman += dt
	var g := _kok.get_viewport_rect().size
	_kenar_payi(g)
	var oyunda := oyun != null and not oyun.vitrin and not oyun.varis and _menu.get_child_count() == 0 and girdi.acik
	for n: CanvasItem in [_cizim, _ode, _dur]:
		n.visible = oyunda
	if not oyunda and not (oyun != null and _balon.visible):
		return
	girdi.ode_yeri = Vector2(g.x - 54 - _pay.y, g.y - 50)
	girdi.dur_yeri = Vector2(g.x - 26 - _pay.y, 24)
	_ode.position = girdi.ode_yeri
	_dur.position = girdi.dur_yeri
	_dur.modulate.a = 0.4
	if oyunda:
		var h := oyun.lider.odeme_hedefi()
		girdi.ode_acik = h != null
		_ode.texture = preload("res://assets/arayuz/cevir.png") if h != null and h.sure > 0.0 else preload("res://assets/arayuz/ode.png")   # hurdasız iş: düğmede kol
		_ode.frame = 1 if girdi.ode else 0
		_ode.modulate = Color(1, 1, 1, 0.22) if h == null else Color(1, 1, 1, 1).lerp(Color(1.25, 1.18, 1.05), 0.5 + 0.5 * sin(_zaman * 4.0))
		_dusen -= dt
		_esne -= dt
		if _goster != oyun.lider.canta:
			if oyun.lider.canta > _goster:
				_dusen = 0.18
				_esne = 0.24
			_goster = oyun.lider.canta
		_cizim.queue_redraw()
	_balon_sure -= dt * (0.0 if get_tree().paused else 1.0)
	if _balon.visible:
		if _balon_sure <= 0.0 or not is_instance_valid(_konusan):
			_balon.visible = false
			return
		var p := _konusan.get_global_transform_with_canvas().origin + Vector2(0, -78)
		var h := oyun.lider.odeme_hedefi()
		var sol := clampf(p.x - _balon.size.x * 0.5, 4.0, g.x - _balon.size.x - 4.0)
		var yuva := h.get_global_transform_with_canvas().origin if h != null and h.gorunur else Vector2(-999, 0)
		if absf(yuva.x - sol - _balon.size.x * 0.5) < _balon.size.x * 0.5 + 50.0:
			p.y = minf(p.y, yuva.y - 17.0 - Odeme.ARA * ((h.bedel - 1) / Odeme.SATIR))  # yuvaları örtmez
		_balon.position = Vector2(sol, p.y - _balon.size.y).round()
		if absf(_uc - (p.x - _balon.position.x)) > 0.5:
			_uc = p.x - _balon.position.x
			_balon.queue_redraw()
		_balon.modulate.a = clampf(_balon_sure * 4.0, 0.0, 1.0)


func _kenar_payi(g: Vector2) -> void:
	var pencere := Vector2(DisplayServer.window_get_size())
	var alan := Rect2(DisplayServer.get_display_safe_area())
	if OS.has_feature("mobile") and pencere.x > 0.0 and alan.size.x > 0.0:
		_pay = Vector2(maxf(0.0, alan.position.x), maxf(0.0, pencere.x - alan.end.x)) * g.x / pencere.x


## Çanta: ağzından yığılan hurda. İlk parça ortada; her yenisi yukarıdan düşüp oturur, çanta hafif esner.
func _canta_ciz() -> void:
	var o := Vector2(10 + _pay.x, 2)
	var esne := Vector2(0, 1 if _esne > 0.1 else 0)
	_cizim.draw_texture(preload("res://assets/arayuz/canta_arka.png"), o + esne)
	var i := 0
	for satir in YIGIN.size():
		for n: int in YIGIN[satir]:
			if i >= _goster:
				break
			var sut := (n + 1) / 2 * (1 if n % 2 == 1 else -1)
			var x := 37.0 + sut * 9.0 - (4.5 if YIGIN[satir] % 2 == 0 else 0.0) - 6.0
			var dus := -22.0 * (_dusen / 0.18) if i == _goster - 1 and _dusen > 0.0 else 0.0
			_cizim.draw_texture_rect_region(HURDA, Rect2((o + esne + Vector2(x, 32.0 - satir * 6.0 + (i * 7) % 2 + dus)).round(), Vector2(12, 12)), Rect2(12 * ((i * 5) % 3), 0, 12, 12))
			i += 1
	_cizim.draw_texture(preload("res://assets/arayuz/canta_on.png"), o + esne)


# --- Perde yazıları (açılış, duraklat, kapanış, kaybetme) ---

func menu_ac(baslik: String, secenekler: Array, koyuluk: float, buyuk := 26) -> void:
	menu_kapat()
	girdi.acik = false
	perde_gec(koyuluk, 0.5)
	if baslik != "":
		var b := Label.new()
		b.text = baslik
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", buyuk)
		b.add_theme_color_override("font_color", KREM)
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		_menu.add_child(b)
		var ara := Control.new()
		ara.custom_minimum_size.y = 14
		_menu.add_child(ara)
	for s: Array in secenekler:
		var d := Button.new()
		d.text = s[0]
		d.name = String(s[1])
		d.flat = true
		d.focus_mode = Control.FOCUS_NONE
		d.custom_minimum_size = Vector2(180, 40)
		d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		d.add_theme_font_size_override("font_size", 18)
		d.add_theme_color_override("font_color", KREM)
		d.add_theme_color_override("font_hover_color", Color("f5c542"))
		d.add_theme_color_override("font_pressed_color", Color("f5c542"))
		d.pressed.connect(func() -> void: secildi.emit(s[1]))
		_menu.add_child(d)


## Emeği geçenler: başlığın altında küçük satırlar ve seçenekler.
func emek_ac(baslik: String, satirlar: String, secenekler: Array) -> void:
	menu_ac(baslik, secenekler, 0.86, 22)
	var b := Label.new()
	b.text = satirlar
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_constant_override("line_spacing", 1)
	b.add_theme_color_override("font_color", KREM)
	_menu.add_child(b)
	_menu.move_child(b, 2)
	_menu.offset_bottom = 0
	for s: Array in secenekler.slice(1):                    # ilki büyük, gerisi küçük durur
		var d := secenek(s[1])
		d.custom_minimum_size.y = 28
		d.add_theme_font_size_override("font_size", 12)


## Uzun metin: parmakla kaydırılır, altında tek seçenek.
func lisans_ac(metinler: PackedStringArray, secenekler: Array) -> void:
	menu_ac("", secenekler, 0.94)
	_menu.offset_bottom = 0
	var k := ScrollContainer.new()
	k.name = "metin"
	k.custom_minimum_size = Vector2(560, 290)
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	k.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_constant_override("separation", 12)
	for m in metinler:
		var b := Label.new()
		b.text = m
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 10)
		b.add_theme_color_override("font_color", KREM)
		l.add_child(b)
	k.add_child(l)
	_menu.add_child(k)
	_menu.move_child(k, 0)


## Tek geçiş yürür: yenisi başlayınca eskisi durur.
func perde_gec(koyuluk: float, sure: float) -> void:
	if _perde_tw != null:
		_perde_tw.kill()
	_perde_tw = create_tween()
	_perde_tw.tween_property(_perde, "color:a", koyuluk, sure)


func menu_kapat() -> void:
	_menu.offset_bottom = -84
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	perde_gec(0.0, 0.6)


## Açık seçeneklerin düğmesi (sürücü ve testler dokunacağı yeri buradan görür).
func secenek(ne: StringName) -> Button:
	return _menu.get_node_or_null(String(ne)) as Button


func karart() -> void:
	_perde.color.a = 1.0
