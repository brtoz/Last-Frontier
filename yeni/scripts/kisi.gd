class_name Kisi
extends Figur
## Yerleşimin insanı. Emir almaz: role göre kendi işini bulur.
## BASIBOS kampta oturur; BOS aletsiz köylü; CEKIC yapar ve söker; SILAH avlanır ve nöbet tutar.

const BASIBOS := &"basibos"
const BOS := &"bos"
const CEKIC := &"cekic"
const SILAH := &"silah"
## Ateşin iki yanındaki oturma yerleri, ateşe göre (Ece 51 px ötede oturur); yuva batıdaysa aynası.
const ATES_YERI: Array[float] = [25.0, -25.0, 51.0, 77.0, 103.0]

## Kampta sönük ateşin çevresi.
const KAMP_YERI: Array[float] = [-26.0, 30.0, 54.0]

var rol := BOS
## Başıboşken ait olduğu kampın yeri ve oradaki sırası.
var kamp := 0.0
var kamp_sira := 0
var oturuyor := false
var kaciyor := false
## Cebinde lidere verilmeyi bekleyen hurda.
var cep := 0
var icerde := false
var kulede := false
var isim: IsYeri
## Silahlının tuttuğu yan.
var yan := 1
var odeme: Odeme
## Yer verildi: aletiyle araca yürüyor.
var yolcu := false:
	set(v):
		yolcu = v
		queue_redraw()
## Vuruldu ama revirde yatağı var: aletiyle oraya gider, sabah kalkar.
var yarali := false
var yatak := 0
var _yatiyor := false
## Yataktaki çizimi; sabah önce yatakta doğrulur, sonra kalkar.
var _yatan: Sprite2D
var _dogrul := 0.0
var _bekle := 0.0
var _ver := 0.0
var _vurus := 0.0


func dogur(o: Oyun, x: float, r: StringName) -> void:
	kur(o, &"kisi")
	position.x = x
	odeme = Odeme.yap(&"kisi", o.B.bedel[&"kisi"], -58, _alinabilir, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)
	rol_ver(r)


func rol_ver(r: StringName) -> void:
	_ayaga()
	rol = r
	isim = null
	kulede = false
	match r:
		CEKIC: cizim.sprite_frames = Resim.karakter("worker", Resim.CEKICLI)
		SILAH: cizim.sprite_frames = Resim.karakter("soldier", Resim.SILAHLI)
		_: cizim.sprite_frames = Resim.karakter("villager", Resim.KOYLU)
	cizim.modulate = Color("c9bfae") if r == BASIBOS else Color.WHITE
	cizim.play(&"idle")
	if r == SILAH:
		yan = oyun.bos_yan(self)


func _alinabilir() -> bool:
	if rol == BASIBOS:
		return oturuyor and not oyun.gece
	return not yolcu and not yarali and not icerde and not kulede and oyun.arac.yolcu_alir()


func _odendi() -> void:
	if rol == BASIBOS:
		katil()
		return
	yolcu = true
	isim = null
	oyun.ses.cal(&"rescue", position.x)
	oyun.olay.emit(&"odendi", &"yolcu")


func katil() -> void:
	oturuyor = false
	kaciyor = false
	rol_ver(BOS)
	oyun.ses.cal(&"rescue", position.x)
	oyun.olay.emit(&"odendi", &"kisi")


## Yer verilip aracı bekleyenin sırt çantası.
func _draw() -> void:
	if yolcu and not _yatiyor and oyun.arac.erken_yer():
		draw_rect(Rect2(cizim.position.x - 4.0 - yon * 9.0, -33, 8, 12), Color("6b4e38"))
		draw_rect(Rect2(cizim.position.x - 4.0 - yon * 9.0, -33, 8, 3), Color("a0744b"))


## Zombi vurdu: revirde boş yatak varsa oraya gider; yoksa alet yere düşer, kişi en yakın kampa kaçar.
func vurul() -> void:
	var bos_yatak := oyun.bos_yatak() if rol in [CEKIC, SILAH] else -1
	if bos_yatak >= 0:
		oyun.dusur(position.x, cep, 0.0, -30.0)
		cep = 0
		oyun.ses.cal(&"unit_hurt", position.x)
		yarala(bos_yatak)
		oyun.olay.emit(&"yaralandi", rol)
		return
	oyun.alet_dusur(position.x, rol)
	oyun.dusur(position.x, cep, 0.0, -30.0)
	cep = 0
	oyun.ses.cal(&"unit_hurt", position.x)
	oyun.olay.emit(&"kisi_kayip", rol)
	yolcu = false
	rol_ver(BASIBOS)
	kampa_yolla()


func yarala(y: int) -> void:
	_ayaga()
	yarali = true
	yatak = y
	isim = null
	kayma = 0.0
	_kuleye(false)


## Sabah: aletiyle ayağa kalkar.
func kalk() -> void:
	yarali = false
	cizim.rotation = 0.0
	if not _yatiyor:
		oynat(&"idle")
		return
	_yatan.frame = 2
	_dogrul = 1.3 + 0.7 * yatak


## Yataktan iner.
func _ayaga() -> void:
	_yatiyor = false
	_dogrul = 0.0
	cizim.rotation = 0.0
	if _yatan != null:
		_yatan.queue_free()
		_yatan = null
		cizim.visible = true
		_golge.visible = true
	queue_redraw()


## Kolunu tutarak revire yürür, yatağına uzanır.
func _revire(dt: float) -> void:
	var r := oyun.yapilar[&"RE"].position.x
	if _yatiyor:
		_yatan.frame = 1 if fmod(oyun.gecen + yatak * 0.9, 2.6) < 1.1 else 0   # soluk alır
		return
	if not git(r + (-23.0 if yatak == 0 else 24.0), oyun.A.kacis_hiz, dt):
		cizim.rotation = 0.14 * yon
		oynat(&"walk")
		return
	_yatiyor = true
	bak(1)
	cizim.rotation = 0.0
	cizim.position = Vector2.ZERO
	cizim.play(&"idle")
	cizim.visible = false
	_golge.visible = false
	_yatan = Resim.dur("karakter/%s_yatan" % Resim.ROL[rol], 3)
	_yatan.position.y = 1
	_yatan.material = cizim.material
	add_child(_yatan)
	oyun.ses.cal(&"yatak", position.x)
	queue_redraw()


func kampa_yolla() -> void:
	oturuyor = false
	kaciyor = true
	var yer := oyun.kamp_yeri(position.x)
	kamp = yer[0]
	kamp_sira = yer[1]


## Yatanın çizimi yatağında durur.
func _kay(dt: float) -> void:
	if not _yatiyor:
		super(dt)


func dokunulur() -> bool:
	return rol in [CEKIC, SILAH] and not icerde and not kulede and not yarali


func adim(dt: float) -> void:
	_vurus -= dt
	_bekle -= dt
	if oyun.arac.gidiyor:                                   # kalanlar geçen araca el sallar
		_vedalas()
		return
	if yarali:
		odeme.ad = &"yolcu"
		_revire(dt)
		return
	if _dogrul > 0.0:
		_dogrul -= dt
		if _dogrul > 0.0:
			return
		oyun.ses.cal(&"yatak", position.x, 1.15)
		_ayaga()
	_cep_ver(dt)
	odeme.ad = &"kisi" if rol == BASIBOS else &"yolcu"
	odeme.kayma = cizim.position.x
	if oyun.arac.suruyor(self, dt):
		return
	if yolcu and oyun.arac.binilir():
		if not (rol == SILAH and vur()) and _yuru(oyun.arac.position.x - 20.0 * oyun.yy, dt):
			oyun.arac.bin(self)
		return
	if oyun.baskin.yonet(self, dt):
		return
	if rol != BASIBOS and not icerde and oyun.arac.isinir() and absf(oyun.arac.position.x - position.x) < 900.0 and oyun.zombi_yakin(position.x, oyun.A.silahli_menzil) == null:
		bak(int(signf(oyun.arac.position.x - position.x)))  # motor hırladı: herkes durup bakar
		oynat(&"idle")
		return
	if rol != BASIBOS and odeme.gorunur and oyun.zombi_yakin(position.x, oyun.A.kacis_menzili) == null:
		bak(int(signf(oyun.lider.position.x - position.x - cizim.position.x)))  # lider yanındayken durup ona bakar: yer verilecek kişi kaçmaz
		oynat(&"idle")
		return
	var arabada := rol == CEKIC and oyun.arac.siginak(self)
	var yol := absf(position.x - oyun.arac.position.x) if arabada else absf(position.x) - 250.0
	var eve := oyun.akin_var() or oyun.gece or oyun.gun_kalan() < oyun.A.alaca * 0.7 + maxf(0.0, yol) / oyun.A.koylu_hiz
	if icerde:
		if not eve:
			icerde = false
			visible = true
			position.x = 10.0 if absf(position.x) < 300.0 else position.x
			oyun.arac.tazele()
		else:
			return
	match rol:
		BASIBOS: _basibos(dt)
		SILAH: _silahli(dt, eve or oyun.baskin.surer())
		_: _calisan(dt, eve, arabada)


func _vedalas() -> void:
	var fark := oyun.arac.position.x - position.x
	if yarali:
		return
	if rol == BASIBOS:
		oynat(&"sit" if oturuyor else &"idle")
	elif absf(fark) < 330.0:
		bak(int(signf(fark)))
		oynat(&"el")
	else:
		oynat(&"idle")


func _cep_ver(dt: float) -> void:
	_ver -= dt
	var l := oyun.lider
	if cep > 0 and _ver <= 0.0 and l.ayakta() and l.yer_var() and absf(l.position.x - position.x) < oyun.A.cep_menzili:
		_ver = 0.13
		cep -= 1
		oyun.lidere_at(position + Vector2(0, -24))


func _yuru(hedef: float, dt: float, hiz := 0.0) -> bool:
	var h := oyun.A.koylu_hiz if hiz <= 0.0 else hiz
	if rol != SILAH and oyun.zombi_yakin(position.x, oyun.A.kacis_menzili) != null:
		h = oyun.A.kacis_hiz
	if git(hedef, h, dt):
		return true
	oynat(&"walk")
	return false


## Baskındaki yürüyüş: verilen hızla gider, varınca durur.
func yola(hedef: float, dt: float, hiz: float) -> bool:
	if git(hedef, hiz, dt):
		oynat(&"idle")
		return true
	oynat(&"walk")
	return false


func _basibos(dt: float) -> void:
	if oturuyor:
		oynat(&"sit")
		return
	if _yuru(kamp + KAMP_YERI[mini(kamp_sira, 2)], dt, oyun.A.kacis_hiz if kaciyor else 0.0):
		oturuyor = true
		kaciyor = false
		bak(-1 if kamp_sira > 0 else 1)


func _calisan(dt: float, eve: bool, arabada: bool) -> void:
	if eve and arabada:                                     # evi uzak: geceyi arabada geçirir, sabah işe oradan başlar
		if _yuru(oyun.arac.position.x + 20.0, dt):
			icerde = true
			visible = false
			oyun.arac.tazele()
		return
	if eve:
		isim = null
		if oyun.yapilar[&"K"].seviye == 0:
			_ates_basi(dt)
		elif _yuru(0.0, dt, 90.0):
			icerde = true
			visible = false
		return
	if rol == BOS and _alet_ara(dt):
		return
	isim = oyun.is_bul(self)
	if isim == null:
		if oyun.arac.basinda_bekle(self):
			if _yuru(oyun.arac.is_x() + 20.0 * (oyun.rol_sirasi(self) * 2 - 1), dt):
				bak(int(signf(oyun.lider.position.x - position.x)))
				oynat(&"idle")
			return
		_ates_basi(dt)
		return
	var sira := oyun.is_sirasi(self)
	if not _yuru(isim.is_x() + (-20.0 if sira == 0 else 20.0), dt):
		return
	bak(1 if sira == 0 else -1)
	if cizim.animation != &"work":
		_vurus = 0.45                                       # ses ve toz aletin indiği karede
	oynat(&"work")
	if _vurus <= 0.0:
		_vurus = 0.75 / cizim.speed_scale
		oyun.vurus_izi(isim, position.x + yon * 14.0)
		isim.vuruldu()
		oyun.ses.cal(&"cekic_a" if oyun.zar.randf() < 0.5 else &"cekic_b", position.x, oyun.zar.randf_range(0.9, 1.1))
	isim.calis((oyun.A.cekic_gucu if rol == CEKIC else 1.0) * dt, self)


## Yerdeki ya da tezgâhtaki alete gider ve kendisi alır.
func _alet_ara(dt: float) -> bool:
	var y := oyun.alet_bul(self)
	if y == null:
		return false
	if _yuru(y.position.x, dt):
		var r: StringName
		if y is Yapi:
			r = (y as Yapi).alet()
			(y as Yapi).raf -= 1
			(y as Yapi).tazele()
		else:
			r = y.get_meta(&"alet")
			oyun.aletler.erase(y)
			y.queue_free()
		rol_ver(r)
		oyun.ses.cal(&"upgrade", position.x)
		oyun.olay.emit(&"alet", r)
	return true


func _ates_basi(dt: float) -> void:
	var i := oyun.rol_sirasi(self)
	var bos_yer := 46.0 if oyun.baskin.fici_var() else 92.0  # hazır fıçının arkasında kalmasın
	var yer: float = oyun.B.ates_x + oyun.yy * ATES_YERI[mini(i, ATES_YERI.size() - 1)] if rol == BOS else oyun.yy * (bos_yer - 26.0 * i)
	if _yuru(yer, dt):
		if rol == BOS:
			bak(-1 if yer > oyun.B.ates_x else 1)
			oynat(&"sit")
		else:
			oynat(&"idle")


## Menzildeki zombiye ateş eder; menzil boşsa false. Yürürken yalnız gittiği yöne, adımını bozmadan.
func vur(yururken := false) -> bool:
	var menzil := oyun.A.kule_menzil if kulede else oyun.A.silahli_menzil
	var z := oyun.nisan(position.x, menzil)
	if z == null:
		return false
	var yanda := signi(int(z.position.x - position.x))
	if yururken and yanda != yon:
		return false
	bak(yanda)
	if _bekle <= 0.0:
		_bekle = oyun.A.silahli_aralik
		if not yururken:
			bir_kez(&"attack", 0.5)
		oyun.ates(position + Vector2(cizim.position.x + yon * 24, -31), z, oyun.A.silahli_isabet, self)
	oynat(&"walk" if yururken else &"idle")
	return true


func _silahli(dt: float, eve: bool) -> void:
	if vur():
		return
	var hedef: float
	var sira := oyun.rol_sirasi(self)
	var kule: Yapi = oyun.yapilar.get(&"KE" if yan == oyun.yy else &"KW")   # ikinci kulenin yeri her bölgede yok
	if eve:
		var kuleye := kule != null and kule.seviye > 0 and sira == 0
		if kuleye and absf(position.x - kule.position.x) < 2.0:
			_kuleye(true)
			oynat(&"idle")
			bak(yan)
			return
		_kuleye(false)
		var d := oyun.dis_duvar(yan)
		hedef = kule.position.x if kuleye else ((d.position.x if d != null else yan * 90.0) - yan * (26.0 + 24.0 * sira))
	else:
		_kuleye(false)
		var av := oyun.av_bul(self)
		if cep >= oyun.A.cep_dolu:
			hedef = yan * (150.0 + 22.0 * sira)
		elif av != null:
			hedef = av.position.x
		else:
			var d := oyun.dis_duvar(yan)
			hedef = (d.position.x if d != null else yan * 280.0) + yan * (50.0 + 26.0 * sira)
	if _yuru(hedef, dt):
		bak(yan)
		oynat(&"idle")


func _kuleye(k: bool) -> void:
	if kulede != k:
		kulede = k
		position.y = -93.0 if k else 0.0
		z_index = -6 if k else 0


## Kamptan ya da kayıttan: yerinde otursun.
func otur(yer: float, sira: int) -> void:
	kamp = yer
	kamp_sira = sira
	position.x = yer + KAMP_YERI[mini(sira, 2)]
	oturuyor = true
	bak(-1 if sira > 0 else 1)
