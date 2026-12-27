class_name Manzara
extends Node2D
## Gökyüzü, kayan arka plan katmanları, dünyanın karartması ve gece ışıkları. Saati `Oyun` verir.

const SAATLER: Saatler = preload("res://data/saatler.tres")
const KATMAN := preload("res://shaders/katman.gdshader")
const KENAR := preload("res://shaders/kenar.gdshader")
const EN := 1024
## [çizim, yanal hız, alt kenarın y'si, pus, z, rüzgâr px/sn, saydamlık]
const KATMANLAR := [
	["bulut", 0.04, -150, 0.35, -60, 1.5, 1.0],
	["bulut_alcak", 0.09, -106, 0.5, -59, 2.6, 1.0],
	["uzak", 0.10, 4, 0.76, -58, 0.0, 1.0],
	["orman_uzak", 0.28, 4, 0.60, -57, 0.0, 1.0],
	["orman_orta", 0.55, 14, 0.48, -56, 0.0, 1.0],
	["sis", 0.68, 2, 0.85, -55, 4.0, 0.42],
	["orman_yakin", 0.82, 6, 0.32, -54, 0.0, 1.0],
	["zemin", 1.0, 117, 0.0, -53, 0.0, 1.0],
	["zemin_ot", 1.0, 5, 0.0, 8, 0.0, 1.0],
	["on_plan", 1.25, 80, 0.0, 20, 0.0, 1.0],
]
## Saat -> dünyanın karartması.
const KARARTMA := [[5.4, Color("5f73b5")], [6.0, Color("c8d2e8")], [7.2, Color("ffffff")], [17.4, Color("ffffff")], [19.2, Color("ffc9a0")], [20.6, Color("5f73b5")], [29.4, Color("5f73b5")]]
const KENAR_RENK := {&"lider": [Color("e09a55"), 0.65], &"kisi": [Color("8babd2"), 0.5], &"zombi": [Color("a6c48f"), 0.6]}

## 0 gündüz .. 1 gece.
var karanlik := 0.0
var _katmanlar: Array[Sprite2D] = []
var _gok: ShaderMaterial
var _gok_kutu: ColorRect
var _karart := CanvasModulate.new()
var _kenarlar := {}
var _pencereler: Array[CanvasItem] = []
var _lambalar: Array[Node2D] = []
## Pencere ve lambaların gücü; karargâh yıkılınca 0'a iner.
var yanik := 1.0
var _isiksiz := CanvasItemMaterial.new()
var _ekle := CanvasItemMaterial.new()
var _ruzgar := 0.0


func _init() -> void:
	_isiksiz.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_ekle.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_ekle.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for t: StringName in KENAR_RENK:
		var m := ShaderMaterial.new()
		m.shader = KENAR
		_kenarlar[t] = m


func _ready() -> void:
	var gok_katman := CanvasLayer.new()
	gok_katman.layer = -10
	add_child(gok_katman)
	_gok_kutu = ColorRect.new()
	_gok_kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE   # yoksa dokunmayı yutar
	_gok = ShaderMaterial.new()
	_gok.shader = preload("res://shaders/gokyuzu.gdshader")
	_gok_kutu.material = _gok
	gok_katman.add_child(_gok_kutu)
	add_child(_karart)
	for k: Array in KATMANLAR:
		var s := Sprite2D.new()
		s.texture = load("res://assets/ortam/%s.png" % k[0])
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.z_index = k[4]
		s.position.y = k[2] - s.texture.get_height()
		var m := ShaderMaterial.new()
		m.shader = KATMAN
		m.set_shader_parameter("pus", k[3])
		m.set_shader_parameter("alfa", k[6])
		m.set_shader_parameter("dip_pus", 0.25 if float(k[3]) > 0.0 else 0.0)
		m.set_shader_parameter("boy", s.texture.get_height())
		s.material = m
		add_child(s)
		_katmanlar.append(s)


func kenar(tur: StringName) -> ShaderMaterial:
	return _kenarlar[tur]


func isiksiz(n: CanvasItem) -> void:
	n.material = _isiksiz


## Yalnız karanlıkta görünen, karartılmayan çizim (pencere, zombi gözü).
func pencere(n: CanvasItem) -> void:
	n.material = _isiksiz
	n.modulate.a = karanlik
	_pencereler.append(n)


## Karanlıkta yanan ışık: hâle ve çevresini aydınlatan nokta ışık. `guc` 1 iken tam.
func lamba(kime: Node2D, yer: Vector2, r: int, renk: Color, guc: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Resim.isik(r)
	s.position = yer
	s.modulate = Color(renk, 0.0)
	s.material = _ekle
	s.z_index = 1
	s.set_meta(&"guc", guc * 0.55)
	kime.add_child(s)
	var p := PointLight2D.new()
	p.texture = Resim.isik(r * 2)
	p.color = renk
	p.energy = 0.0
	p.set_meta(&"guc", guc)
	s.add_child(p)
	_lambalar.append(s)
	return s


func _ara(saat: float) -> Color:
	var h := saat if saat >= 5.4 else saat + 24.0
	for i in KARARTMA.size() - 1:
		if h <= KARARTMA[i + 1][0]:
			return (KARARTMA[i][1] as Color).lerp(KARARTMA[i + 1][1], (h - KARARTMA[i][0]) / (KARARTMA[i + 1][0] - KARARTMA[i][0]))
	return KARARTMA[0][1]


func saat_ver(saat: float) -> void:
	var c := _ara(saat)
	_karart.color = c
	karanlik = clampf((1.0 - c.r) / 0.63, 0.0, 1.0)
	_gok.set_shader_parameter("top", SAATLER.color_at(SAATLER.sky_top, saat))
	_gok.set_shader_parameter("mid", SAATLER.color_at(SAATLER.sky_mid, saat))
	_gok.set_shader_parameter("horizon", SAATLER.color_at(SAATLER.sky_horizon, saat))
	_gok.set_shader_parameter("sun", SAATLER.value_at(SAATLER.sun, saat))
	_gok.set_shader_parameter("stars", SAATLER.value_at(SAATLER.stars, saat))
	var pus := SAATLER.color_at(SAATLER.haze_color, saat)
	var isik := SAATLER.color_at(SAATLER.light_color, saat)
	for s in _katmanlar:
		(s.material as ShaderMaterial).set_shader_parameter("pus_rengi", pus)
		(s.material as ShaderMaterial).set_shader_parameter("isik", isik)
	for t: StringName in _kenarlar:
		var r: Color = KENAR_RENK[t][0]
		var m: ShaderMaterial = _kenarlar[t]
		m.set_shader_parameter("rim", Vector3(r.r / maxf(c.r, 0.2), r.g / maxf(c.g, 0.2), r.b / maxf(c.b, 0.2)))
		m.set_shader_parameter("power", smoothstep(0.45, 1.0, karanlik) * float(KENAR_RENK[t][1]))


func _process(dt: float) -> void:
	_ruzgar += dt
	var gorunum := get_viewport_rect().size
	var kam := get_viewport().get_camera_2d()
	if kam == null:
		return
	var sol := roundf(kam.global_position.x + kam.offset.x - gorunum.x * 0.5) - 8.0
	for i in _katmanlar.size():
		var s := _katmanlar[i]
		s.position.x = sol
		s.region_rect = Rect2(fposmod(roundf(sol * KATMANLAR[i][1] + _ruzgar * KATMANLAR[i][5]), EN), 0, gorunum.x + 16.0, s.texture.get_height())
	_gok_kutu.size = Vector2(gorunum.x, gorunum.y)
	_gok.set_shader_parameter("size", Vector2(gorunum.x, gorunum.y - 60.0))
	_pencereler = _pencereler.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for n in _pencereler:
		n.modulate.a = karanlik * yanik
	_lambalar = _lambalar.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	var titre := 0.92 + 0.08 * sin(_ruzgar * 9.0) * sin(_ruzgar * 5.3)
	for l in _lambalar:
		l.modulate.a = karanlik * yanik * float(l.get_meta(&"guc")) * titre
		var p := l.get_child(0) as PointLight2D
		p.energy = karanlik * yanik * float(p.get_meta(&"guc")) * titre
		p.enabled = karanlik > 0.02
