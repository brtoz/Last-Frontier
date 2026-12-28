class_name Arac
extends IsYeri
## Bölgeden çıkaran minibüs: üç parça ödenip onarılır, batı kapısına gelir, hurda verilen kişiler biner,
## kontak ödenince yuvanın yerinde açılan yoldan gider.

const PARCA: Array[StringName] = [&"AR1", &"AR2", &"AR3"]
## Dört yan camın ortası (çizime göre) ve sürücü kabini.
const CAM: Array[float] = [-54.0, -36.0, -18.0, 0.0]

var asama := 0
## Koltuklardakilerin rolleri; kişi binince yerleşimden çıkar.
var yolcular: Array[StringName] = []
var gidiyor := false
var odeme: Odeme
## Son parçayı takan çekiçliler kapıya kadar araçla döner.
var _tasinan: Array[StringName] = []
var _hiz := 0.0
var _motor_t := 0.0
var _yol := 0.0
var _ic: Sprite2D
var _baslar: Array[Sprite2D] = []
var _govde: Sprite2D
var _far: Sprite2D
var _isik: Sprite2D
var _huzme: Sprite2D
## İş sürerken yanında duran parça.
var _parca: Sprite2D
var _egzoz := CPUParticles2D.new()
## Farlar: son parça takılınca ve yola çıkarken açılır, kapıda beklerken sönüktür.
var _far_acik := false
## Çekiç inince ya da biri binince kasanın kısa oynaması.
var _sars := 0.0
## Kontaktan sonra motorun ısındığı süre.
var _isinma := 0.0
var _ses := AudioStreamPlayer2D.new()
var _isindi := false
## Geceyi arabada geçiren varken camdaki loş ışık.
var _gece_isik: Sprite2D


func kur(o: Oyun) -> void:
	oyun = o
	kimlik = &"arac"
	position.x = o.B.arac_x
	z_index = -4
	_ic = _katman("dunya/arac_ic")
	o.manzara.isiksiz(_ic)
	for i in 6:                                             # dört yolcu, Ece, lider
		var b := Sprite2D.new()
		b.region_enabled = true
		b.region_rect = Rect2(26, 26, 17, 14) if i < 4 else [Rect2(34, 26, 9, 14), Rect2(31, 26, 12, 14)][i - 4]
		b.position = _bas_yeri(i)
		b.visible = false
		add_child(b)
		_baslar.append(b)
	_govde = _katman("dunya/arac", 5)
	_isik = _katman("dunya/arac_isik")
	o.manzara.isiksiz(_isik)
	_far = o.manzara.lamba(self, Vector2(72, -18), 84, Color("f5c56a"), 0.85)
	_huzme = Resim.dur("dunya/far_huzme")
	_huzme.centered = false
	_huzme.offset = Vector2.ZERO
	_huzme.position = Vector2(65, -40)
	_huzme.z_index = 2
	_huzme.visible = false
	o.manzara.isiksiz(_huzme)
	add_child(_huzme)
	_gece_isik = o.manzara.lamba(self, Vector2(-9, -41), 45, Color("f5a942"), 0.75)
	_gece_isik.visible = false
	_parca = Resim.dur("dunya/arac_parca", 3)
	_parca.position = Vector2(-90, 1)                       # öbür yanında sandık durur
	_parca.z_index = 3
	add_child(_parca)
	_egzoz.position = Vector2(-66, -8)
	_egzoz.amount = 12
	_egzoz.lifetime = 1.5
	_egzoz.emitting = false
	_egzoz.direction = Vector2(-1, -0.35)
	_egzoz.spread = 14.0
	_egzoz.gravity = Vector2(-6, -16)
	_egzoz.initial_velocity_min = 12.0
	_egzoz.initial_velocity_max = 26.0
	_egzoz.scale_amount_min = 2.0
	_egzoz.scale_amount_max = 4.0
	_egzoz.color = Color(0.62, 0.6, 0.56, 0.4)
	add_child(_egzoz)
	_ses.stream = (load("res://assets/ses/motor.ogg") as AudioStreamOggVorbis).duplicate()
	(_ses.stream as AudioStreamOggVorbis).loop = true
	_ses.max_distance = 900.0
	_ses.attenuation = 1.6
	_ses.volume_db = -12.0
	_ses.position.y = -110
	add_child(_ses)
	odeme = Odeme.yap(&"AR1", 0, -92, _acik, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)
	tazele()


func _katman(yol: String, kare := 1) -> Sprite2D:
	var s := Resim.dur(yol, kare)
	s.position.y = 2
	add_child(s)
	return s


## Yan camlarda birer baş; kabinde lider direksiyonda, Ece yanında.
func _bas_yeri(i: int) -> Vector2:
	return Vector2(CAM[i], -41) if i < 4 else [Vector2(17, -38), Vector2(26, -38)][i - 4]


## Tekerde ve motorda çekiçliler burnun önünde, camda kasanın ortasında çalışır.
func is_x() -> float:
	return position.x + [45.0, 52.0, -18.0][mini(asama, 2)]


func vuruldu() -> void:
	_sars = 0.1


func calisir() -> bool:
	return asama >= PARCA.size()


func kapida() -> bool:
	return calisir() and not gidiyor and is_equal_approx(position.x, oyun.B.kapi_x)


func bos_koltuk() -> int:
	return oyun.A.koltuk - yolcular.size() - _yoldaki()


func _yoldaki() -> int:
	return oyun.kisiler.filter(func(k: Kisi) -> bool: return k.yolcu).size()


## Kişinin başında yolcu yuvası çıkar mı.
func yolcu_alir() -> bool:
	return kapida() and oyun.yuva_yok and not oyun.gece and oyun.gun_kalan() > oyun.A.alaca and bos_koltuk() > 0


## Bu çekiçli bugün hava kararmadan başına gelip çalışabilir mi.
func yetisir(k: Kisi) -> bool:
	var uzak := absf(k.position.x - position.x)
	return k.rol == Kisi.CEKIC and oyun.gun_kalan() > oyun.A.alaca * 0.7 + (0.0 if uzak < 120.0 else uzak / oyun.A.koylu_hiz + 4.0)


## Sıradaki parçanın parası çantada ve lider yakındayken çekiçliler eve dönmez, burada bekler.
func basinda_bekle(k: Kisi) -> bool:
	return not calisir() and kalan <= 0.0 and absf(k.position.x - position.x) < 300.0 \
		and absf(oyun.lider.position.x - position.x) < oyun.A.arac_basi and oyun.lider.canta + odeme.dolu + odeme.yolda >= odeme.bedel


## Akşam eve dönmeyip arabada mı yatacak.
func siginak(k: Kisi) -> bool:
	if calisir():
		return false
	var uzak := absf(k.position.x - position.x)
	return k.isim == self and uzak < absf(k.position.x) or uzak < 120.0 and (kalan > 0.0 or k.icerde or oyun.gece or oyun.akin_var() or basinda_bekle(k))


## Kontağın ilk hurdası düştü: motor ısınıyor, düğme bırakılırsa durur.
func isinir() -> bool:
	return kapida() and odeme.dolu + odeme.yolda > 0


func _acik() -> bool:
	if oyun.gece:
		return false
	if not calisir():
		return kalan <= 0.0 and oyun.seviye(&"K") >= 2 and oyun.kisiler.any(yetisir)
	return kapida() and oyun.yuva_yok and _yoldaki() == 0 and (not yolcular.is_empty() or oyun.koylu_sayisi() == 0)


func _odendi() -> void:
	if calisir():
		oyun.olay.emit(&"odendi", &"kontak")
		oyun.yola_cik()
		return
	kalan = oyun.B.is_yuku[PARCA[asama]]
	oyun.olay.emit(&"odendi", PARCA[asama])
	tazele()


func bitir(_kisi: Kisi) -> void:
	var ad := PARCA[asama]
	asama += 1
	_sars = 0.3
	oyun.toz(position.x + (45.0 if asama < 3 else 0.0))
	oyun.kirinti(Vector2(position.x + (45.0 if asama < 3 else 0.0), -26), [Color("ffe9a0"), Color("e08f42")], 9, 90.0)
	oyun.ses.cal(&"build_done", position.x)
	oyun.ses.cal(&"parca", position.x)
	if asama == 2:                                          # motor bir kez öksürür
		_egzoz.emitting = true
		create_tween().tween_callback(func() -> void: _egzoz.emitting = calisir()).set_delay(0.7)
	if calisir():
		_far_yak(true)
		for k: Kisi in oyun.kisiler.duplicate():
			if k.rol == Kisi.CEKIC and absf(k.position.x - position.x) < 80.0:
				_al(k, _tasinan)
		oyun.ses.cal(&"arac_kalkis", position.x)
	tazele()
	oyun.olay.emit(&"bitti", ad)


func _al(k: Kisi, nereye: Array[StringName]) -> void:
	oyun.dusur(k.position.x, k.cep, 0.0, -24.0)
	_basamak(k)
	nereye.append(k.rol)
	oyun.kisiler.erase(k)
	k.queue_free()


func bin(k: Kisi) -> void:
	_al(k, yolcular)
	oyun.ses.cal(&"kapi", position.x)
	oyun.olay.emit(&"bindi", yolcular[-1])
	tazele()
	otur(yolcular.size() - 1)


## Baş camda aşağıdan yükselir, kasa yaylanır.
func otur(i: int) -> void:
	_sars = 0.16
	var b := _baslar[i]
	b.position = _bas_yeri(i) + Vector2(0, 11)
	create_tween().tween_property(b, "position", _bas_yeri(i), 0.35).set_delay(0.12)


## Binen kişinin son adımı: basamağa çıkar, içerinin gölgesinde kaybolur (yalnız görünüş).
func _basamak(k: Figur) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = k.cizim.sprite_frames
	s.offset = k.cizim.offset
	s.flip_h = k.cizim.flip_h
	s.position = k.position + k.cizim.position
	oyun.add_child(s)
	s.play(&"walk")
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position", s.position + Vector2(5 if not s.flip_h else -5, -6), 0.22)
	tw.tween_property(s, "modulate", Color(0.2, 0.15, 0.12, 0.0), 0.16).set_delay(0.1)
	tw.chain().tween_callback(s.queue_free)


func ece_bindi(e: Figur) -> void:
	_basamak(e)
	oyun.ses.cal(&"kapi", position.x, 1.08)
	tazele()
	otur(4)


## Farlar iki kez kırpışıp yanar.
func _far_yak(ac: bool) -> void:
	_far_acik = ac
	if not ac:
		tazele()
		return
	var tw := create_tween()
	for a: float in [1.0, 0.0, 1.0]:
		tw.tween_callback(func() -> void:
			for n: Sprite2D in [_huzme, _isik, _far]:
				n.visible = a > 0.0)
		tw.tween_interval(0.09)
	tw.tween_callback(tazele)


func git() -> void:
	gidiyor = true
	z_index = 3
	_hiz = 0.0
	_isinma = 1.1
	_ses.pitch_scale = 1.15
	_ses.volume_db = -9.0
	oyun.ses.cal(&"arac_kalkis", position.x)
	oyun.ses.cal(&"kapi", position.x, 0.92)
	create_tween().tween_callback(oyun.ses.cal.bind(&"korna", position.x)).set_delay(0.75)
	_far_yak(true)
	tazele()
	otur(5)


## Kayıtta: yoldayken kapanırsa çekiçliler kapıda iner.
func tasinanlar() -> Array[StringName]:
	return _tasinan


## Kayıttan açılınca: kapıya gelirken farları yanıktır.
func farlar_yolda() -> void:
	_far_acik = calisir() and not kapida()
	tazele()


func _physics_process(dt: float) -> void:
	if oyun.vitrin or oyun.bitti:
		return
	_kasa(dt)
	if not calisir():
		return
	if kapida():
		_kontak_isle()
		_motor(dt)
		return
	if _isinma > 0.0:                                       # motor kasayı titretir, sonra kalkar
		_isinma -= dt
		return
	var hedef := oyun.B.cikis_x if gidiyor else oyun.B.kapi_x
	var tam := oyun.A.arac_hiz * (2.3 if gidiyor else 1.0)
	_hiz = move_toward(_hiz, minf(tam, sqrt(maxf(400.0, 160.0 * absf(hedef - position.x)))) if not gidiyor else tam, 70.0 * dt)
	position.x = move_toward(position.x, hedef, _hiz * dt)
	var once := _yol
	_yol += _hiz * dt
	if gidiyor and int(_yol / 34.0) != int(once / 34.0):
		oyun.kirinti(Vector2(position.x - 50.0, -1), [Color("87664a"), Color("6b4e38")], 4, 46.0)
	_govde.frame = 3 + int(_yol / 7.0) % 2
	if kapida():
		for r in _tasinan:
			oyun._kisi_yap(position.x + 84.0, r)
		_tasinan.clear()
		oyun.olay.emit(&"kapida", &"")
		_far_yak(false)


## Boş koltuk varken kontak ancak sürücü kapısının dibinde çıkar. İlk hurda düşünce motor hırlar, farlar yanar.
func _kontak_isle() -> void:
	odeme.menzil = oyun.A.kontak_menzili if bos_koltuk() > 0 and oyun.koylu_sayisi() > 0 else 0.0
	if isinir() == _isindi:
		return
	_isindi = not _isindi
	_ses.pitch_scale = 1.45 if _isindi else 1.0
	_ses.volume_db = -5.0 if _isindi else -12.0
	_far_yak(_isindi)


## Kasanın oynaması: yolda yaylanır, çekiçle ve binenle titrer; başlar da birlikte.
func _kasa(dt: float) -> void:
	_sars = maxf(0.0, _sars - dt)
	var y := 2.0
	if _isinma > 0.0 or isinir():
		y = 1.0 + float(int(oyun.gecen * 18.0) % 2)
	elif _sars > 0.0:
		y = 2.0 + roundf(sin(_sars * 45.0))
	elif _hiz > 0.0 and not kapida() and fmod(_yol, 46.0) < 9.0:
		y = 1.0
	for s: Sprite2D in [_govde, _ic, _isik]:
		s.position.y = y
	for b in _baslar:
		b.offset.y = y - 2.0


## Çalışan motor sürüyü çeker: kapıda beklerken batıdan ara ara tek zombi gelir.
func _motor(dt: float) -> void:
	if not oyun.yuva_yok or oyun.gece or oyun.gun_kalan() < oyun.A.alaca:
		return
	_motor_t += dt
	if _motor_t >= oyun.B.motor_ara:
		_motor_t = 0.0
		oyun.zombi_yap(minf(-oyun.A.dogus, oyun.lider.position.x - oyun.A.liderden_uzak), &"yuruyen")


func tazele() -> void:
	_govde.frame = mini(asama, 3)
	_ic.visible = calisir()
	for n: Sprite2D in [_isik, _far, _huzme]:
		n.visible = calisir() and _far_acik
	_isik.visible = _isik.visible or oyun.vitrin
	_egzoz.emitting = calisir() and not oyun.vitrin
	_gece_isik.visible = not calisir() and oyun.kisiler.any(func(k: Kisi) -> bool: return k.icerde and absf(k.position.x - position.x) < 120.0)
	_parca.visible = kalan > 0.0 and not calisir()
	_parca.frame = mini(asama, 2)
	if odeme.dolu + odeme.yolda == 0:
		odeme.ad = &"kontak" if calisir() else PARCA[asama]
		odeme.bedel = oyun.B.bedel[odeme.ad]
		odeme.position.x = 34.0 if calisir() else 0.0      # sürücü kapısı
		odeme.ara = oyun.A.kontak_ara if calisir() else 0.0
	for i in 6:
		var ad := ""
		if i < 4:
			var l := yolcular + _tasinan
			if i < l.size():
				ad = Resim.ROL[l[i]]
		elif i == 4 and oyun.ece.bindi:
			ad = "ece"
		elif i == 5 and gidiyor:
			ad = "player"
		_baslar[i].visible = ad != ""
		if ad != "":
			_baslar[i].texture = load("res://assets/karakter/%s_idle.png" % ad)
	if calisir() and not oyun.vitrin and not _ses.playing:
		_ses.play.call_deferred()
