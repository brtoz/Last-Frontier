class_name Yasam
extends Node2D
## Ormanın küçük yaşamı: düşen yaprak, yerde eşinip lider yaklaşınca havalanan kuşlar, akşam geçen sürü, ateşin kıvılcımı.
## Oyunun kuralına karışmaz.

const KUS := preload("res://assets/dunya/kus.png")
## Kaçan kuş bu kadar sonra döner (sn).
const DONUS := 55.0

var oyun: Oyun
## Her kuş: [çizim, yuvası, hız (yerdeyse sıfır), dönüşe kalan süre, evre]
var _kuslar: Array[Array] = []
var _suru: Array[Sprite2D] = []
var _suru_t := -1.0
var _suru_gun := 0
var _suru_yon := 1
var _suru_hiz := 42.0
var _yaprak := CPUParticles2D.new()
var _kivilcim := CPUParticles2D.new()
var _zar := RandomNumberGenerator.new()
var _yagmur: CPUParticles2D
## Yere düşen damlanın sıçraması.
var _sicrama: CPUParticles2D


func _ready() -> void:
	_zar.seed = 11
	for x in oyun.B.kuslar:
		for i in _zar.randi_range(2, 4):
			var s := _kus(-3)
			s.position = Vector2(x + _zar.randf_range(-34, 34), -4)
			s.flip_h = _zar.randf() < 0.5
			_kuslar.append([s, s.position, Vector2.ZERO, 0.0, _zar.randf() * 9.0])
	for i in 9:
		_suru.append(_kus(-52))
		_suru[i].visible = false
	_yaprak.z_index = 5
	_yaprak.amount = 12
	_yaprak.lifetime = 13.0
	_yaprak.preprocess = 13.0
	_yaprak.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_yaprak.emission_rect_extents = Vector2(430, 30)
	_yaprak.direction = Vector2(-0.4, 1)
	_yaprak.spread = 25.0
	_yaprak.gravity = Vector2(-1.2, 0.6)
	_yaprak.initial_velocity_min = 14.0
	_yaprak.initial_velocity_max = 22.0
	_yaprak.scale_amount_min = 1.0
	_yaprak.scale_amount_max = 2.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.set_color(0, Color("9c4526"))
	g.set_color(1, Color("d59a3c"))
	g.set_offset(1, 0.6)
	if not oyun.B.yaprak.is_empty():                        # çam iğnesi: ince, seyrek
		g.set_color(0, oyun.B.yaprak[0])
		g.set_color(1, oyun.B.yaprak[1])
		_yaprak.scale_amount_max = 1.0
	_yaprak.color_initial_ramp = g
	_yaprak.emitting = not oyun.B.yagmur and oyun.B.isik_en_cok == 0                    # yağmurlu bölgenin ağaçları çıplak
	_yaprak.visible = _yaprak.emitting
	add_child(_yaprak)
	_kivilcim.position = Vector2(oyun.B.ates_x, -14)
	_kivilcim.z_index = 5
	_kivilcim.amount = 7
	_kivilcim.lifetime = 1.8
	_kivilcim.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_kivilcim.emission_rect_extents = Vector2(5, 2)
	_kivilcim.direction = Vector2(0.15, -1)
	_kivilcim.spread = 16.0
	_kivilcim.gravity = Vector2(3, -4)
	_kivilcim.initial_velocity_min = 10.0
	_kivilcim.initial_velocity_max = 24.0
	_kivilcim.color = Color("f5a942")
	oyun.manzara.isiksiz(_kivilcim)
	add_child(_kivilcim)
	if oyun.B.yagmur:
		_yagmur_kur()


## İnce, seyrek yağmur; yuva patlayınca diner.
func _yagmur_kur() -> void:
	var damla := Image.create(1, 9, false, Image.FORMAT_RGBA8)
	damla.fill(Color.WHITE)
	_yagmur = CPUParticles2D.new()
	_yagmur.texture = ImageTexture.create_from_image(damla)
	_yagmur.z_index = 9
	_yagmur.amount = 96
	_yagmur.lifetime = 0.75
	_yagmur.preprocess = 0.75
	_yagmur.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_yagmur.emission_rect_extents = Vector2(430, 40)
	_yagmur.direction = Vector2(-0.14, 1)
	_yagmur.spread = 1.0
	_yagmur.gravity = Vector2.ZERO
	_yagmur.initial_velocity_min = 460.0
	_yagmur.initial_velocity_max = 540.0
	_yagmur.color = Color(0.84, 0.90, 0.95, 0.36)
	add_child(_yagmur)
	var tac := Image.create(4, 2, false, Image.FORMAT_RGBA8)
	for n in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(1, 1), Vector2i(2, 1)]:
		tac.set_pixelv(n, Color.WHITE)
	_sicrama = CPUParticles2D.new()
	_sicrama.texture = ImageTexture.create_from_image(tac)
	_sicrama.z_index = 4
	_sicrama.amount = 22
	_sicrama.lifetime = 0.16
	_sicrama.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sicrama.emission_rect_extents = Vector2(430, 5)
	_sicrama.gravity = Vector2.ZERO
	_sicrama.color = Color(0.80, 0.87, 0.92, 0.42)
	add_child(_sicrama)


func _kus(z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = KUS
	s.hframes = 5
	s.z_index = z
	add_child(s)
	return s


## Patlama: yerdeki her kuş kalkar.
func urkut(x: float) -> void:
	for k in _kuslar:
		if k[2] == Vector2.ZERO:
			_kalk(k, signf(k[0].position.x - x))


## Hava açılınca bir sürü geçer.
func suru_gecir() -> void:
	if _suru_t < 0.0:
		_suru_t = 0.0
		_suru_yon = 1
		_suru_hiz = 42.0


func _kalk(k: Array, yon: float) -> void:
	k[2] = Vector2(yon * _zar.randf_range(80, 130), _zar.randf_range(-95, -60))
	k[3] = DONUS
	(k[0] as Sprite2D).flip_h = yon < 0.0


## Karargâh yıkılınca ateş söner.
func sus() -> void:
	_kivilcim.emitting = false


func _process(dt: float) -> void:
	if _yagmur != null:
		_yagmur.position = oyun.kamera.position + Vector2(30, -210)
		_yagmur.emitting = not oyun.yuva_yok
		_sicrama.position = Vector2(oyun.kamera.position.x, 6)
		_sicrama.emitting = _yagmur.emitting
	_yaprak.position = oyun.kamera.position + Vector2(0, -200)
	var gece := oyun.manzara.karanlik > 0.55
	for k in _kuslar:
		var s: Sprite2D = k[0]
		k[4] += dt
		if k[2] != Vector2.ZERO:
			s.position += k[2] * dt
			s.frame = 2 + int(k[4] * 11.0) % 3
			k[3] -= dt
			if k[3] <= 0.0 and not gece and absf(oyun.lider.position.x - k[1].x) > 420.0:
				k[2] = Vector2.ZERO
				s.position = k[1]
		else:
			s.frame = 1 if fmod(k[4], 2.7) < 0.5 or fmod(k[4], 4.1) < 0.4 else 0
			if gece or _urktu(s.position.x):
				_kalk(k, signf(s.position.x - oyun.lider.position.x))
				if not gece:
					oyun.ses.cal(&"kanat", s.position.x, _zar.randf_range(0.9, 1.2))
		s.visible = s.position.y > -330.0
	_suru_isle(dt)


func _urktu(x: float) -> bool:
	if absf(oyun.lider.position.x - x) < 95.0 and oyun.lider.visible:
		return true
	return oyun.zombi_yakin(x, 80.0) != null


## Alacakaranlık başlarken bir sürü geçer: batıdan doğuya; projektörlü bölgede gecenin ağır yanından ürkmüş, hızlı.
func _suru_isle(dt: float) -> void:
	if oyun.B.isik_en_cok > 0:                              # yer altında kuş yok
		return
	if _suru_t < 0.0:
		if not oyun.vitrin and not oyun.gece and (oyun.isaret_vakti() if oyun.projektor != null and not oyun.yuva_yok else oyun.gun_kalan() < oyun.A.alaca - 2.0) and _suru_gun != oyun.gun:
			_suru_gun = oyun.gun
			_suru_t = 0.0
			_suru_yon = 1
			_suru_hiz = 42.0
			if oyun.isaret_vakti():
				_suru_yon = -oyun.agir_yan()
				_suru_hiz = 74.0
				oyun.ses.cal(&"kanat", oyun.lider.position.x - _suru_yon * 300.0)
		return
	_suru_t += dt
	for i in _suru.size():
		var s := _suru[i]
		var sira := absi(i - 4)
		s.visible = _suru_t < 24.0
		s.frame = 2 + int(_suru_t * 7.0 + i * 1.3) % 3
		s.flip_h = _suru_yon < 0
		s.position = oyun.kamera.position + Vector2((-430.0 + _suru_t * _suru_hiz - sira * 15.0 + 3.0 * sin(i * 4.0)) * _suru_yon, -96.0 + (i - 4) * 5.0 + 3.0 * sin(_suru_t * 1.1 + i))
	if _suru_t >= 24.0:
		_suru_t = -1.0
