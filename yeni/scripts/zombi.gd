class_name Zombi
extends Figur
## yuruyen, kosan, tukuren ve iri gece gelir, gezen gündüz ormanda dolanır, bekci yuvanın önünden ayrılmaz.

var tur := &"yuruyen"
var can := 1
## Geldiği yan; güneşte o yana kaçar.
var yan := 1
var kaciyor := false
var oldu := false
var _ara := 0.0
var _temas := 0.0
var _inle := 0.0
var _goz: Node2D
var _hedef_yapi: Yapi
## İri yumruklarını kaldırdı, vuruş yolda.
var _kalkti := false
## Yuva bekçisinin yeri.
var sira := 0
## Baskında yuvanın ağzından çıktı: oradan uzaklaşmaz.
var yuvadan := false
## Baskın sırasında gündüz yerleşime yürüyen.
var akin := false
## Evin içindeki boru ağzından çıktı: duvarı görmez, insan kovalamaz, karargâhın kapısına yürür.
var borudan := false
## Fıçıyla birlikte gitti: hurdası kalmaz.
var patladi := false
## Tüküren hazırlanıyor: kalan süre. Bu sırada isabet alırsa atışı bozulur.
var hazirlik := 0.0
## Şişen kesenin ışığı: karanlıkta da parlar.
var _kese: Sprite2D
var _hale: Sprite2D
var _hirilti: AudioStreamPlayer2D
## İri duvarı yıktı: soluklanıyor.
var _soluk := 0.0
## Denek 0: geldiğindeki dayanımı ve karanlıkta kapanan yarasının sayacı; diz çöktüyse bir daha kalkmaz.
var tam := 0
var _kapanma := 0.0
var diz := false
var _cagri := INF
var _iyi := false
var _yara: Sprite2D
## Kaçıncı gelişiyse o kadar büyük; yarasından yayılan çatlaklar aldığı isabeti gösterir.
var boy := 0
var _catlak: Node2D
var _iz := 0.0
var _parla := 0.0
var _renk_tw: Tween
## Yayının sesi ulaştı: gözü söner, olduğu yerde kalır.
var sustu := false
## Borudan çıkan doğruluyor.
var _dogrul := 0.0
var _adim_yolu := 0.0
## Gözün yeri: (öne, yukarı).
## İri'nin yumrukları kalkıp inene dek geçen süre.
const IRI_KALKIS := 0.33
const GOZ := {&"yuruyen": Vector2i(9, -38), &"kosan": Vector2i(9, -33), &"tukuren": Vector2i(14, -35), &"iri": Vector2i(18, -52), &"denek": Vector2i(5, -62)}
## Kesenin ortası, `hazir` karelerinde.
const KESE: Array[Vector2] = [Vector2(4, -33), Vector2(3, -34), Vector2(0, -34), Vector2(-2, -34)]


func dogur(o: Oyun, x: float, t: StringName) -> void:
	kur(o, &"zombi")
	tur = t
	can = o.A.zombi_can[t]
	position.x = x
	yan = 1 if x > 0.0 else -1
	z_index = 0
	match t:
		&"kosan": cizim.sprite_frames = Resim.karakter("runner", Resim.KOSAN)
		&"tukuren":
			cizim.sprite_frames = Resim.karakter("spitter", Resim.TUKUREN)
			cizim.material = o.manzara.kenar(&"tukuren")
			_kese = Resim.dur("karakter/spitter_kese", 4)
			o.manzara.isiksiz(_kese)
			_kese.visible = false
			add_child(_kese)
			_hale = Sprite2D.new()
			_hale.texture = Resim.isik(30)
			o.manzara.parlat(_hale)
			_kese.add_child(_hale)
		&"iri":                                             # 96 px'lik kare
			cizim.sprite_frames = Resim.karakter("brute", Resim.IRI)
			cizim.material = o.manzara.kenar(&"iri")
			cizim.offset.y = -48
			_golge.scale.x = 1.7
		&"denek":                                           # Atlas'ın ilk deneği: ölmez, yarası kapanır
			cizim.material = o.manzara.kenar(&"denek")
			tam = can
			_yara = Sprite2D.new()
			_yara.texture = Resim.isik(30)
			_yara.modulate = Color(0.55, 0.95, 0.85, 0.0)
			o.manzara.parlat(_yara)
			add_child(_yara)
			_catlak = Node2D.new()
			_catlak.draw.connect(_catlak_ciz)
			o.manzara.isiksiz(_catlak)
			add_child(_catlak)
			boyla(0)
		_: cizim.sprite_frames = Resim.karakter("walker", Resim.YURUYEN)
	cizim.play(&"walk")
	_inle = o.zar.randf_range(1.0, 6.0)
	_goz = Node2D.new()
	_goz.draw.connect(func() -> void:
		if String(cizim.animation) in ["walk", "run", "idle", "cekil"]:
			var g: Vector2i = GOZ.get(tur, GOZ[&"yuruyen"])
			if tur == &"denek":                               # buz gibi, iri: karanlıkta ondan önce gözü görünür
				g = Vector2i((Vector2(g) * Resim.BOY[boy]).round())
				_goz.draw_rect(Rect2(g.x if yon > 0 else -g.x - 4, g.y, 4, 2), Color("d6fff4"))
			else:
				_goz.draw_rect(Rect2(g.x if yon > 0 else -g.x - 2, g.y, 2, 1), Color("ffcf6a")))
	o.manzara.pencere(_goz)
	add_child(_goz)


## Denek 0'ın kaçıncı gelişi (0'dan): her seferinde daha iri, ceketi daha dar.
func boyla(gelis: int) -> void:
	boy = clampi(gelis, 0, Resim.BOY.size() - 1)
	var anim := cizim.animation
	cizim.sprite_frames = Resim.denek(boy)
	cizim.offset.y = -48 if boy == 0 else -64
	_golge.scale.x = 1.5 * Resim.BOY[boy]
	cizim.play(&"walk" if anim == &"default" else anim)


func gececi() -> bool:
	return tur in [&"yuruyen", &"kosan", &"tukuren", &"iri", &"denek"] and not yuvadan


## İri ve Denek 0: insan kovalamaz, duvar kırar, ağır yürür.
func buyuk() -> bool:
	return tur in [&"iri", &"denek"]


## Projektörün ışığında mı; İri için gündüz de böyledir.
func aydinlikta() -> bool:
	return oyun.isikta(position.x) or (tur == &"iri" and not oyun.gece)


func hizi() -> float:
	return oyun.A.zombi_hiz[tur] * (oyun.A.isik_hiz.get(tur, oyun.A.isik_hiz[&""]) if oyun.isikta(position.x) else 1.0)


func vuruldu(kim: Kisi) -> void:
	if tur == &"denek":
		_denek_vuruldu()
		return
	if tur == &"iri" and not aydinlikta() and can > 1:     # karanlıkta mermi seker: dört isabetten biri işler
		can -= 1
		var s := oyun.efekt(&"sekme", position + Vector2(cizim.position.x - (14.0 + randf_range(-4.0, 4.0)) * yan, -50.0 + randf_range(-6.0, 5.0)), 4, 16)
		s.flip_h = yan > 0                                  # sacdan geri ve yukarı seker
		oyun.ses.cal(&"sekme", position.x, oyun.zar.randf_range(0.9, 1.15))
		return
	can -= oyun.A.iri_isik_hasari if tur == &"iri" else 1
	if hazirlik > 0.0:
		_hazirlan(false)
		_ara = oyun.A.tukur_kesinti
		oyun.olay.emit(&"tukuruk_bozuldu", &"")
	oyun.efekt(&"blood_zombie", position + Vector2(cizim.position.x, -30), 4, 14)
	if can > 0:
		if cizim.sprite_frames.has_animation(&"hit"):
			bir_kez(&"hit", 0.2)
		return
	oldu = true
	if _kese != null:
		_kese.visible = false
	oyun.zombiler.erase(self)
	oyun.ses.cal(&"zombie_death", position.x, oyun.zar.randf_range(0.9, 1.1))
	var n: int = 0 if patladi else oyun.A.ganimet[&"yuva" if yuvadan else tur]
	if yuvadan:
		oyun.baskin.olen += 1
	if gececi() and oyun.B.ganimet_pay < 1.0 and oyun.zar.randf() >= oyun.B.ganimet_pay:
		n = 0
	if kim != null and not gececi():
		kim.cep += n
	else:
		oyun.dusur(position.x, n, 0.2, -24.0)
	oyun.olay.emit(&"zombi_oldu", tur)
	_goz.visible = false
	bir_kez(&"death", 99.0)
	var t := create_tween()
	t.tween_interval(1.6)
	t.tween_property(cizim, "modulate:a", 0.0, 0.8)
	t.tween_callback(queue_free)


## Denek 0'ı mermi bitirmez: yeterince vurulunca yarasını tutup karanlığa çekilir, ardında birkaç hurda kalır.
func _denek_vuruldu() -> void:
	if kaciyor or diz:
		return
	can -= 1
	_kapanma = 0.0
	_parla = 1.0
	oyun.kirinti(position + yara_yeri(), [Color("d6fff4"), Color("7fb8b0")], 5, 85.0, 1.0, 0.45)   # kan değil: kopan kabuk ve ışık
	if can > 0:
		if _ara > 0.6 and not _kalkti:
			bir_kez(&"hit", 0.2)
		return
	_kilit = 0.0
	oyun.dusur(position.x, oyun.A.ganimet[tur], 0.2, -30.0)
	oyun.ses.cal(&"denek_cekil", position.x, 1.0 - 0.05 * boy)
	oyun.ece.soyle(&"cekildi", oyun.yoldasi(&"leyla"))
	kac()
	oyun.olay.emit(&"denek", &"cekildi")


## Yayın bitti: bu kez geri çekilmez.
func diz_cok() -> void:
	diz = true
	_goz.visible = false
	_kilit = 0.0
	cizim.play(&"death")
	oyun.ses.cal(&"agir_adim", position.x, 0.8)


## Sesin geldiği yere kendi yürür, orada diz çöker.
func cagir(x: float) -> void:
	_cagri = x


## Tedavi: yarası bir parlar, çatlakları tek tek kapanır, gözünün ışığı söner.
func iyiles() -> void:
	_iyi = true
	_parla = 1.0
	_iz = 1.0


## Yayının sesi ona vardı: durur, gözü söner.
func sus() -> void:
	sustu = true
	_goz.visible = false
	cizim.play(&"idle" if cizim.sprite_frames.has_animation(&"idle") else &"walk")
	cizim.pause()
	create_tween().tween_property(cizim, "self_modulate", Color(0.66, 0.72, 0.78), 1.2)
	oyun.kirinti(position + Vector2(cizim.position.x, -40), [Color("fff0c8"), Color("f5d28a")], 3, 24.0, 1.0, 1.1)


## Yaranın o karedeki yeri; görünmüyorsa sıfır.
func yara_yeri() -> Vector2:
	var l: Array = Resim.YARA.get(cizim.animation, [])
	var v: Vector2 = l[mini(cizim.frame, l.size() - 1)] if not l.is_empty() else Vector2.ZERO
	return Vector2(v.x * yon * Resim.BOY[boy] + cizim.position.x, v.y * Resim.BOY[boy]).round() if v != Vector2.ZERO else Vector2.ZERO


## Yarası karanlıkta kapanır, ışıkta kapanmaz. Her isabet bir çatlak daha açar; kapanırken çatlaklar kısalır, üstünde soluk bir parıltı dolaşır.
func _yarasi(dt: float) -> void:
	var kapanir := can < tam and not kaciyor and not diz and not oyun.isikta(position.x)
	_yara_goster(dt, kapanir)
	if not kapanir:
		return
	_kapanma += dt
	if _kapanma >= oyun.B.denek_kapanma:
		_kapanma = 0.0
		can += 1
		if oyun.gorunur_mu(position.x):
			oyun.ses.cal(&"yara_kapan", position.x, 1.0 - 0.06 * boy)
			_parla = maxf(_parla, 0.5)


func _yara_goster(dt: float, kapanir: bool) -> void:
	_parla = move_toward(_parla, 0.0, dt * 2.2)
	if _iyi:
		_iz = move_toward(_iz, 0.0, dt * 0.45)
	else:
		_iz = move_toward(_iz, clampf(1.0 - float(can) / maxf(tam, 1.0), 0.0, 1.0), dt * 0.8)
	var yer := yara_yeri()
	_yara.position = yer + (Vector2(sin(oyun.gecen * 2.6) * 7.0, cos(oyun.gecen * 3.3) * 6.0) if kapanir else Vector2.ZERO)
	var guc := 0.22 * _iz + 0.6 * _parla + (0.16 + 0.1 * sin(oyun.gecen * 5.0) if kapanir else 0.0)
	_yara.modulate = Color(Color("fff0c8") if _iyi else Color("8df2dc"), guc if yer != Vector2.ZERO else 0.0)
	_yara.scale = Vector2.ONE * (0.7 + 0.5 * _iz + 0.5 * _parla)
	_catlak.position = yer
	_catlak.visible = yer != Vector2.ZERO and _iz > 0.02
	if _catlak.visible:
		_catlak.queue_redraw()


## Yaradan dışarı yürüyen beş kırık çizgi, piksel piksel.
const CATLAK: Array[Array] = [
	[Vector2(0, 0), Vector2(1, -1), Vector2(1, -2), Vector2(2, -3), Vector2(2, -4)],
	[Vector2(0, 1), Vector2(-1, 2), Vector2(-1, 3), Vector2(-2, 4), Vector2(-2, 5), Vector2(-3, 6)],
	[Vector2(1, 1), Vector2(2, 2), Vector2(2, 3), Vector2(1, 4), Vector2(1, 5), Vector2(2, 6), Vector2(2, 7)],
	[Vector2(-1, 0), Vector2(-2, -1), Vector2(-3, -1), Vector2(-4, -2), Vector2(-5, -3)],
	[Vector2(-1, 6), Vector2(-2, 7), Vector2(-3, 8), Vector2(-3, 9), Vector2(-4, 10)],
]


func _catlak_ciz() -> void:
	var parlak := Color("d6fff4") if not _iyi else Color("fff0c8")
	for i in CATLAK.size():
		var pay := clampf(_iz * CATLAK.size() - i * 0.8, 0.0, 1.0)
		var n := ceili(pay * CATLAK[i].size())
		for q in n:
			_catlak.draw_rect(Rect2(((CATLAK[i][q] as Vector2) * Vector2(yon, 1) * Resim.BOY[boy]).round(), Vector2.ONE), parlak if q < n - 1 or pay < 1.0 else Color("8df2dc"))


## Yuvanın ağzından çıkar: karanlıktan ışığa.
func belir() -> void:
	cizim.self_modulate = Color(0.08, 0.08, 0.1)
	create_tween().tween_property(cizim, "self_modulate", Color.WHITE, 0.9).set_delay(0.15)
	oyun.kirinti(position + Vector2(0, -2), [Color("6b4e38"), Color("523b2b")], 6, 45.0)


## Boru ağzından sürünüp doğrulur.
func borudan_cik() -> void:
	borudan = true
	_dogrul = oyun.A.boru_dogrul
	belir()
	bak(-signi(int(position.x)))
	cizim.position = Vector2(-18.0 * yon, -13.0)            # ağızdan başı önde uzanır, yere iner, doğrulur
	cizim.stop()
	cizim.animation = &"death"
	cizim.frame = 5


func kac() -> void:
	kaciyor = true
	if tur == &"denek" and not oldu:                        # karanlığa karışır, en son gözü ve yarası seçilir
		_renk_tw = create_tween()
		_renk_tw.tween_property(cizim, "self_modulate", Color(0.42, 0.52, 0.56), 3.5).set_delay(0.8)


func adim(dt: float) -> void:
	if oldu:
		return
	if diz:
		if cizim.frame >= 3:
			cizim.pause()
		if _iyi:
			cizim.self_modulate = cizim.self_modulate.lerp(Color(0.62, 0.68, 0.74), dt * 0.7)
		_yara_goster(dt, false)
		return
	if sustu:
		return
	if not is_inf(_cagri):
		cizim.play(&"walk")
		_yara_goster(dt, false)
		if git(_cagri, 62.0, dt):
			diz_cok()
		return
	if oyun.donuk > 0.0 and gececi() and not kaciyor:       # yayının sesi: durup dinler
		cizim.pause()
		return
	_goz.position.x = cizim.position.x                      # çizim kalabalıkta aralanınca göz de kayar
	_goz.queue_redraw()
	_ara -= dt
	_inle -= dt
	if _inle <= 0.0:
		_inle = oyun.zar.randf_range(5.0, 10.0)
		var perde := oyun.zar.randf_range(0.6, 0.8)
		if tur == &"denek":                                 # hırıltısı değil, soluğu duyulur
			oyun.ses.cal(&"denek_soluk", position.x, perde + 0.3 - 0.06 * boy)
		else:
			oyun.ses.cal(&"zombie_attack", position.x, perde)
	if kaciyor:
		if tur == &"denek":
			_yara_goster(dt, false)
			_iz = maxf(_iz, 0.6)
			_agir_bas()
		oynat(&"run" if tur == &"kosan" else &"cekil" if tur == &"denek" and can <= 0 else &"walk")
		git(yan * 4000.0, 95.0 if tur != &"denek" else 60.0, dt)
		if absf(position.x - oyun.lider.position.x) > 480.0:
			oyun.zombiler.erase(self)
			queue_free()
		return
	if _dogrul > 0.0:
		_dogrul -= dt
		var pay := 1.0 - _dogrul / oyun.A.boru_dogrul         # yere serilişin tersi: aynı çizimler sondan başa
		cizim.position.y = -13.0 * maxf(0.0, 1.0 - pay * 3.0)
		cizim.frame = clampi(5 - int((pay - 0.3) * 8.0), 0, 5)
		if _dogrul <= 0.0:
			cizim.position.y = 0.0
			oynat(&"walk")
		return
	if tur == &"tukuren":
		_tukuren(dt)
		return
	if tur == &"denek":
		_yarasi(dt)
	if buyuk() and _iri(dt):
		return
	if _vur(dt):
		return
	var hiz := hizi()
	var hedef := _gece_hedef() if gececi() else _gunduz_hedef()
	if git(hedef, hiz, dt):
		if buyuk() and gececi() and _hedef_yapi != null and not _kalkti and _ara <= IRI_KALKIS:
			_kalkti = true                                  # iki yumruğu kalkar; indiği an duvar sarsılır
			_ara = maxf(_ara, IRI_KALKIS)
			bak(-yan)
			bir_kez(&"attack", IRI_KALKIS + 0.33)
		elif gececi() and _hedef_yapi != null and _ara <= 0.0:
			_ara = oyun.A.vurus_ara
			bak(-yan)
			if buyuk():
				_kalkti = false
				_iri_vurur()
			else:
				bir_kez(&"attack", 0.6)
				_hedef_yapi.vurul()
		oynat(&"idle" if tur != &"kosan" else &"walk")
	else:
		_kalkti = false
		oynat(&"run" if tur == &"kosan" else &"walk")


## İri'nin ve Denek 0'ın kendine özgü adımı: soluklanır, yeri titretir, ışıkta gözünü kapatır. Adımı ekranın dışındayken de o yandan duyulur.
func _iri(dt: float) -> bool:
	_soluk -= dt
	if _soluk > 0.0:
		oynat(&"idle")
		return true
	_agir_bas()
	return false


func _agir_bas() -> void:
	if absf(position.x - _adim_yolu) > 24.0:
		_adim_yolu = position.x
		var l := oyun.lider.position.x
		var x := l + clampf(position.x - l, -420.0, 420.0) if absf(position.x) < oyun.A.iri_haber else position.x
		if tur == &"denek":                                 # her gelişinde daha kalın basar
			oyun.ses.cal(&"agir_adim", x, 0.95 - 0.07 * boy)
			if boy > 0 and not kaciyor and oyun.gorunur_mu(position.x):
				oyun.kirinti(position + Vector2(cizim.position.x, -1), [Color("7d898c"), Color("4d5659")], 2 + boy, 26.0, 1.0, 0.4)
		else:
			oyun.ses.cal(&"agir_adim", x)


func _iri_vurur() -> void:
	var y := _hedef_yapi
	_ara = oyun.A.iri_vurus_ara.y if oyun.isikta(position.x) else oyun.A.iri_vurus_ara.x
	oyun.ses.cal(&"iri_vurus", position.x, randf_range(0.92, 1.06))
	oyun.kirinti(Vector2(y.position.x + 8.0 * yan, -26), [Color("80634d"), Color("4b3a30")], 10, 90.0)
	oyun.toz(y.position.x + 10.0 * yan)
	oyun.sarsinti = maxf(oyun.sarsinti, 0.2 if oyun.gorunur_mu(position.x) else 0.0)
	y.vurul(oyun.A.iri_vurus)
	if y.seviye == 0:
		_soluk = oyun.A.iri_soluk


func oynat(anim: StringName) -> void:
	if tur == &"iri" and anim in [&"walk", &"idle"] and oyun.isikta(position.x):
		anim = StringName(anim + "_goz")
	super(anim)


## Gece: önündeki duvara, yoksa karargâha; duvarın dışında yakaladığı aletliye ya da lidere yönelir.
func _gece_hedef() -> float:
	var d := oyun.dis_duvar(yan)
	var engel := d.position.x + yan * 14.0 if d != null else yan * 74.0
	_hedef_yapi = d if d != null else oyun.yapilar[&"K"]
	if (position.x - engel) * yan < -4.0:           # duvarın içinde kaldıysa karargâha yürür
		engel = yan * 74.0
		_hedef_yapi = oyun.yapilar[&"K"]
	var av := _yakin_av(150.0, engel) if not buyuk() and not borudan else NAN      # insan kovalamaz, yolundakine vurur
	if is_nan(av):
		return engel
	_hedef_yapi = null
	return av


func _gunduz_hedef() -> float:
	_hedef_yapi = null
	if yuvadan:
		var hedef := _yakin_av(oyun.A.kovalama.x, NAN)
		return oyun.B.yuva_x if is_nan(hedef) or (oyun.B.yuva_x - hedef) * oyun.yy > oyun.A.kovalama.y else hedef
	var av := _yakin_av(110.0, NAN)
	if tur == &"bekci":
		var y := oyun.B.yuva_x - 60.0 * oyun.yy
		if not is_nan(av) and absf(av - y) < oyun.A.yuva_ipi:
			return av
		return y + (52.0 * sira - 26.0) * oyun.yy
	return yan * (oyun.B.gezen_durak.y if yan > 0 else oyun.B.gezen_durak.x) if is_nan(av) else av


## Duvarın dışında durur, arkasındaki insanlara tükürür; yapıya dokunmaz. Menzilinde kimse yoksa bekler.
func _tukuren(dt: float) -> void:
	var av := _yakin_av(oyun.A.tukur_menzil, NAN)
	if hazirlik > 0.0:
		hazirlik -= dt
		_kese_ciz()
		if hazirlik > 0.0:
			return
		_hazirlan(false)
		_ara = oyun.A.tukur_ara
		if not is_nan(av):
			bak(int(signf(av - position.x)))
			bir_kez(&"attack", 0.5)
			oyun.tukur(position + Vector2(cizim.position.x + yon * 17.0, -33), av)
		return
	if not is_nan(av) and _ara <= 0.0:
		bak(int(signf(av - position.x)))
		_hazirlan(true)
		return
	var hedef := position.x if not is_nan(av) else _tukur_yeri()
	if git(hedef, hizi(), dt):
		bak(-yan)
		oynat(&"idle")
	else:
		oynat(&"walk")


func _hazirlan(basla: bool) -> void:
	hazirlik = oyun.A.tukur_hazirlik if basla else 0.0
	_kese.visible = basla
	if not basla:
		if _hirilti != null and _hirilti.stream != null and _hirilti.stream.resource_path.ends_with("hirilti.ogg"):
			_hirilti.stop()                                 # vuruldu ya da tükürdü: hırıltı kesilir (çalar başka sese geçmişse dokunma)
		_hirilti = null
	if basla:
		cizim.play(&"hazir")
		_hirilti = oyun.ses.cal(&"hirilti", position.x)
		if oyun.gorunur_mu(position.x):
			oyun.ece.soyle(&"tukuren")


## Kimse menzilde değilken duracağı yer: duvarın dışı; duvar yoksa en yakın kişiye doğru, kimse yoksa evin karşısı.
func _tukur_yeri() -> float:
	if yuvadan:
		var y := _yakin_av(oyun.A.kovalama.x, NAN)
		return oyun.B.yuva_x if is_nan(y) else y
	var d := oyun.dis_duvar(yan)
	if d != null and (position.x - d.position.x) * yan > 0.0:
		return d.position.x + yan * oyun.A.tukur_durak
	var av := _yakin_av(700.0, NAN)
	return yan * oyun.A.tukur_menzil if is_nan(av) else av


## Şişen kese: çizimle birlikte büyür, son anda hızlı hızlı çakar; ağzından damla sızar.
func _kese_ciz() -> void:
	var p := 1.0 - hazirlik / oyun.A.tukur_hazirlik
	_kese.position.x = cizim.position.x
	_kese.frame = cizim.frame
	_kese.flip_h = yon < 0
	var yer := KESE[mini(cizim.frame, 3)]
	_hale.position = Vector2(yer.x * yon, yer.y)
	var cak := 0.35 if p > 0.72 and fmod(hazirlik, 0.14) < 0.07 else 0.0
	_hale.scale = Vector2.ONE * (0.6 + 0.6 * p)
	_hale.modulate = Color(0.72, 0.92, 0.28, 0.15 + 0.45 * p + cak)
	if int(hazirlik / 0.4) != int((hazirlik + get_physics_process_delta_time()) / 0.4):
		oyun.kirinti(position + Vector2(cizim.position.x + yon * 12.0, -30), [Color("b2d03e"), Color("78942a")], 2, 12.0)


## `engel` verilmişse yalnız onun dışında kalanlar sayılır.
func _yakin_av(menzil: float, engel: float) -> float:
	var iyi := NAN
	var en := menzil
	var l := oyun.lider
	if l.ayakta() and absf(l.position.x - position.x) < en and (is_nan(engel) or (l.position.x - engel) * yan > -5.0):
		en = absf(l.position.x - position.x)
		iyi = l.position.x
	for k in oyun.kisiler:
		var m := absf(k.position.x - position.x)
		if m < en and k.dokunulur() and (is_nan(engel) or (k.position.x - engel) * yan > -5.0):
			en = m
			iyi = k.position.x
	for k in oyun.komsular:
		var m := absf(k.position.x - position.x)
		if m < en and k.dokunulur() and (is_nan(engel) or (k.position.x - engel) * yan > -5.0):
			en = m
			iyi = k.position.x
	return iyi


## Temas eden kişiye ya da lidere: önce hazırlanır, sonra vurur.
func _vur(dt: float) -> bool:
	var l := oyun.lider
	var lidere := l.ayakta() and absf(l.position.x - position.x) < 16.0
	var kisi: Figur = null                                  # `Kisi` ya da `Komsu`
	if not lidere:
		for k in oyun.kisiler:
			if k.dokunulur() and absf(k.position.x - position.x) < 14.0:
				kisi = k
				break
	if not lidere and kisi == null:
		for k in oyun.komsular:
			if k.dokunulur() and absf(k.position.x - position.x) < 14.0:
				kisi = k
				break
	if not lidere and kisi == null:
		_temas = 0.0
		return false
	_temas += dt
	if _temas < oyun.A.vurus_hazirlik or _ara > 0.0:
		oynat(&"idle" if tur != &"kosan" else &"walk")
		return true
	_temas = 0.0
	_ara = oyun.A.vurus_ara
	bir_kez(&"attack", 0.6)
	oyun.ses.cal(&"zombie_attack", position.x)
	if lidere:
		bak(signi(int(l.position.x - position.x)))
		l.vurul(-yan if gececi() else signi(int(l.position.x - position.x)))
	else:
		kisi.vurul()
	return true
