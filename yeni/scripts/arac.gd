class_name Arac
extends IsYeri
## Bölgeden çıkaran minibüs: üç parça ödenip onarılır, kapıya gelir, hurda verilen kişiler biner,
## kontak ödenince yuvanın yerinde açılan yoldan gider. Bölgesine göre kapıda bozulmuş da olabilir (`evde`);
## son parçası da yuvadan çıkan akü olabilir: biri el arabasıyla getirip takar. Ustası olan bölgede (`Bolge.usta`) parçaları
## çekiçliler değil o takar; üçü art arda ödenebilir.
## Kartlı bölgede (`Bolge.kart`) araç, bölgenin kişisi kartını takınca yürür.

const PARCA: Array[StringName] = [&"AR1", &"AR2", &"AR3"]
## Dört yan camın ortası (çizime göre) ve sürücü kabini.
const CAM: Array[float] = [-54.0, -36.0, -18.0, 0.0]

enum {YOK, YOLDA, TAKILI}
## Akü arabasını sürenin arabadan uzaklığı ve arabanın araca bırakıldığı yer.
const SUREN := 24.0
const AKU_YERI := 66.0

var asama := 0
## Parası ödenmiş parça; yalnız ustalı bölgede `asama`nın önüne geçer.
var odenen := 0
## Kapıya gelirken direksiyonda usta var.
var usta_surer := false
## Akü yuvadayken YOK, yerde ya da arabada YOLDA. Kaybolmaz, çalınmaz.
var aku := YOK
var aku_x := 0.0
## Bölgenin kişisi kartını verdi.
var kart := false
## Bölgeye giriyor: hâlâ yürür, birazdan bozulacak.
var geliyor := false
## Koltuklardakilerin rolleri; kişi binince yerleşimden çıkar.
var yolcular: Array[StringName] = []
var gidiyor := false
var odeme: Odeme
## Son parçayı takan çekiçliler kapıya kadar araçla döner.
var _tasinan: Array[StringName] = []
var _inis := 0.0
var _tekledi := false
var _suren: Kisi
var _tuttu := false
var _takma := 0.0
var _aku_araba := Resim.dur("dunya/aku_araba", 2)
## Bütün çizimler; yol batıya gidiyorsa aynası.
var _g := Node2D.new()
var _hiz := 0.0
var _motor_t := 0.0
var _yol := 0.0
var _ic: Sprite2D
var _baslar: Array[Sprite2D] = []
var _govde: Sprite2D
var _far: Sprite2D
var _isik: Sprite2D
var _huzme: Sprite2D
## Ön camdaki kart; sahibi elinden bırakınca görünür.
var _kart: Sprite2D
## İş sürerken yanında duran parça.
var _parca: Sprite2D
var _egzoz := CPUParticles2D.new()
## Farlar: son parça takılınca ve yola çıkarken açılır, kapıda beklerken sönüktür.
var _far_acik := false
## Çekiç inince ya da biri binince kasanın kısa oynaması.
var _sars := 0.0
## Kontaktan sonra motorun ısındığı süre.
var _isinma := 0.0
## Bozuk motorun ince buharı; motor onarılınca kesilir.
var _buhar: CPUParticles2D
var _ses := AudioStreamPlayer2D.new()
var _isindi := false
## Parça takıldıktan sonra çekiçlilerin sıradaki için bekleyeceği süre.
var _bekleme := 0.0
## Geceyi arabada geçiren varken camdaki loş ışık.
var _gece_isik: Sprite2D


func kur(o: Oyun) -> void:
	oyun = o
	kimlik = &"arac"
	position.x = o.B.arac_x
	z_index = -4
	_g.scale.x = o.yy
	add_child(_g)
	_aku_araba.scale.x = -o.yy                              # yuvadan eve bakar
	_aku_araba.z_index = 1
	_aku_araba.visible = false
	o.add_child(_aku_araba)
	_ic = _katman(o.B.arac_ek + "_ic")
	o.manzara.isiksiz(_ic)
	for i in 7:                                             # dört yolcu, Ece, lider, yoldaşlar (kabinde tek baş görünür)
		var b := Sprite2D.new()
		b.region_enabled = true
		b.region_rect = Rect2(26, 26, 17, 14) if i < 4 else [Rect2(34, 26, 9, 14), Rect2(31, 26, 12, 14), Rect2(34, 26, 9, 14)][i - 4]
		b.position = _bas_yeri(i)
		b.visible = false
		_g.add_child(b)
		_baslar.append(b)
	_govde = _katman(o.B.arac_cizim, 5)
	_isik = _katman(o.B.arac_ek + "_isik")
	o.manzara.isiksiz(_isik)
	if o.B.kart:
		_kart = _katman(o.B.arac_ek + "_kart")
	_far = o.manzara.lamba(_g, Vector2(72, -18), 84, Color("f5c56a"), 0.85)
	_huzme = Resim.dur("dunya/far_huzme")
	_huzme.centered = false
	_huzme.offset = Vector2.ZERO
	_huzme.position = Vector2(65, -40)
	_huzme.z_index = 2
	_huzme.visible = false
	o.manzara.isiksiz(_huzme)
	_g.add_child(_huzme)
	_gece_isik = o.manzara.lamba(_g, Vector2(-9, -41), 45, Color("f5a942"), 0.75)
	_gece_isik.visible = false
	_parca = Resim.dur(o.B.arac_parca, 3)
	_parca.position = Vector2(-90, 1)                       # öbür yanında sandık durur
	_parca.z_index = 3
	_g.add_child(_parca)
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
	_g.add_child(_egzoz)
	if evde() and not ustali():
		_buhar_kur()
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


func _buhar_kur() -> void:
	_buhar = CPUParticles2D.new()
	_buhar.position = Vector2(54, -34)
	_buhar.z_index = 2
	_buhar.amount = 7
	_buhar.lifetime = 1.9
	_buhar.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_buhar.emission_rect_extents = Vector2(7, 1)
	_buhar.direction = Vector2(-0.2, -1)
	_buhar.spread = 12.0
	_buhar.gravity = Vector2(-5, -4)
	_buhar.initial_velocity_min = 9.0
	_buhar.initial_velocity_max = 17.0
	_buhar.scale_amount_min = 2.0
	_buhar.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(0.86, 0.9, 0.92, 0.38))
	g.set_color(1, Color(0.86, 0.9, 0.92, 0.0))
	_buhar.color_ramp = g
	_g.add_child(_buhar)


func _katman(yol: String, kare := 1) -> Sprite2D:
	var s := Resim.dur(yol, kare)
	s.position.y = 2
	_g.add_child(s)
	return s


## Yan camlarda birer baş; kabinde lider direksiyonda, Ece yanında.
func _bas_yeri(i: int) -> Vector2:
	return Vector2(CAM[i], -41) if i < 4 else [Vector2(17, -38), Vector2(26, -38), Vector2(11, -39)][i - 4]


## Tekerde ve motorda çekiçliler burnun önünde, camda kasanın ortasında çalışır.
func is_x() -> float:
	return position.x + oyun.yy * [45.0, 52.0, -18.0][mini(asama, 2)]


func vuruldu() -> void:
	_sars = 0.1


func calisir() -> bool:
	return onarilir() and asama >= PARCA.size() and (aku == TAKILI or not oyun.B.aku) and (kart or not oyun.B.kart)


## Araç yerleşimin kapısında bozuldu: onarım, binme ve gidiş hep orada.
func evde() -> bool:
	return oyun.B.arac_x == oyun.B.kapi_x


## Kart takıldı; parçalar tamamsa araç hazırdır.
func kart_tak() -> void:
	kart = true
	_sars = 0.2
	oyun.ses.cal(&"parca", position.x, 1.3)
	oyun.olay.emit(&"bitti", &"kart")
	if calisir():
		_hazir()
	tazele()


## Kart sahibinin elinde değil, camda.
func kart_camda() -> bool:
	if not kart or geliyor:
		return false
	var s := oyun.yoldasi(oyun.B.yoldas)
	return s == null or s.bindi or absf(s.position.x - position.x) > 60.0 or oyun.ece.soylenen.has(&"kart2")


## Yolcuya yer araç kapıya gelmeden de verilir: araç kapıda bozuksa ya da onu usta getirecekse.
func erken_yer() -> bool:
	return evde() or ustali()


func ustali() -> bool:
	return oyun.B.usta != &""


func kapida() -> bool:
	return calisir() and not gidiyor and is_equal_approx(position.x, oyun.B.kapi_x)


func bos_koltuk() -> int:
	return oyun.A.koltuk - yolcular.size() - _yoldaki()


## Bu bölgede onarılacak araç var mı; yoksa yalnız varışta görünür.
func onarilir() -> bool:
	return oyun.B.bedel.has(&"AR1")


func _yoldaki() -> int:
	return oyun.kisiler.filter(func(k: Kisi) -> bool: return k.yolcu).size()


## Yer verildikten sonra vurulup revire giden: yeri durur ama kontağı kapatmaz; istenirse o beklenmeden gidilir.
func _yatan_yolcu() -> int:
	return oyun.kisiler.filter(func(k: Kisi) -> bool: return k.yolcu and k.yarali).size()


## Kişinin başında yolcu yuvası çıkar mı. Araç evdeyse yer, yuva patladığı an verilir; kişi araç hazır olunca biner.
func yolcu_alir() -> bool:
	if erken_yer():
		return oyun.yuva_yok and not oyun.gece and not geliyor and bos_koltuk() > 0
	return kapida() and oyun.yuva_yok and not oyun.gece and oyun.gun_kalan() > oyun.A.alaca and bos_koltuk() > 0


## Yer verilen kişi şimdi gelip binsin mi.
func binilir() -> bool:
	return kapida() and not (erken_yer() and oyun.gece)


## Bu çekiçli bugün hava kararmadan başına gelip çalışabilir mi.
func yetisir(k: Kisi) -> bool:
	var uzak := absf(k.position.x - position.x)
	return k.rol == Kisi.CEKIC and not ustali() and oyun.gun_kalan() > oyun.A.alaca * 0.7 + (0.0 if uzak < 120.0 else uzak / oyun.A.koylu_hiz + 4.0)


## Sıradaki parçanın parası çantada ve lider yakındayken çekiçliler eve dönmez, burada bekler.
## Parça yeni takıldıysa ve eve dönecek vakit varsa para için de bir süre beklerler.
func basinda_bekle(k: Kisi) -> bool:
	if erken_yer() or calisir() or kalan > 0.0 or absf(k.position.x - position.x) >= 300.0:
		return false
	return _bekleme > 0.0 and oyun.gun_kalan() > oyun.A.alaca * 0.7 + absf(position.x) / oyun.A.koylu_hiz \
		or absf(oyun.lider.position.x - position.x) < oyun.A.arac_basi and oyun.lider.canta + odeme.dolu + odeme.yolda >= odeme.bedel


## Akşam eve dönmeyip arabada mı yatacak.
func siginak(k: Kisi) -> bool:
	if calisir() or erken_yer():
		return false
	var uzak := absf(k.position.x - position.x)
	return k.isim == self and uzak < absf(k.position.x) or uzak < 120.0 and (kalan > 0.0 or k.icerde or oyun.gece or oyun.akin_var() or basinda_bekle(k))


## Kontağın ilk hurdası düştü: motor ısınıyor, düğme bırakılırsa durur.
func isinir() -> bool:
	return kapida() and odeme.dolu + odeme.yolda > 0


func _acik() -> bool:
	if oyun.gece or geliyor or not onarilir():
		return false
	if ustali() and not calisir():
		return odenen < PARCA.size() and oyun.seviye(&"K") >= 2 and not oyun.usta_kapali()
	if not calisir():
		return asama < PARCA.size() and kalan <= 0.0 and oyun.seviye(&"K") >= 2 and oyun.kisiler.any(yetisir)
	return kapida() and oyun.yuva_yok and _yoldaki() == _yatan_yolcu() and (not yolcular.is_empty() or oyun.koylu_sayisi() == 0)


func _odendi() -> void:
	if calisir():
		oyun.olay.emit(&"odendi", &"kontak")
		oyun.yola_cik()
		return
	if ustali():
		odenen += 1
		oyun.olay.emit(&"odendi", PARCA[odenen - 1])
		siradaki()
		return
	kalan = oyun.B.is_yuku[PARCA[asama]]
	oyun.olay.emit(&"odendi", PARCA[asama])
	tazele()


## Usta: parası ödenmiş sıradaki parça.
func siradaki() -> void:
	if kalan <= 0.0 and odenen > asama:
		kalan = oyun.B.is_yuku[PARCA[asama]]
	tazele()


func bitir(_kisi: Kisi) -> void:
	var ad := PARCA[asama]
	asama += 1
	_bekleme = oyun.A.arac_bekleme
	_sars = 0.3
	var x := position.x + (45.0 * oyun.yy if asama < 3 else 0.0)
	oyun.toz(x)
	oyun.kirinti(Vector2(x, -26), [Color("ffe9a0"), Color("e08f42")], 9, 90.0)
	oyun.ses.cal(&"build_done", position.x)
	oyun.ses.cal(&"parca", position.x)
	if asama == 2:                                          # motor bir kez öksürür
		_egzoz.emitting = true
		create_tween().tween_callback(func() -> void: _egzoz.emitting = calisir()).set_delay(0.7)
	if calisir() and evde():
		_hazir()
	elif calisir() and ustali():
		_far_yak(true)
		usta_surer = true
		oyun.ses.cal(&"arac_kalkis", position.x)
	elif calisir():
		_far_yak(true)
		for k: Kisi in oyun.kisiler.duplicate():
			if k.rol == Kisi.CEKIC and absf(k.position.x - position.x) < 80.0:
				_al(k, _tasinan)
		oyun.ses.cal(&"arac_kalkis", position.x)
	if ustali():
		siradaki()
	tazele()
	oyun.olay.emit(&"bitti", ad)


## Kapıda bozulan araç yürür oldu: farlar bir kez yanar, yer verilenler gelir.
func _hazir() -> void:
	_far_yak(true)
	create_tween().tween_callback(func() -> void:
		if not gidiyor and not isinir():
			_far_yak(false)).set_delay(1.6)
	oyun.ses.cal(&"arac_kalkis", position.x)
	oyun.olay.emit(&"kapida", &"")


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


## Akşam oldu, araç evde: binenler iner, yerleri durur, sabah yeniden biner.
func indir() -> void:
	for r in yolcular:
		oyun._kisi_yap(position.x - 20.0 * oyun.yy, r).yolcu = true
	yolcular.clear()
	tazele()


## Ece (4) ya da yoldaş (6) kabine oturur.
func one_bindi(e: Figur, yer: int) -> void:
	_basamak(e)
	oyun.ses.cal(&"kapi", position.x, 1.08)
	tazele()
	otur(yer)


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


## Bölgeye giriş: yolcularla birlikte yoldan gelir, `arac_x`te durur.
func gel(kimler: Array[StringName]) -> void:
	geliyor = true
	yolcular = kimler
	position.x = oyun.B.varis_x
	_govde.texture = load("res://assets/%s.png" % oyun.B.arac_gelen)
	var ek := oyun.B.arac_gelen if ResourceLoader.exists("res://assets/%s_ic.png" % oyun.B.arac_gelen) else "dunya/arac"
	_ic.texture = load("res://assets/%s_ic.png" % ek)
	_isik.texture = load("res://assets/%s_isik.png" % ek)
	_far_acik = true
	tazele()


## Varışı kısaltır.
func atla() -> void:
	position.x = oyun.B.durak()


func _gelis(dt: float) -> void:
	var yol := absf(position.x - oyun.B.durak())
	_hiz = minf(140.0, sqrt(maxf(300.0, 150.0 * yol)))
	position.x = move_toward(position.x, oyun.B.durak(), _hiz * dt)
	_yol += _hiz * dt
	_govde.frame = 3 + int(_yol / 7.0) % 2
	var patlar := oyun.B.varis_durak != 0.0                 # çivili şerit: önce ön, sonra arka lastik
	if patlar and onarilir() and yol < 60.0 and not _tekledi:
		_tekledi = true
		oyun.sarsinti = 0.25
		for i in 2:
			create_tween().tween_callback(func() -> void:
				oyun.ses.cal(&"lastik", position.x, 1.0 - 0.12 * i)
				oyun.kirinti(Vector2(position.x + (48.0 - 90.0 * i) * oyun.yy, -4), [Color("ffe9a0"), Color("4a3f38")], 9, 90.0)).set_delay(0.32 * i)
	var bozulur := not patlar and not ustali()
	if bozulur and yol < 150.0:                             # motor tekler, ışıklar gider gelir
		_isik.visible = fmod(yol, 40.0) > 14.0
		if not _tekledi:
			_tekledi = true
			_ses.stop()
			oyun.ses.cal(&"bozulma", position.x)
	if position.x != oyun.B.durak():
		return
	geliyor = false
	_govde.texture = load("res://assets/%s.png" % oyun.B.arac_cizim)
	_hiz = 0.0
	_far_acik = false
	_ses.stop()
	_tasinan.append_array(yolcular)
	yolcular.clear()
	_inis = 0.7
	oyun.ses.cal(&"parca", position.x, 0.7)
	if patlar:                                              # gelen araç orada kaldı (ilk enkaz); onarılacak olan yerinde
		position.x = oyun.B.arac_x
		_ic.texture = load("res://assets/%s_ic.png" % oyun.B.arac_ek)
		_isik.texture = load("res://assets/%s_isik.png" % oyun.B.arac_ek)
	elif bozulur:
		oyun._duman(Vector2(position.x + 50.0 * oyun.yy, -34), 22, 2.2, 9.0, 2.6, 0.5).modulate = Color(3.1, 3.55, 3.95)   # buhar, bozulan burnu örter
	tazele()


## Gelenler tek tek iner.
func _indir_sirayla(dt: float) -> void:
	_inis -= dt
	if _inis > 0.0:
		return
	_inis = 0.55
	oyun._kisi_yap(oyun.B.durak() - 30.0 * oyun.yy, _tasinan.pop_front())
	oyun.ses.cal(&"kapi", oyun.B.durak())


# --- Akü ---

## Yuva patladı: akü yıkıntının dibinde.
func aku_cik() -> void:
	aku = YOLDA
	aku_x = oyun.B.yuva_x - 70.0 * oyun.yy
	_aku_koy()


func _aku_koy() -> void:
	_aku_araba.visible = aku == YOLDA
	_aku_araba.position = Vector2(aku_x, 1)
	_aku_araba.frame = int(absf(aku_x) / 5.0) % 2


## Hava kararmadan araca varıp takılabilir mi; varamayacaksa evin önünde bırakılır.
func _aku_yetisir(x: float) -> bool:
	return not oyun.gece and oyun.gun_kalan() > absf(x - position.x) / oyun.A.araba_hizi + 8.0


## Şimdi biri gidip alsın mı: araca götürülecekse ya da takılacaksa.
func _aku_isi() -> bool:
	return aku == YOLDA and not oyun.gece and not oyun.akin_var() and (absf(aku_x - position.x) > AKU_YERI + 1.0 or asama >= PARCA.size()) \
		and (_aku_yetisir(aku_x) or aku_x * oyun.yy > 100.0 and oyun.gun_kalan() > oyun.A.alaca)


func _aku_isle() -> void:
	if _suren != null and (not is_instance_valid(_suren) or not oyun.kisiler.has(_suren) or _suren.yarali or _suren.icerde or _suren.rol == Kisi.BASIBOS):
		_suren = null
	if _suren != null or not _aku_isi():
		return
	_tuttu = false
	_takma = 0.0
	var en := INF
	for k in oyun.kisiler:                                  # en yakın çekiçli, yoksa aletsiz, o da yoksa silahlı
		var m: float = absf(k.position.x - aku_x) + {Kisi.CEKIC: 0.0, Kisi.BOS: 9000.0, Kisi.SILAH: 18000.0}.get(k.rol, INF)
		if m < en and not k.yarali and not k.icerde and not k.kulede:
			en = m
			_suren = k
	if _suren != null:
		_suren.isim = null


## Aküyü getirenin adımı; true ise kişi başka iş yapmaz.
func suruyor(k: Kisi, dt: float) -> bool:
	if k != _suren or aku != YOLDA:
		return false
	var araca := position.x + AKU_YERI * oyun.yy
	if not _tuttu:
		if not _aku_isi():
			_suren = null
			return false
		_tuttu = k.yola(aku_x + SUREN * oyun.yy, dt, oyun.A.koylu_hiz)
		return true
	var hedef := araca
	if not _aku_yetisir(aku_x):
		if aku_x * oyun.yy <= 60.0:                         # yerleşimin içinde: sabaha kadar burada durur
			_suren = null
			return false
		hedef = 60.0 * oyun.yy
	if aku_x != hedef:
		aku_x = move_toward(aku_x, hedef, oyun.A.araba_hizi * dt)
		k.position.x = aku_x + SUREN * oyun.yy
		k.bak(-oyun.yy)
		k.oynat(&"walk")
		if int(aku_x / 78.0) != int((aku_x + oyun.yy * oyun.A.araba_hizi * dt) / 78.0):
			oyun.ses.cal(&"gicir", aku_x, oyun.zar.randf_range(0.9, 1.1))
		_aku_koy()
		return true
	if hedef != araca or asama < PARCA.size():
		_suren = null
		return false
	k.oynat(&"work" if k.cizim.sprite_frames.has_animation(&"work") else &"idle")
	_takma += dt
	if _takma >= oyun.B.is_yuku[&"aku"]:
		aku = TAKILI
		_suren = null
		_aku_koy()
		_sars = 0.3
		oyun.ses.cal(&"parca", position.x)
		oyun.olay.emit(&"bitti", &"aku")
		_hazir()
		tazele()
	return true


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
	if geliyor:
		_gelis(dt)
		return
	if not _tasinan.is_empty() and (evde() or not calisir()):
		_indir_sirayla(dt)
	_aku_isle()
	if not calisir():
		_bekleme -= dt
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
	if oyun.B.ray != "":
		if int(_yol / 64.0) != int(once / 64.0):            # demir teker ek yerinden geçer
			oyun.ses.cal(&"ray", position.x, oyun.zar.randf_range(0.95, 1.05) if gidiyor else 1.0)
	elif gidiyor and int(_yol / 34.0) != int(once / 34.0):
		oyun.kirinti(Vector2(position.x - 50.0 * oyun.yy, -1), [Color("87664a"), Color("6b4e38")], 4, 46.0)
	_govde.frame = 3 + int(_yol / 7.0) % 2
	if kapida():
		usta_surer = false
		for r in _tasinan:
			oyun._kisi_yap(position.x + 84.0 * oyun.yy, r)
		_tasinan.clear()
		oyun.olay.emit(&"kapida", &"")
		_far_yak(false)


## Boş koltuk ya da revirde bekleyen yolcu varken kontak ancak sürücü kapısının dibinde çıkar. İlk hurda düşünce motor hırlar, farlar yanar.
func _kontak_isle() -> void:
	odeme.menzil = oyun.A.kontak_menzili if bos_koltuk() + _yatan_yolcu() > 0 and oyun.koylu_sayisi() > 0 else 0.0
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
	if _kart != null:
		_kart.position.y = y
		if _kart.visible != kart_camda():
			_kart.visible = not _kart.visible
			_sars = 0.12
	for b in _baslar:
		b.offset.y = y - 2.0


## Çalışan motor sürüyü çeker: kapıda beklerken araç yanından ara ara tek zombi gelir (`motor_ara` 0 ise gelmez).
func _motor(dt: float) -> void:
	if oyun.B.motor_ara <= 0.0 or not oyun.yuva_yok or oyun.gece or oyun.gun_kalan() < oyun.A.alaca:
		return
	_motor_t += dt
	if _motor_t >= oyun.B.motor_ara:
		_motor_t = 0.0
		oyun.zombi_yap(-oyun.yy * maxf(oyun.A.dogus, oyun.A.liderden_uzak - oyun.lider.position.x * oyun.yy), &"yuruyen")


func tazele() -> void:
	var yurur := calisir() or geliyor
	visible = yurur or oyun.vitrin or onarilir() and not oyun.usta_kapali()
	_govde.frame = 3 if geliyor else mini(asama, 3)
	_ic.visible = yurur or asama >= PARCA.size()             # camlar takılınca koltuklar görünür, akü beklenirken de
	for n: Sprite2D in [_isik, _far, _huzme]:
		n.visible = yurur and _far_acik
	_isik.visible = _isik.visible or oyun.vitrin
	_egzoz.emitting = yurur and not oyun.vitrin
	_gece_isik.visible = not calisir() and oyun.kisiler.any(func(k: Kisi) -> bool: return k.icerde and absf(k.position.x - position.x) < 120.0)
	if _buhar != null:
		_buhar.emitting = not geliyor and asama < 2
	_parca.visible = kalan > 0.0 and not calisir()
	_parca.frame = mini(asama, 2)
	if onarilir() and odeme.dolu + odeme.yolda == 0:
		odeme.ad = &"kontak" if calisir() else PARCA[mini(odenen if ustali() else asama, PARCA.size() - 1)]
		odeme.bedel = oyun.B.bedel[odeme.ad]
		odeme.position.x = 34.0 * oyun.yy if calisir() else 0.0      # sürücü kapısı
		odeme.ara = oyun.A.kontak_ara if calisir() else 0.0
	for i in 7:
		var ad := ""
		if not yurur:                                       # bozuk aracın içi boş
			pass
		elif i < 4:
			var l := yolcular + _tasinan
			if i < l.size():
				ad = Resim.ROL[l[i]]
		elif i == 4 and oyun.ece.bindi:
			ad = "ece"
		elif i == 5 and (gidiyor or geliyor):
			ad = "player"
		elif i == 6 and usta_surer:
			ad = Yoldas.CIZIM[oyun.B.usta][0]
		elif i == 6 and oyun.yoldaslar.any(func(y: Yoldas) -> bool: return y.bindi):
			ad = Yoldas.CIZIM[oyun.yoldaslar.filter(func(y: Yoldas) -> bool: return y.bindi)[0].ad][0]
		_baslar[i].visible = ad != ""
		if ad != "":
			_baslar[i].texture = load("res://assets/karakter/%s_idle.png" % ad)
	if yurur and not oyun.vitrin and not _ses.playing:
		_ses.play.call_deferred()
