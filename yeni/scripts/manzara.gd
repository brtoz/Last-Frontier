class_name Manzara
extends Node2D
## Gökyüzü, kayan arka plan katmanları, dünyanın karartması ve gece ışıkları. Saati `Oyun` verir.

const SAATLER: Saatler = preload("res://data/saatler.tres")
const KATMAN := preload("res://shaders/katman.gdshader")
const KENAR := preload("res://shaders/kenar.gdshader")
## [çizim, yanal hız, alt kenarın y'si, pus, z, rüzgâr px/sn, saydamlık]
const KATMANLAR := [
	["bulut", 0.04, -156, 0.45, -60, 1.5, 0.8],
	["uzak", 0.10, 4, 0.76, -58, 0.0, 1.0],
	["orman_uzak", 0.28, 4, 0.66, -57, 0.0, 1.0],
	["orman_orta", 0.55, 14, 0.52, -56, 0.0, 1.0],
	["sis", 0.68, 2, 0.85, -55, 4.0, 1.0],
	["orman_yakin", 0.82, 6, 0.32, -54, 0.0, 1.0],
	["zemin", 1.0, 117, 0.0, -53, 0.0, 1.0],
	["zemin_ot", 1.0, 5, 0.0, 8, 0.0, 1.0],
	["on_plan", 1.25, 70, 0.0, 20, 0.0, 1.0],
]
## Yer altı: gökyüzü yok; uzakta beton salon, yanında kolonlar, üstte tavan.
const YER_ALTI := [
	["uzak", 0.30, 4, 0.30, -58, 0.0, 1.0],
	["orman_yakin", 0.80, 6, 0.10, -54, 0.0, 1.0],
	["zemin", 1.0, 117, 0.0, -53, 0.0, 1.0],
	["tavan", 1.0, -252, 0.05, -50, 0.0, 1.0],
	["zemin_ot", 1.0, 5, 0.0, 8, 0.0, 1.0],
	["on_plan", 1.25, 70, 0.0, 20, 0.0, 1.0],
]
## Yer altının ışığı: [lambaların altı, gece]. Güneş yoktur, akşam turuncuya dönmez; gölgeyi `Tesis` lamba lamba çeker.
const YER_ISIK: Array[Color] = [Color(0.95, 0.98, 0.98), Color(0.37, 0.45, 0.56)]
## Saat -> dünyanın karartması.
const KARARTMA := [[5.4, Color("5f73b5")], [6.0, Color("c8d2e8")], [7.2, Color("ffffff")], [13.0, Color("ffffff")], [16.6, Color("fff0d6")], [19.2, Color("ffc9a0")], [20.6, Color("5f73b5")], [29.4, Color("5f73b5")]]
## Klasöre göre her katmanın çizilecek satırları [ilk, son): üstündeki boş satırlar ve öndeki dolu katmanın örttükleri
## telefonda boşuna doldurulmasın. `gok`: gökyüzünün göründüğü son y. Klasörü ya da adı yazılmayan katman bütün çizilir.
## Çizim değişince yeniden ölçülür; `test_katman_kirpma` denetler.
const KIRP := {
	"ortam": {gok = -62, bulut = [20, 83], uzak = [40, 136], orman_uzak = [43, 163], orman_orta = [58, 213], sis = [23, 64], orman_yakin = [39, 250], zemin_ot = [5, 15], on_plan = [15, 60]},
	"ortam_hastane": {gok = -74, bulut = [0, 144], uzak = [34, 138], orman_uzak = [19, 163], orman_orta = [26, 213], sis = [23, 64], orman_yakin = [56, 250], zemin_ot = [6, 12], on_plan = [15, 60]},
	"ortam_kontrol": {gok = -69, bulut = [20, 83], uzak = [42, 136], orman_uzak = [48, 163], orman_orta = [53, 213], sis = [23, 64], orman_yakin = [38, 250], zemin_ot = [6, 12], on_plan = [15, 60]},
	"ortam_sanayi": {gok = -35, bulut = [26, 83], uzak = [0, 140], orman_uzak = [2, 157], orman_orta = [111, 213], sis = [23, 64], orman_yakin = [88, 250], zemin_ot = [6, 12], on_plan = [15, 60]},
	"ortam_yeralti": {gok = -296, uzak = [0, 300], orman_yakin = [0, 300], tavan = [0, 42], zemin_ot = [0, 16], on_plan = [14, 60]},
}
const KENAR_RENK := {&"lider": [Color("e09a55"), 0.45], &"kisi": [Color("8babd2"), 0.3], &"zombi": [Color("8fae86"), 0.32], &"tukuren": [Color("d2dc8a"), 0.6], &"iri": [Color("c98a5a"), 0.55], &"denek": [Color("a8d6d0"), 0.7]}
## Saat -> yer sisinin yoğunluğu: sabah kalın, öğlen ince, gece ayın altında soluk.
const SIS := [[5.4, 0.62], [6.8, 0.9], [9.5, 0.4], [13.0, 0.2], [17.0, 0.28], [19.0, 0.55], [20.6, 0.62], [29.4, 0.62]]
## Zeminin görünen boyu; altı ön plan otlarının arkasındadır, boşuna çizilmez.
const ZEMIN_BOY := 56
## Yalnız büyük ışıklar (yarıçapı `YER_R` ve üstü) zemine vurur; küçükler kişileri aydınlatır. Kare süresi için.
const YER_ISIGI := 2
const YER_R := 58
## Bundan küçük fener (duvardaki) yalnız hâledir, çevresini aydınlatmaz.
const NOKTA_R := 40
## Yuvaya yaklaştıkça pus soğur ve kalınlaşır: yuvaya [başlangıç, tam] uzaklık.
const KASVET := [950.0, 150.0]
const KASVET_RENK := Color("5d6a60")
## Ağır havada gökyüzü ve dünya bununla çarpılır.
const AGIR_RENK := Color(0.60, 0.65, 0.70)

## Kapalı havada (yağmur) gökyüzü ve pus bu renge döner; açıklığı saatten gelir.
const KAPALI_RENK := Color(0.93, 1.0, 1.05)
## Yağmurlu havanın `agir` tabanı.
const YAGMUR_AGIR := 0.3

## Arka plan çizimlerinin klasörü (bölgeden).
var ortam := "ortam"
var yer_alti := false
## Yer altında: 0 gündüz .. 1 gece, ateş ve fenerlerin yanma payı, gündüzün rengi (`Oyun` verir).
var yer_koyu := 0.0
var yer_los := 0.0
var yer_gunduz := YER_ISIK[0]
## 0 gündüz .. 1 gece.
var karanlik := 0.0
## Yuvanın çevresindeki soğuk hava, 0..1 (kameranın yerinden).
var kasvet := 0.0
var yuva_x := 0.0
var yuva_yani := 1
## Yuva yok olunca 0'a iner: hava açılır.
var kasvet_gucu := 1.0
## Yuva uyanınca 1'e çıkar: hava ağırlaşır, fenerler gündüz de yanar. Patlayınca ya da dönülünce iner.
var agir := 0.0
## Gökyüzünü örten yağmur bulutu, 0..1; yuva patlayınca açılır.
var kapali := 0.0
var yagisli := false
## Bölgenin kendi havası (`Bolge.hava`, `Bolge.hava_pus`).
var hava := Color(0, 0, 0, 0)
var hava_pus := 1.0
## Uzak pencere yanıyor mu; yalnız yeri yazılmış bölgede kurulur.
var uzak_isik := false
var _uzak: Sprite2D
var _uzak_yer := Vector2.ZERO
## Lambaların yanma payı: karanlıktan ya da ağır havadan.
var _los := 0.0
var _katmanlar: Array[Sprite2D] = []
var _tablo: Array = KATMANLAR
## Katmanların çizilen satırları: x ilk satır, y satır sayısı.
var _satir: Array[Vector2i] = []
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
	_tablo = tablo(ortam)
	for k: Array in _tablo:
		var s := Sprite2D.new()
		var yol := "res://assets/%s/%s.png" % [ortam, k[0]]
		s.texture = load(yol if ResourceLoader.exists(yol) else "res://assets/ortam/%s.png" % k[0])
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.z_index = k[4]
		s.position.y = k[2] - s.texture.get_height()
		var satir: Array = (KIRP.get(ortam, {}) as Dictionary).get(k[0], [0, ZEMIN_BOY if k[0] == "zemin" else s.texture.get_height()])
		_satir.append(Vector2i(satir[0], int(satir[1]) - int(satir[0])))
		s.offset.y = satir[0]                               # yer değil kayma: gölgelendirici satırı buradan bilir
		add_child(s)
		_katmanlar.append(s)
		if k[0] == "zemin":                                 # zemin dünyanın ışığını alır: ateş ve kapı feneri yeri aydınlatır
			s.light_mask = YER_ISIGI
			continue
		var m := ShaderMaterial.new()
		m.shader = KATMAN
		m.set_shader_parameter("pus", k[3] * hava_pus)
		m.set_shader_parameter("alfa", k[6])
		m.set_shader_parameter("dip_pus", 0.25 if float(k[3]) > 0.0 else 0.0)
		m.set_shader_parameter("boy", s.texture.get_height())
		s.material = m


## O klasörün katmanları.
static func tablo(klasor: String) -> Array:
	return YER_ALTI if klasor == "ortam_yeralti" else KATMANLAR


## Uzaktaki binada bir pencere: kapının ardında biri var. `yer`: `orman_orta` çizimindeki yeri (`Bolge.uzak_pencere`).
func uzak_isik_kur(yer: Rect2) -> void:
	_uzak_yer = yer.position
	var img := Image.create(int(yer.size.x), int(yer.size.y), false, Image.FORMAT_RGBA8)
	img.fill(Color("f5c46a"))
	img.fill_rect(Rect2i(0, 0, 12, 4), Color("ffe3a0"))
	img.fill_rect(Rect2i(6, 0, 1, 17), Color("8a5a24"))
	_uzak = Sprite2D.new()
	_uzak.texture = ImageTexture.create_from_image(img)
	_uzak.centered = false
	_uzak.z_index = -56
	isiksiz(_uzak)
	add_child(_uzak)
	uzak_isik = true


## Kapalı havada renk çekilir: aynı açıklıkta soğuk griye döner.
func _ortu(c: Color, pay: float) -> Color:
	var g := c.get_luminance()
	return c.lerp(Color(g * KAPALI_RENK.r, g * KAPALI_RENK.g, g * KAPALI_RENK.b, c.a), kapali * pay)


## Bölgenin havası: aynı açıklıkta `hava` rengine çekilir.
func _havala(c: Color, pay: float) -> Color:
	var g := c.get_luminance()
	return c.lerp(Color(g * hava.r, g * hava.g, g * hava.b, c.a), hava.a * pay)


func kenar(tur: StringName) -> ShaderMaterial:
	return _kenarlar[tur]


func isiksiz(n: CanvasItem) -> void:
	n.material = _isiksiz


## Altındakini aydınlatan parıltı.
func parlat(n: CanvasItem) -> void:
	n.material = _ekle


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
	p.texture = Resim.isik(r)
	p.texture_scale = 2.0
	p.range_item_cull_mask = 1 | YER_ISIGI if r >= YER_R else 1
	p.color = renk
	p.energy = 0.0
	p.set_meta(&"guc", guc)
	s.add_child(p)
	_lambalar.append(s)
	return s


## Yuvaya yaklaştıkça da yanan lamba: baskına götürülen fenerler.
func kasvette_yan(l: Sprite2D) -> Sprite2D:
	l.set_meta(&"kasvetli", true)
	return l


## Gündüz de yanan lamba ya da pencere: arkada bırakılan ışık.
func hep_yak(l: CanvasItem) -> void:
	l.set_meta(&"hep", true)


## Lambayı kısar ya da açar (0..1).
func lamba_gucu(l: Sprite2D, g: float) -> void:
	l.set_meta(&"guc", g * 0.55)
	l.get_child(0).set_meta(&"guc", g)


func _ara(saat: float) -> Color:
	var h := saat if saat >= 5.4 else saat + 24.0
	for i in KARARTMA.size() - 1:
		if h <= KARARTMA[i + 1][0]:
			return (KARARTMA[i][1] as Color).lerp(KARARTMA[i + 1][1], (h - KARARTMA[i][0]) / (KARARTMA[i + 1][0] - KARARTMA[i][0]))
	return KARARTMA[0][1]


func _egri(tablo: Array, saat: float) -> float:
	var h := saat if saat >= 5.4 else saat + 24.0
	for i in tablo.size() - 1:
		if h <= tablo[i + 1][0]:
			return lerpf(tablo[i][1], tablo[i + 1][1], (h - tablo[i][0]) / (tablo[i + 1][0] - tablo[i][0]))
	return tablo[0][1]


func saat_ver(saat: float) -> void:
	var c := _ara(saat)
	karanlik = clampf((1.0 - c.r) / 0.63, 0.0, 1.0)
	_los = maxf(karanlik, (agir - YAGMUR_AGIR * kapali) * 0.7)   # yağmurun kendi loşluğu lamba yakmaz: gündüz ışık hesabı 1. bölgeyle aynı kalır
	var ortu := Color.WHITE.lerp(AGIR_RENK, agir * (1.0 - karanlik))
	c = _ortu(c, 0.6) * ortu
	if yer_alti:
		karanlik = yer_koyu
		_los = maxf(yer_koyu, yer_los)
		c = yer_gunduz.lerp(YER_ISIK[1], yer_koyu)
	_karart.color = c
	_gok.set_shader_parameter("top", _ortu(SAATLER.color_at(SAATLER.sky_top, saat), 0.85) * ortu)
	_gok.set_shader_parameter("mid", _havala(_ortu(SAATLER.color_at(SAATLER.sky_mid, saat), 0.85), 0.5) * ortu)
	_gok.set_shader_parameter("horizon", _ortu(SAATLER.color_at(SAATLER.sky_horizon, saat), 0.8) * ortu)
	_gok.set_shader_parameter("sun", SAATLER.value_at(SAATLER.sun, saat) * (1.0 - agir * 0.8) * (1.0 - kapali))
	_gok.set_shader_parameter("stars", SAATLER.value_at(SAATLER.stars, saat) * (1.0 - kapali))
	if yer_alti:
		for ad: String in ["top", "mid", "horizon"]:
			_gok.set_shader_parameter(ad, Color(0.08, 0.10, 0.11))
		_gok.set_shader_parameter("sun", 0.0)
		_gok.set_shader_parameter("stars", 0.0)
	var isik := _ortu(SAATLER.color_at(SAATLER.light_color, saat), 0.75) * ortu
	var pus := (_havala(_ortu(SAATLER.color_at(SAATLER.haze_color, saat), 0.85), 1.0) * ortu).lerp(KASVET_RENK * isik, kasvet * 0.75)
	if yer_alti:                                            # pus yok, katmanlar dünyayla aynı ışığı alır
		isik = c
		pus = c * Color(0.38, 0.46, 0.50)
	for i in _katmanlar.size():
		var m := _katmanlar[i].material as ShaderMaterial
		if m == null:
			continue
		m.set_shader_parameter("pus_rengi", pus)
		m.set_shader_parameter("isik", isik)
		if _tablo[i][0] == "sis":
			m.set_shader_parameter("alfa", minf(1.0, _egri(SIS, saat) + kasvet * 0.4))
		elif i == 0 and yagisli:                                   # yağmur bulutu dağılır
			m.set_shader_parameter("alfa", kapali * lerpf(0.9, 0.45, karanlik))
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
	kasvet = kasvet_gucu * smoothstep(-KASVET[0], -KASVET[1], (sol + gorunum.x * 0.5 - yuva_x) * yuva_yani)
	for i in _katmanlar.size():
		var s := _katmanlar[i]
		s.position.x = sol
		s.region_rect = Rect2(fposmod(roundf(sol * _tablo[i][1] + _ruzgar * _tablo[i][5]), s.texture.get_width()), _satir[i].x, gorunum.x + 16.0, _satir[i].y)
	if _uzak != null:
		var k := _katmanlar[3]
		_uzak.visible = uzak_isik
		_uzak.position = Vector2(k.position.x + fposmod(_uzak_yer.x - k.region_rect.position.x, k.texture.get_width()), k.position.y + _uzak_yer.y)
	_gok_kutu.size = Vector2(gorunum.x, gorunum.y - 66.0 + float((KIRP.get(ortam, {}) as Dictionary).get("gok", 6)))   # altını katmanlar ve zemin kapatır
	_gok.set_shader_parameter("size", _gok_kutu.size)
	_gok.set_shader_parameter("ufuk", gorunum.y - 60.0)
	_pencereler = _pencereler.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for n in _pencereler:
		n.modulate.a = (1.0 if n.has_meta(&"hep") else _los) * yanik
	_lambalar = _lambalar.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for i in _lambalar.size():                              # her alev kendi başına titrer
		var l := _lambalar[i]
		var titre := 0.93 + 0.07 * sin(_ruzgar * 9.0 + i * 2.1) * sin(_ruzgar * 5.3 + i)
		var los := maxf(_los, kasvet * 0.85) if l.has_meta(&"kasvetli") else _los
		if l.has_meta(&"hep"):
			los = 1.0
		l.modulate.a = los * yanik * float(l.get_meta(&"guc")) * titre
		var p := l.get_child(0) as PointLight2D
		p.energy = los * yanik * float(p.get_meta(&"guc")) * titre
		p.enabled = los > 0.02 and p.texture.get_width() >= NOKTA_R * 2
