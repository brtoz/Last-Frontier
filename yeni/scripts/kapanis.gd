class_name Kapanis
extends Node2D
## Oyunun iki kapanışı, aynı süre ve aynı müzik: yayından sonra direğin dibinde gün doğumu ve ufukta yanan dört ışık;
## kapıdan sonra sıcak bir oda ve camın ardında bekleyen Denek 0. Yanımızda kim kaldıysa oradadır.
## `Oyun`un vitrininde durur: `mola` = {son, kisiler: [[rol, yaralı]], gelenler}.

## Son cümlenin ve emeği geçenlerin anı.
const SOZ := 9.5
const SURE := 14.5
## Geride bıraktığımız dört yer, yanma sırasıyla: ateş, hastane penceresi, projektör, baca. [x, y, renk, boy]
const ISIKLAR := [[-236.0, -118.0, Color("f58a3c"), 2], [-160.0, -131.0, Color("ffe3a0"), 2], [150.0, -124.0, Color("e8f0da"), 3], [262.0, -136.0, Color("d9733a"), 2]]

var oyun: Oyun
var saat := 5.5
var _t := 0.0
var _x := 0.0
var _yayin := true
var _haleler: Array[Sprite2D] = []
var _cam: AnimatedSprite2D
var _ufuk := Node2D.new()
var _duvar := Node2D.new()
var _direk := Node2D.new()


func kur(o: Oyun) -> void:
	oyun = o
	_yayin = o.mola.son == "yayin"
	_x = o.B.mola_x
	saat = 5.0 if _yayin else 18.9
	for e in o.enkazlar:
		e.visible = false
	o.arac.visible = false
	o.arac.set_process(false)
	o.arac.set_physics_process(false)
	o._kamera_x = _x + 20.0
	if _yayin:
		_disarisi()
	else:
		_icerisi()
	_kisiler()


func _disarisi() -> void:
	for c in oyun.get_children():                           # ateşin arkasında çalı kalmaz
		if c is Sprite2D and absf(c.position.x - _x - 62.0) < 34.0 and c.z_index > -9 and c != oyun._ates:
			c.visible = false
	oyun._ates.position.x = _x + 62.0
	oyun.yasam._kivilcim.position.x = _x + 62.0
	oyun._sus("yapi/yayin", _x - 74.0, -9)
	_direk.z_index = -8
	oyun.manzara.isiksiz(_direk)
	_direk.draw.connect(_direk_ciz)
	add_child(_direk)
	_ufuk.z_index = -53                                     # yakın ormanın önünde, uzakta
	oyun.manzara.isiksiz(_ufuk)
	_ufuk.draw.connect(func() -> void:
		for i in ISIKLAR.size():
			var v: Array = ISIKLAR[i]
			if _t > _an(i):
				var yer := Vector2(_x + 20.0 + v[0], v[1])
				_ufuk.draw_rect(Rect2(yer, Vector2(v[3], v[3])), v[2])
				_iz_ciz(i, yer, clampf((_t - _an(i)) * 0.8, 0.0, 1.0)))
	add_child(_ufuk)
	for v: Array in ISIKLAR:
		var h := Sprite2D.new()
		h.texture = Resim.isik(18)
		h.position = Vector2(_x + 21.0 + v[0], v[1] + 1.0)
		h.z_index = -53
		h.modulate = Color(v[2], 0.0)
		oyun.manzara.parlat(h)
		add_child(h)
		_haleler.append(h)


## Uzaktaki dört yer küçük bir izden tanınır: ateşin dumanı, hastanenin iki penceresi, projektörün ışını, bacanın tütüşü.
func _iz_ciz(i: int, yer: Vector2, pay: float) -> void:
	match i:
		1: _ufuk.draw_rect(Rect2(yer + Vector2(5, 0), Vector2(2, 2)), Color("ffe3a0", pay))
		2: _ufuk.draw_colored_polygon(PackedVector2Array([yer + Vector2(1, 1), yer + Vector2(-46, -24) * pay, yer + Vector2(-40, -31) * pay]), Color(0.91, 0.94, 0.85, 0.2 * pay))
		_:
			for n in 5:                                     # yükselip dağılan duman
				var q := fmod(_t * 0.16 + n * 0.2, 1.0)
				_ufuk.draw_rect(Rect2((yer + Vector2(1.0 + 9.0 * q * q + sin(q * 7.0 + n), -4.0 - 30.0 * q)).round(), Vector2.ONE * (2.0 if q < 0.6 else 3.0)), Color(0.45, 0.40, 0.46, 0.55 * (1.0 - q) * pay))


## Yayın sürüyor: direğin basamakları soluk yanar, tepesinden halkalar çıkar.
func _direk_ciz() -> void:
	var x := _x - 74.0
	for i in 9:
		_direk.draw_rect(Rect2(x - 11, -59.0 - 28.0 * i, 22, 2), Color(Tesis.SOGUK, 0.75 + 0.25 * sin(_t * 2.0 - i * 0.7)))
	for r in 3:
		var q := fmod(_t * 0.28 + r / 3.0, 1.0)
		_direk.draw_arc(Vector2(x, -262), 8.0 + 120.0 * q, 0.0, TAU, 48, Color(Tesis.SOGUK, 0.34 * (1.0 - q)), 1.0)


func _an(i: int) -> float:
	return 3.0 + 1.5 * i


func _icerisi() -> void:
	_duvar.z_index = -48                                    # salonun ve tavanın önünde kaplamalı duvar
	_duvar.draw.connect(_duvar_ciz)
	oyun.manzara.isiksiz(_duvar)                            # ışığını hâleden alır: bütün ekranı üç nokta ışık boyamaz
	_duvar.modulate = Color(1.16, 1.06, 0.94)
	add_child(_duvar)
	oyun.manzara.yer_gunduz = Color(1.0, 0.95, 0.87)
	oyun.yasam.sus()
	for c in oyun.get_children():                           # yerleşim, jeneratör ve moloz dışarıda kaldı
		if c is Node2D and not (c is Figur or c is Manzara or c is Camera2D):
			c.visible = false
	for k in oyun.manzara._katmanlar:                       # duvar ve tahta döşeme hepsini örter
		k.visible = false
	oyun.manzara._gok_kutu.visible = false
	var ranza := Resim.dur("dunya/son_ranza", 2)
	ranza.position = Vector2(_x - 232.0, 2)
	ranza.z_index = -7
	add_child(ranza)
	var uyku := Resim.dur("dunya/son_ranza", 2)             # biri uyuyor: oyunda nöbetsiz ilk gece
	uyku.position = Vector2(_x + 272.0, 2)
	uyku.frame = 1
	uyku.z_index = -7
	add_child(uyku)
	oyun._sus("dunya/son_masa", _x + 150.0, -4)
	oyun._sus("dunya/son_tufek", _x - 160.0, -7)            # tüfekler duvarda
	oyun._sus("dunya/son_raf", _x + 150.0, -7).position.y = -84
	var p := oyun._sus("dunya/son_pencere", _x - 62.0, -9)
	p.position.y = -58
	var boy: int = oyun.mola.get("boy", 1)
	_cam = AnimatedSprite2D.new()
	_cam.sprite_frames = Resim.denek(boy)
	_cam.position = Vector2(_x - 62.0, -118.0 + 33.0 * Resim.BOY[boy])
	_cam.offset.y = -48 if boy == 0 else -64
	_cam.z_index = -8
	_cam.flip_h = true
	_cam.modulate = Color(0.34, 0.44, 0.50, 0.0)            # karaltısı; içeri bakmaz, kapısını bekler
	oyun.manzara.isiksiz(_cam)
	add_child(_cam)
	_cam.play(&"idle")
	_cam.speed_scale = 0.6
	var cam := oyun._sus("dunya/son_cam", _x - 62.0, -8)
	cam.position.y = -58
	oyun.manzara.isiksiz(cam)
	for x: float in [-170.0, 60.0, 250.0]:
		var l := oyun.manzara.lamba(self, Vector2(_x + x, -150), 104, Color("f5b75a"), 0.45)
		l.z_index = -8
		oyun.manzara.hep_yak(l)


## Sıcak bir oda: tahta kaplama, tavan kirişi, üç ampul, döşeme.
func _duvar_ciz() -> void:
	var sol := _x - 460.0
	_duvar.draw_rect(Rect2(sol, -300, 960, 304), Color("6e5c4a"))
	for i in 30:
		_duvar.draw_rect(Rect2(sol + 32.0 * i, -218, 1, 222), Color("5a4a3b"))
		_duvar.draw_rect(Rect2(sol + 32.0 * i + 1, -218, 1, 222), Color("7a6853"))
	_duvar.draw_rect(Rect2(sol, -300, 960, 78), Color("3d352c"))
	_duvar.draw_rect(Rect2(sol, -222, 960, 5), Color("8a745c"))
	_duvar.draw_rect(Rect2(sol, -217, 960, 2), Color("463a2e"))
	for i in 6:                                             # tavan kirişleri
		_duvar.draw_rect(Rect2(sol + 60.0 + 160.0 * i, -300, 14, 78), Color("4f4438"))
		_duvar.draw_rect(Rect2(sol + 60.0 + 160.0 * i, -300, 2, 78), Color("635646"))
	_duvar.draw_rect(Rect2(sol, -14, 960, 3), Color("463a2e"))
	_duvar.draw_rect(Rect2(sol, -11, 960, 1), Color("8a745c"))
	_duvar.draw_rect(Rect2(sol, 0, 960, 70), Color("54432f"))
	for v: Array in [[0, 3, "9a7a56"], [3, 15, "6b543c"], [19, 18, "5e4934"], [38, 32, "4a3a2b"]]:
		_duvar.draw_rect(Rect2(sol, v[0], 960, v[1]), Color(v[2]))
	for i in 30:
		_duvar.draw_rect(Rect2(sol + 37.0 * i, 4, 1, 14), Color("4a3a2b"))
		_duvar.draw_rect(Rect2(sol + 17.0 + 41.0 * i, 20, 1, 17), Color("41332a"))
	for x: float in [-170.0, 60.0, 250.0]:
		_duvar.draw_rect(Rect2(_x + x, -222, 1, 66), Color("2c251f"))
		_duvar.draw_rect(Rect2(_x + x - 5, -157, 11, 3), Color("2c251f"))
		_duvar.draw_rect(Rect2(_x + x - 2, -154, 5, 5), Color("ffe9b0"))


func _koy(f: Figur, x: float, y: int, anim: StringName) -> void:
	f.visible = true
	f.set_physics_process(false)
	f.position.x = _x + x
	f.bak(y)
	f.cizim.play(anim)


func _kisiler() -> void:
	_koy(oyun.lider, 24.0, 1, &"idle")
	_koy(oyun.ece, 96.0, -1, &"sit")
	var i := 0
	for ad: String in oyun.mola.get("gelenler", []):
		var y := oyun._yoldas_yap(StringName(ad), Yoldas.EVDE, 0.0)
		_koy(y, [-6.0, 124.0, 150.0][i % 3], 1 if i % 3 == 0 else -1, &"sit" if ad == "kemal" else &"idle")
		i += 1
	i = 0
	for v: Array in oyun.mola.get("kisiler", []):
		var k := oyun._kisi_yap(0.0, StringName(v[0]))
		var sol := i % 2 == 0
		var sira := int(i / 2.0)
		_koy(k, -34.0 - 28.0 * sira if sol else 178.0 + 28.0 * sira, 1 if sol else -1, &"sit" if k.cizim.sprite_frames.has_animation(&"sit") else &"idle")
		if v[1]:                                            # son gece vurulan: kolunu tutar
			k.cizim.play(&"injured")
			k.cizim.stop()
			k.cizim.frame = 1
		i += 1


func _process(dt: float) -> void:
	var once := _t
	_t += dt
	if _yayin:
		saat = lerpf(5.0, 6.3, clampf(_t / SURE, 0.0, 1.0))
		for i in _haleler.size():
			_haleler[i].modulate.a = clampf((_t - _an(i)) * 1.5, 0.0, 1.0) * (0.55 + 0.12 * sin(_t * 5.0 + i * 2.0))
			if _t >= _an(i) and once < _an(i):
				oyun.ses.cal(&"dialogue_open", _x, 0.8 + 0.1 * i)
		_ufuk.queue_redraw()
		_direk.queue_redraw()
	else:
		_cam.modulate.a = clampf((_t - 4.0) / 2.5, 0.0, 1.0)
	if _t >= SOZ and once < SOZ:
		var soz: String = oyun.mola.get("soz", "")
		if soz != "":
			oyun.konus.emit(soz, oyun.ece, false)
