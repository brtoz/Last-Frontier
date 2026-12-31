class_name Kapanis
extends Node2D
## Oyunun iki kapanışı, aynı süre ve aynı müzik: yayından sonra direğin dibinde gün doğumu ve ufukta yanan dört ışık;
## kapıdan sonra sıcak bir oda ve camın ardında bekleyen Denek 0. Yanımızda kim kaldıysa oradadır.
## `Oyun`un vitrininde durur: `mola` = {son, kisiler: [[rol, yaralı]], gelenler}.

## Son cümlenin ve emeği geçenlerin anı.
const SOZ := 9.5
const SURE := 14.5
## Geride bıraktığımız dört yer, yanma sırasıyla: ateş, hastane penceresi, projektör, baca. [x, y, renk, boy]
const ISIKLAR := [[-236.0, -118.0, Color("f58a3c"), 2], [-96.0, -131.0, Color("ffe3a0"), 2], [150.0, -124.0, Color("e8f0da"), 3], [262.0, -136.0, Color("d9733a"), 2]]

var oyun: Oyun
var saat := 5.5
var _t := 0.0
var _x := 0.0
var _yayin := true
var _haleler: Array[Sprite2D] = []
var _cam: AnimatedSprite2D
var _ufuk := Node2D.new()
var _duvar := Node2D.new()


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
	_ufuk.z_index = -53                                     # yakın ormanın önünde, uzakta
	oyun.manzara.isiksiz(_ufuk)
	_ufuk.draw.connect(func() -> void:
		for i in ISIKLAR.size():
			var v: Array = ISIKLAR[i]
			if _t > _an(i):
				_ufuk.draw_rect(Rect2(_x + 20.0 + v[0], v[1], v[3], v[3]), v[2]))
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


func _an(i: int) -> float:
	return 3.0 + 1.5 * i


func _icerisi() -> void:
	_duvar.z_index = -51                                    # salonun önünde kaplamalı duvar
	_duvar.draw.connect(_duvar_ciz)
	add_child(_duvar)
	oyun._ates.visible = false
	oyun.yasam.sus()
	oyun.yasam._kivilcim.visible = false
	oyun._sus("dunya/son_ranza", _x - 214.0, -7)
	oyun._sus("dunya/son_ranza", _x + 262.0, -7)
	oyun._sus("dunya/son_masa", _x + 150.0, -4)
	var p := oyun._sus("dunya/son_pencere", _x - 62.0, -9)
	p.position.y = -52
	_cam = AnimatedSprite2D.new()
	_cam.sprite_frames = Resim.karakter("denek", Resim.DENEK)
	_cam.position = Vector2(_x - 62.0, -106)
	_cam.z_index = -8
	_cam.flip_h = true
	_cam.modulate = Color(0.62, 0.72, 0.76, 0.0)
	oyun.manzara.isiksiz(_cam)
	add_child(_cam)
	_cam.play(&"idle")
	for x: float in [-200.0, 60.0, 250.0]:
		var l := oyun.manzara.lamba(self, Vector2(_x + x, -150), 104, Color("f5b75a"), 0.6)
		l.z_index = -8
		oyun.manzara.hep_yak(l)


## Sıcak bir oda: tahta kaplama, üstünde raf ve boru, tavanda üç ampul.
func _duvar_ciz() -> void:
	var sol := _x - 420.0
	_duvar.draw_rect(Rect2(sol, -300, 880, 304), Color("6e5c4a"))
	for i in 28:
		_duvar.draw_rect(Rect2(sol + 32.0 * i, -218, 2, 222), Color("574738"))
		_duvar.draw_rect(Rect2(sol + 32.0 * i + 2, -218, 1, 222), Color("7d6a55"))
	_duvar.draw_rect(Rect2(sol, -222, 880, 5), Color("8a745c"))
	_duvar.draw_rect(Rect2(sol, -217, 880, 2), Color("463a2e"))
	_duvar.draw_rect(Rect2(sol, -300, 880, 78), Color("4c4338"))
	_duvar.draw_rect(Rect2(sol, -14, 880, 3), Color("463a2e"))
	for x: float in [-200.0, 60.0, 250.0]:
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
	else:
		_cam.modulate.a = clampf((_t - 4.0) / 2.5, 0.0, 1.0)
	if _t >= SOZ and once < SOZ:
		var soz: String = oyun.mola.get("soz", "")
		if soz != "":
			oyun.konus.emit(soz, oyun.ece, false)
