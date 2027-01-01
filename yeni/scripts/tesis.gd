class_name Tesis
extends Node2D
## Yer altı tesisi: tavan lambaları, sona giden panolar, iki son yer (yayın direği ve kapı) ve oralarda olanlar.
## Panoların üçü takılınca ertesi sabah iki yer birden açılır; birine ödenen ötekini kapatır.

const TAVAN := -294.0
const LAMBA_ARA := 300.0
## Lambalar akşam bu süre içinde uçlardan eve doğru söner.
const SONME := 30.0
## Denek 0'ın geleceği akşam onun yanındaki uzak lambalar bu kadar önce söner.
const ERKEN := 48.0
## Lambanın kısık hali: jeneratöre ödenmemiş kemerler böyle yanar.
const KISIK := 0.5
## Hiç lamba yokken dünyanın gündüz rengi bununla çarpılır; ışık bir lambadan bu kadar uzağa varır.
const GOLGE := Color(0.41, 0.48, 0.57)
const ERIM := 250.0
## Gölge dokusunun bir pikseli kaç dünya pikseli.
const GOZE := 16.0
## Atılan hurdanın, yayının sesinin ve son dalganın yayılma hızı (px/sn).
const AKIS := 720.0
const NABIZ_HIZ := 620.0
const SABAH_HIZ := 210.0
## Direğin basamakları: aşağıdan yukarı yanar, son gecede geçen süreyi gösterir.
const BASAMAK := 9
const SOGUK := Color("dff2ee")
## Kapının açılıp kapanması, saniye.
const KANAT := 1.5
## Kapıya yürüyüşün hızı ve sırada bekleyenlerin arası.
const SIRA := 26.0
const KAPI_HIZ := 95.0
## Kapının önünde liderin beklediği yer (kapıya göre) ve kartın okunma süresi.
const LIDER_YERI := 62.0
const KART_SURESI := 1.5

var oyun: Oyun
var panolar: Array[Pano] = []
## Üçüncü panonun takıldığı gün.
var takilan_gun := 0
var secilen := &""
var yayin: Odeme
var kapi: Odeme
var _lambalar: Array[Lamba] = []
## Lambaların ulaşamadığı yer: dünyanın üstüne çarpılan tek satırlık doku.
var _golge := Sprite2D.new()
var _golge_img: Image
var _golge_doku: ImageTexture
var _golge_iz := []
var _ilk := true
## Jeneratöre hurda düştüğünden beri geçen süre: ışık oradan iki yana yürür.
var _akis := 99.0
var _direk: Sprite2D
var _kapi: Sprite2D
var _kapi_cam: Sprite2D
var _kapi_yer: Sprite2D
## Kapının açıklığı, 0..1.
var _acik_pay := 0.0
var _aciliyor := false
var _isiklar := Node2D.new()
## Karartılmayan çizimin malzemesi.
var _parlak := CanvasItemMaterial.new()
var _direk_isik: Sprite2D
var _kapi_isik: Sprite2D
var _nabiz := -1.0
var _soz := 0.0
## Kapıdan girenler sırayla; lider en sondadır.
var _girenler: Array[Figur] = []
var _kapi_t := -1.0
var _kart := 0.0
var _kapandi := -1.0
var _kapaniyor := false
var _denek: AnimatedSprite2D
## Yayın bitti: geçen süre, diz çöken Denek 0 ve yanına giden Leyla.
var _sabah := -1.0
var _coken: Zombi
var _leyla: Yoldas
var _sise := 0.0


## Tavanda bir lamba. `sira`: evden kaçıncı kemer; jeneratörün o sayıda lambası yanıyorsa tam parlar.
class Lamba:
	var x := 0.0
	var sira := 0
	var cizim: Sprite2D
	var koni: Sprite2D
	var hedef := -1                                         # 0 sönük, 1 kısık, 2 tam
	var yanan := 0
	var bekle := 0.0
	var kirp := 0.0
	var guc := 0.0


func kur(o: Oyun) -> void:
	oyun = o
	var x := (ceilf(o.B.harita.x / LAMBA_ARA) - 0.5) * LAMBA_ARA
	while x < o.B.harita.y + LAMBA_ARA:
		var l := Lamba.new()
		l.x = x
		l.sira = int(absf(x) / LAMBA_ARA)
		l.cizim = Resim.dur("dunya/yer_lamba", 3)
		l.cizim.position = Vector2(x, TAVAN + 34.0)
		l.cizim.z_index = -49
		add_child(l.cizim)
		l.koni = Sprite2D.new()
		l.koni.texture = preload("res://assets/efekt/yer_koni.png")
		l.koni.centered = false
		l.koni.position = Vector2(x - l.koni.texture.get_width() * 0.5, TAVAN + 32.0)
		l.koni.z_index = -48
		o.manzara.parlat(l.koni)
		add_child(l.koni)
		_lambalar.append(l)
		x += LAMBA_ARA
	_golge_kur()
	_parlak.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for i in o.B.pano.size():
		var p := Pano.new()
		p.kur(o, i)
		panolar.append(p)
		o.add_child(p)
	o._sus("dunya/yer_kulube", o.B.kulube_x, -7)
	_direk = o._sus("yapi/yayin", o.B.yayin_x, -9)
	_kapi = Resim.dur("dunya/yer_kapi", 6)
	_kapi.position = Vector2(o.B.son_kapi_x, 2)
	_kapi.z_index = -7
	add_child(_kapi)
	_kapi_cam = Resim.dur("dunya/yer_kapi_cam", 2)          # yuvarlak cam: ardı baştan beri görünür, seçim açılınca ısınır
	_kapi_cam.position = Vector2(29, -46)
	_kapi.add_child(_kapi_cam)
	_kapi_yer = Sprite2D.new()                              # kapıdan yere dökülen ışık
	_kapi_yer.texture = preload("res://assets/efekt/yer_kapi_isik.png")
	_kapi_yer.centered = false
	_kapi_yer.position = Vector2(o.B.son_kapi_x - 130.0, 1)
	_kapi_yer.z_index = -52
	o.manzara.parlat(_kapi_yer)
	add_child(_kapi_yer)
	_direk_isik = o.manzara.lamba(self, Vector2(o.B.yayin_x, -60), 104, Color("bfe0dc"), 0.0)
	_kapi_isik = o.manzara.lamba(self, Vector2(o.B.son_kapi_x, -50), 104, Color("f5d28a"), 0.0)
	for l: Sprite2D in [_direk_isik, _kapi_isik]:
		o.manzara.hep_yak(l)
	_isiklar.z_index = -3
	_isiklar.draw.connect(_ciz)
	o.manzara.isiksiz(_isiklar)
	add_child(_isiklar)
	yayin = _yer(&"YD", o.B.yayin_x, func() -> bool: return _acik() and _duyuldu() and kapi.dolu + kapi.yolda == 0, _yayin_odendi)
	kapi = _yer(&"KA", o.B.son_kapi_x, func() -> bool: return _acik() and yayin.dolu + yayin.yolda == 0, _kapi_odendi)


func _yer(ad: StringName, x: float, ne_zaman: Callable, sonra: Callable) -> Odeme:
	var o := Odeme.yap(ad, oyun.B.bedel[ad], -70, ne_zaman, sonra)
	o.position.x = x
	o.ara = oyun.A.secim_ara
	add_child(o)
	return o


# --- Panolar ---

func takilan() -> int:
	return panolar.filter(func(p: Pano) -> bool: return p.takili).size()


func takildi() -> void:
	if takilan() == panolar.size():
		takilan_gun = oyun.gun


## Şimdi ödenebilecek pano; yoksa null.
func siradaki() -> Pano:
	for p in panolar:
		if p._acik():
			return p
	return null


## Parası ödenmiş, takılmayı bekleyen pano.
func isi() -> Pano:
	for p in panolar:
		if p.kalan > 0.0:
			return p
	return null


func secim_acik() -> bool:
	return takilan_gun > 0 and oyun.gun > takilan_gun


func sabah() -> void:
	for p in panolar:
		p.tazele()
	if secim_acik() and oyun.gun == takilan_gun + 1:
		oyun.ses.cal(&"lamba", oyun.lider.position.x)
		oyun.olay.emit(&"secim_acik", &"")


# --- Lambalar ---

func _golge_kur() -> void:
	_golge_img = Image.create(96, 1, false, Image.FORMAT_RGBA8)
	_golge_img.fill(Color.WHITE)
	_golge_doku = ImageTexture.create_from_image(_golge_img)
	_golge.texture = _golge_doku
	_golge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_golge.centered = false
	_golge.scale = Vector2(GOZE, 420)
	_golge.z_index = 5                                      # yerdeki hurdanın, saçılanların ve ödeme yuvalarının altında
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_golge.material = m
	add_child(_golge)


## Jeneratöre hurda düştü: ışık oradan iki yana, kemer kemer yürür.
func besle() -> void:
	_akis = 0.0


## 0 sönük, 1 kısık, 2 tam. Tam yanan kemer sayısı jeneratörün yanan lambası kadardır: biri biterken en dıştaki kısılır.
func _lamba_hedefi(l: Lamba) -> int:
	if oyun.vitrin:
		return 0
	if _sabah >= 0.0:                                       # yayının ardından salon direkten dışa doğru aydınlanır
		return 2 if absf(l.x - oyun.B.yayin_x) < _sabah * SABAH_HIZ else 0
	if oyun.gece:
		return 0
	if _kapandi >= 0.0:                                     # son kez: uçtan kapıya doğru söner
		return 1 if _kapandi < 0.5 + 2.4 * (1.0 - clampf(absf(oyun.B.son_kapi_x - l.x) / 700.0, 0.0, 1.0)) else 0
	if _kapi_t >= 0.0:
		return 1
	if secilen == &"yayin":                                 # jeneratör artık yalnız direği kaldırıyor
		return 0
	var uzak := absf(l.x) / oyun.B.harita.y
	var esik := 3.0 + (SONME - 3.0) * uzak
	if absf(l.x) > 1500.0 and oyun.denek_gecesi() and signf(l.x) == oyun.agir_yan():
		esik = ERKEN
	if oyun.gun_kalan() <= esik or not oyun.varis and oyun.gun > 1 and oyun.t < 0.7 + 5.0 * uzak:
		return 0
	if yayin.dolu + yayin.yolda + kapi.dolu + kapi.yolda > 0:   # güç oraya akıyor; bırakınca geri gelir
		return 1
	return 2 if l.sira < oyun.jenerator.yanan() else 1


## Değişen lambanın sırası: ışık bir yerden başlar, ötekilere yürür.
func _gecikme(l: Lamba) -> float:
	if _akis < 3.0:
		return absf(l.x - oyun.B.jenerator_x) / AKIS
	if secilen == &"yayin" and not oyun.gece:               # uzaktakiler önce söner, güç direğe toplanır
		return 1.6 * (1.0 - clampf(absf(l.x - oyun.B.yayin_x) / 700.0, 0.0, 1.0))
	return 0.0


## O uzaklıktan geçen dalganın o anki etkisi.
static func _dalga(sure: float, hiz: float, uzak: float) -> float:
	return clampf(1.0 - absf(sure * hiz - uzak) / 120.0, 0.0, 1.0)


func _lambalari_isle(dt: float) -> void:
	_akis += dt
	var denek: Zombi
	if oyun.gece:
		for z in oyun.zombiler:
			if z.tur == &"denek":
				denek = z
	for l in _lambalar:
		var h := _lamba_hedefi(l)
		if h != l.hedef:
			l.hedef = h
			l.bekle = 0.0 if _ilk else maxf(0.001, _gecikme(l))
			if _ilk:
				l.yanan = h
				l.guc = [0.0, KISIK, 1.0][h]
		if l.bekle > 0.0:
			l.bekle -= dt
			if l.bekle <= 0.0 and l.yanan != l.hedef:
				if l.yanan == 0 or l.hedef == 0 or _akis < 3.0:     # kısılma sessizdir, yanma ve sönme röleyle duyulur
					l.kirp = 0.42 if l.hedef > l.yanan else 0.24
					if absf(l.x - oyun.lider.position.x) < 560.0 and not oyun.vitrin:
						oyun.ses.cal(&"role", l.x, 1.12 if l.hedef > l.yanan else 0.82)
				l.yanan = l.hedef
		var son: float = [0.0, KISIK, 1.0][l.yanan]
		if l.kirp > 0.0:                                    # floresan gibi: iki kez kırpar, sonra tutar
			l.kirp -= dt
			l.guc = son if fmod(l.kirp, 0.16) > 0.08 else 0.12
		else:
			l.guc = move_toward(l.guc, son, dt * (1.6 if l.yanan == 1 else 6.0))
		var ek := 0.45 * _dalga(_akis, AKIS, absf(l.x - oyun.B.jenerator_x)) if _akis < 4.0 else 0.0
		if _nabiz >= 0.0:
			ek += 0.7 * _dalga(_nabiz, NABIZ_HIZ, absf(l.x - oyun.B.yayin_x))
		if denek != null and not denek.diz and absf(denek.position.x - l.x) < 170.0 and secilen == &"":
			ek += 0.34 * maxf(0.0, sin(floorf(oyun.gecen * 11.0) * 2.4 + l.x))      # üstünden geçerken ölü lamba titrer: karaltısı belirir
		var g := l.guc + ek
		l.cizim.frame = 0 if g < 0.15 else 1 if g < 0.8 else 2
		l.koni.visible = g > 0.03
		l.koni.modulate.a = g
	_ilk = false
	_golge_isle()


## Lambaların arası loş, sönenin altı karanlıktır. Gece dünyanın kendi rengi zaten kararır, gölge çekilir.
func _golge_isle() -> void:
	var koyu := oyun.manzara.yer_koyu
	_golge.visible = not oyun.vitrin and koyu < 0.99
	if not _golge.visible:
		return
	var sol := floorf((oyun.kamera.position.x - 0.5 * GOZE * _golge_img.get_width()) / GOZE) * GOZE
	_golge.position = Vector2(sol, -330)
	var yakin: Array[Lamba] = []
	var iz := [sol, snappedf(koyu, 0.01), snappedf(oyun.manzara.yer_los, 0.02), _acik_pay]
	for l in _lambalar:
		if l.koni.visible and l.x > sol - ERIM and l.x < sol + GOZE * _golge_img.get_width() + ERIM:
			yakin.append(l)
			iz.append_array([l.x, snappedf(l.koni.modulate.a, 0.02)])
	if iz == _golge_iz:                                     # ışık değişmedikçe doku yeniden yazılmaz
		return
	_golge_iz = iz
	var g := GOLGE.lerp(Color.WHITE, koyu)
	var ates := 0.55 + 0.5 * oyun.manzara.yer_los
	for i in _golge_img.get_width():
		var x := sol + (i + 0.5) * GOZE
		var isik := 0.0
		for l in yakin:
			var uzak := absf(l.x - x)
			if uzak < ERIM:
				isik += l.koni.modulate.a * (1.0 - uzak / ERIM)
		if ates > 0.0 and absf(x - oyun.B.ates_x) < 130.0:      # ateşin ve açık kapının çevresinde gölge durmaz
			isik += ates * (1.0 - absf(x - oyun.B.ates_x) / 130.0)
		if _acik_pay > 0.0 and absf(x - oyun.B.son_kapi_x) < 190.0:
			isik += 1.6 * _acik_pay * (1.0 - absf(x - oyun.B.son_kapi_x) / 190.0)
		_golge_img.set_pixel(i, 0, g.lerp(Color.WHITE, minf(isik, 1.0)))
	_golge_doku.update(_golge_img)


## Yayının ardından lambalar yandı.
func aydin() -> bool:
	return _sabah > 1.4


## Gecenin payı: yayın bitince salon ağır ağır aydınlanır.
func gece_payi() -> float:
	return 1.0 if _sabah < 0.0 else 1.0 - smoothstep(0.6, 5.0, _sabah)


# --- Seçim ---

func _acik() -> bool:
	return secim_acik() and secilen == &"" and not oyun.gece


## Direk evin dibindedir: iki yer olduğu söylenmeden yuvaları belirmez. Söz bir gün içinde duyulmadıysa yine açılır.
func _duyuldu() -> bool:
	return oyun.ece.soylenen.has(&"guc") or oyun.gun > takilan_gun + 1


## Son yerlerden birine ödeme sürüyor ve çantadaki hurda bitirmeye yetiyor.
func odeniyor() -> bool:
	for o: Odeme in [yayin, kapi]:
		if o.dolu + o.yolda > 0 and o == oyun.lider.odeme_hedefi() and o.dolu + o.yolda + oyun.lider.canta >= o.bedel:
			return true
	return false


func _yayin_odendi() -> void:
	oyun.secimi_kaydet(yayin.bedel)
	secilen = &"yayin"
	oyun.olay.emit(&"odendi", &"YD")
	oyun.t = maxf(oyun.t, oyun.gunduz() - oyun.B.secim_aksam)
	oyun.ses.cal(&"yayin_ac", oyun.B.yayin_x)
	oyun.ece.soyle(&"yayinda")
	oyun.kaydet.emit()


## Yayının sesi salonu doldurur: karanlıktakiler bir an durur.
func nabiz() -> void:
	_nabiz = 0.0
	oyun.donuk = oyun.B.nabiz_suresi
	oyun.sarsinti = 0.25
	oyun.ses.cal(&"nabiz", oyun.lider.position.x)
	oyun.olay.emit(&"nabiz", &"")


func yayin_bitti() -> void:
	_sabah = 0.0
	oyun.donuk = 99.0                                       # ses hepsine sırayla varır (`_yayin_isle`)
	var x := oyun.lider.position.x
	for z in oyun.zombiler:
		if _coken == null and z.tur == &"denek" and not z.kaciyor and absf(z.position.x - x) < 300.0:
			_coken = z
	if _coken == null:                                      # uzaktaysa ya da çekilmişse sesin geldiği yere yürür
		_coken = oyun.zombi_yap(x + oyun.agir_yan() * 430.0, &"denek")
		_coken.boyla(oyun.denek_gelis - 1)
		_coken.can = 1
		_coken.cagir(x + oyun.agir_yan() * 170.0)
	else:
		_coken.diz_cok()
	_leyla = oyun.yoldasi(&"leyla")
	if _leyla != null:
		_leyla.set_physics_process(false)
		_leyla.visible = true
		var yari := oyun.get_viewport_rect().size.x * 0.5 + 30.0    # uzaktaysa ekranın hemen dışından yürüyerek girer
		_leyla.position.x = clampf(_leyla.position.x, minf(oyun.kamera.position.x, bakis()) - yari, maxf(oyun.kamera.position.x, bakis()) + yari)
	oyun.ses.muzik("")
	oyun.ses.cal(&"yayildi", oyun.lider.position.x)


## Kameranın baktığı yer: lider ile diz çökenin arası.
func bakis() -> float:
	return (oyun.lider.position.x + _coken.position.x) * 0.5 if _coken != null else oyun.lider.position.x


## Leyla şişeyle yanına gider; yara kapanır.
func _yayin_isle(dt: float) -> void:
	_sabah += dt
	for z in oyun.zombiler:
		if z != _coken and not z.sustu and absf(z.position.x - oyun.B.yayin_x) < _sabah * SABAH_HIZ:
			z.sus()
	if _leyla != null and _coken.diz and _sise == 0.0:
		var yer := _coken.position.x - 24.0 * signf(_coken.position.x - _leyla.position.x)
		_leyla.oynat(&"walk")
		if _leyla.git(yer, 120.0, dt):
			_leyla.bak(int(signf(_coken.position.x - yer)))
			_leyla.oynat(&"work")
			_sise = _sabah
			oyun.ses.cal(&"iyilesti", yer)
			_coken.iyiles()
	if _sabah > 15.0 or _sise > 0.0 and _sabah > _sise + 5.0:
		oyun.bolgeyi_bitir(&"yayin")


func _kapi_odendi() -> void:
	oyun.secimi_kaydet(kapi.bedel, true)
	secilen = &"kapi"
	oyun.olay.emit(&"odendi", &"KA")
	oyun.kaydet.emit()
	oyun.kapanista = true
	oyun.lider.hedef_birak()
	if oyun.girdi != null:
		oyun.girdi.acik = false
	for z in oyun.zombiler:
		z.kac()
	var x := oyun.B.son_kapi_x
	var y := signf(x)
	var selim := oyun.yoldasi(&"selim")
	if selim != null:                                       # kart onda: önden yürür
		_girenler.append(selim)
	for f in oyun.yoldaslar:
		if f != selim:
			_girenler.append(f)
	_girenler.append(oyun.ece)
	for k in oyun.kisiler:
		if k.rol != Kisi.BASIBOS:
			k._ayaga()
			k._kuleye(false)
			k.icerde = false
			_girenler.append(k)
	# Lider kapının öbür kanadında durur, kart okutan Selim'in önünü kapatmaz; ötekiler ekranın dışından yürüyerek gelir.
	var kenar := minf(oyun.kamera.position.x * y, x * y + LIDER_YERI - 70.0) - oyun.get_viewport_rect().size.x * 0.5 - 30.0
	for i in _girenler.size():
		var f := _girenler[i]
		if not f.visible or not oyun.gorunur_mu(f.position.x):
			f.position.x = y * (kenar - SIRA * i)
		f.visible = true
		f.kayma = 0.0
		f.cizim.position.x = 0.0
	_girenler.append(oyun.lider)
	for f in _girenler:
		f.set_physics_process(false)
		f.bak(int(y))
	oyun.lider.position.x = x + y * LIDER_YERI
	oyun.lider.bak(-int(y))
	oyun.lider.oynat(&"idle")
	_kapi_t = 0.0
	oyun.ses.muzik("music_story", -10.0)


## Kart okunur, kapı açılır, herkes bir bir girer, lider son girer; kapı kapanır, Denek 0 önünde durur.
func _kapi_isle(dt: float) -> void:
	_kapi_t += dt
	var x := oyun.B.son_kapi_x
	var y := int(signf(x))
	if _kapandi >= 0.0:
		_kapandi += dt
		_kapi_cam.z_as_relative = false                     # gölgenin üstünde: salon kararır, cam sıcak kalır
		_kapi_cam.z_index = 6
		if _kapandi > 1.6 and _denek == null:
			var boy := clampi(oyun.denek_gelis - 1, 0, 3)
			_denek = AnimatedSprite2D.new()
			_denek.sprite_frames = Resim.denek(boy)
			_denek.offset.y = -48 if boy == 0 else -64
			_denek.material = oyun.manzara.kenar(&"denek")
			_denek.position = Vector2(x - y * 380.0, 0)
			_denek.flip_h = y < 0
			add_child(_denek)
			_denek.play(&"walk")
			oyun.ses.cal(&"agir_adim", _denek.position.x)
		elif _denek != null and _denek.animation == &"walk":
			var once := _denek.position.x
			_denek.position.x = move_toward(once, x - y * 40.0, 62.0 * dt)
			if int(once / 24.0) != int(_denek.position.x / 24.0):
				oyun.ses.cal(&"agir_adim", _denek.position.x, 0.95)
			if _denek.position.x == x - y * 40.0:           # sırtını kapıya verir: yine onu bekliyor
				_denek.flip_h = y > 0
				_denek.play(&"idle")
				_kapandi = 20.0
		elif _kapandi > 23.0:
			oyun.bolgeyi_bitir(&"kapi")
		return
	if _kapaniyor:
		_kapat(dt)
		return
	var acildi := _acik_pay >= 1.0
	var kalan := false
	for i in _girenler.size():
		var f := _girenler[i]
		if not f.visible:
			continue
		if f == oyun.lider:
			if kalan or not acildi:
				continue
		var son := x - y * (44.0 + SIRA * i) if not acildi and i < _girenler.size() - 1 else x
		if f.git(son, KAPI_HIZ, dt):
			f.oynat(&"point" if i == 0 and not acildi and f is Yoldas else &"idle")
			if i == 0:
				f.bak(y)
				_kart += dt
			if acildi:
				f.visible = false
				oyun.ses.cal(&"step", x, 0.9)
		else:
			f.oynat(&"walk")
			if acildi:                                      # eşikte ışığa karışır
				f.modulate.a = clampf(absf(f.position.x - x) / 24.0, 0.0, 1.0)
		if f != oyun.lider:
			kalan = kalan or f.visible
	if not _aciliyor and _kart > KART_SURESI and not acildi:
		_aciliyor = true
		oyun.ses.cal(&"gecit", x)
		oyun.olay.emit(&"kapi_acildi", &"")
	if _aciliyor:
		_acik_pay = minf(1.0, _acik_pay + dt / KANAT)
	_kapaniyor = acildi and not oyun.lider.visible
	if _kapaniyor:
		oyun.ses.cal(&"kapi_kapan", x)
		oyun.ses.ortam("")


## Kanatlar kavuşur; yalnız yuvarlak cam yanık kalır.
func _kapat(dt: float) -> void:
	_acik_pay = maxf(0.0, _acik_pay - dt / KANAT)
	if _acik_pay <= 0.0:
		_kapaniyor = false
		_kapandi = 0.0
		oyun.sarsinti = 0.25
		oyun.toz(oyun.B.son_kapi_x)


# --- Her an ---

func _physics_process(dt: float) -> void:
	if oyun.vitrin or oyun.bitti:
		return
	if _kapi_t >= 0.0:
		_kapi_isle(dt)
		return
	if _sabah >= 0.0:
		_yayin_isle(dt)
		return
	_soz -= dt
	if _soz <= 0.0 and not oyun.varis:
		_soz = 0.4
		_soyle()


## Eşyanın önünde bir kez, tek cümle. Kaçırılırsa oyun yine ilerler.
func _soyle() -> void:
	var e := oyun.ece
	var x := oyun.lider.position.x
	if oyun.gece or secilen != &"" or oyun.gecen < e.son_soz + 4.0:
		return
	if panolar[0].takili and absf(x - panolar[0].position.x) < 170.0 and _de(&"makara", oyun.lider):
		return
	if panolar[1].takili and absf(x - panolar[1].position.x) < 190.0 and _de(&"hucre", oyun.yoldasi(&"leyla")):
		return
	if panolar[-1].takili and absf(x - panolar[-1].position.x) < 190.0 and _de(&"dolap", oyun.yoldasi(&"leyla")):
		return
	if oyun.denek_gelis > 0 and absf(x - oyun.B.kulube_x) < 170.0 and _de(&"kulube", oyun.yoldasi(&"selim")):
		return
	if not secim_acik():
		return
	if not e.soylenen.has(&"guc"):                          # seçim sabahı evde; dolabı görmüşse nerede olursa olsun
		if e.soylenen.has(&"dolap") or absf(x) < 420.0 and oyun.t > 2.0:
			_de(&"guc", oyun.yoldasi(&"kemal"))
	elif absf(x - oyun.B.yayin_x) < 60.0:
		_de(&"yayin", null)
	elif absf(x - oyun.B.son_kapi_x) < 200.0:
		_de(&"kapida", oyun.yoldasi(&"selim"))


## Söz şimdi söylendiyse true: bir seferde tek söz, ikincisi birincinin balonunu silmesin.
func _de(ad: StringName, kim: Node2D) -> bool:
	if oyun.ece.soylenen.has(ad):
		return false
	oyun.ece.soyle(ad, kim)
	return oyun.ece.soylenen.has(ad)


func _process(dt: float) -> void:
	_lambalari_isle(dt)
	if _nabiz >= 0.0:
		_nabiz += dt
		if _nabiz > 1.5:
			_nabiz = -1.0
	var acik := secim_acik() and secilen == &""
	var titre := 0.75 + 0.25 * sin(oyun.gecen * 2.4)
	var d := 0.0
	var k := 0.0
	if acik:
		d = 0.0 if kapi.dolu + kapi.yolda > 0 else 0.45 * titre + 0.55 * _dolan(yayin)
		k = 0.0 if yayin.dolu + yayin.yolda > 0 else 0.45 * titre + 0.55 * _dolan(kapi)
	if secilen == &"yayin":
		d = 0.55 + 0.35 * maxf(0.0, 1.0 - _nabiz) * float(_nabiz >= 0.0)
	oyun.manzara.lamba_gucu(_direk_isik, d)
	if _kapi_t >= 0.0:
		k = maxf(1.35 * _acik_pay, 0.62)
	oyun.manzara.lamba_gucu(_kapi_isik, k)
	_kapi.frame = clampi(ceili(_acik_pay * 5.0), 0, 5)
	_kapi.material = _parlak if _kapi.frame > 0 else null
	_kapi_cam.visible = _kapi.frame == 0
	_kapi_cam.frame = int(k > 0.0)
	_kapi_cam.material = _parlak if k > 0.0 else null
	_kapi_cam.modulate = Color(1, 1, 1).darkened(0.45 * (1.0 - clampf(k * 1.4, 0.0, 1.0))) if _kapi_t < 0.0 else Color.WHITE
	_kapi_yer.visible = k > 0.02
	_kapi_yer.modulate.a = lerpf(0.3 * k, 1.0, _acik_pay)
	_isiklar.queue_redraw()


func _dolan(o: Odeme) -> float:
	return float(o.dolu + o.yolda) / o.bedel


func _ciz() -> void:
	var n := takilan()
	var acik := secim_acik() and secilen == &""
	var d_acik := acik and kapi.dolu + kapi.yolda == 0 or secilen == &"yayin"
	var k_acik := acik and yayin.dolu + yayin.yolda == 0 or secilen == &"kapi"
	var x := oyun.B.yayin_x
	for v: Array in [[Vector2(x, -21), d_acik], [Vector2(oyun.B.son_kapi_x, -101), k_acik]]:
		for i in panolar.size():                            # her pano iki yerde birer ışık yakar
			var yer: Vector2 = v[0] + Vector2(11.0 * (i - (panolar.size() - 1) * 0.5), 0)
			var renk := Color("2a2e2c")
			if i < n:
				renk = Color("ffd98a") if v[1] or not secim_acik() else Color("6b5836")
			_isiklar.draw_rect(Rect2(yer - Vector2(3, 3), Vector2(6, 6)), Color("151817"))
			_isiklar.draw_rect(Rect2(yer - Vector2(2, 2), Vector2(4, 4)), renk)
	_direk_ciz(x)
	if oyun.sonlar.has(&"yayin"):                           # görülen sonun yerinde küçük bir ışık kalır
		_isiklar.draw_rect(Rect2(x - 1, -41, 3, 3), Color("ffe9a0"))
	if oyun.sonlar.has(&"kapi"):
		_isiklar.draw_rect(Rect2(oyun.B.son_kapi_x + 74, -52, 3, 3), Color("ffe9a0"))
	if _nabiz >= 0.0:                                       # sesin halkası: direkten salona
		var guc := 1.0 - _nabiz / 1.5
		_halka(x, 16.0 + NABIZ_HIZ * _nabiz, SOGUK, guc)
		_halka(x, NABIZ_HIZ * _nabiz - 40.0, SOGUK, guc * 0.45)
	if _sabah >= 0.0 and _sabah < 4.0:                      # tedavi: daha ağır, daha sıcak, geçtiği yer aydınlanır
		_halka(x, _sabah * SABAH_HIZ, Color("ffe9b8"), 1.0 - _sabah / 4.0)


func _halka(x: float, r: float, renk: Color, guc: float) -> void:
	if r > 2.0:
		_isiklar.draw_arc(Vector2(x, -170), r, 0.0, TAU, 72, Color(renk, 0.10 * guc), 14.0)
		_isiklar.draw_arc(Vector2(x, -170), r, 0.0, TAU, 72, Color(renk, 0.5 * guc), 2.0)


## Direğin ışığı aşağıdan yukarı tırmanır: öderken hurdayla, son gecede geçen süreyle. Tepeye varınca sabahtır.
func _direk_ciz(x: float) -> void:
	var pay := _dolan(yayin)
	if secilen == &"yayin":
		pay = 1.0 if _sabah >= 0.0 else clampf(oyun.t / oyun.B.son_gece_suresi, 0.0, 1.0) if oyun.gece else 0.0
	var tam := pay * BASAMAK
	var var_mi := secilen == &"yayin" or pay > 0.0
	if not var_mi:
		return
	var tepe := -58.0 - 28.0 * tam
	_isiklar.draw_rect(Rect2(x - 1, tepe, 2, -44.0 - tepe), Color(SOGUK, 0.42))        # gövdede yükselen ışık
	for i in BASAMAK + 1:
		var y := -58.0 - 28.0 * i
		if i <= int(tam):
			_isiklar.draw_rect(Rect2(x - 11, y - 1, 22, 2), SOGUK)
			_isiklar.draw_rect(Rect2(x - 7, y - 2, 14, 4), Color(SOGUK, 0.35))
	var uc := 0.55 + 0.45 * sin(oyun.gecen * 7.0)
	_isiklar.draw_rect(Rect2(x - 3, tepe - 3, 6, 6), Color(SOGUK, uc))
	if _sabah >= 0.0:
		for r in 3:                                         # tepede: yayın dışarı çıkıyor
			var q := fmod(_sabah * 0.7 + r / 3.0, 1.0)
			_isiklar.draw_arc(Vector2(x, -286), 10.0 + 70.0 * q, 0.15 * PI, 0.85 * PI, 24, Color(SOGUK, 0.5 * (1.0 - q)), 2.0)


# --- Kayıt ---

func kayit() -> Dictionary:
	return {pano = panolar.map(func(p: Pano) -> Array: return [p.takili, p.kalan]), gun = takilan_gun, secilen = String(secilen)}


func kayittan(d: Dictionary) -> void:
	var l: Array = d.get("pano", [])
	for i in mini(l.size(), panolar.size()):
		panolar[i].takili = l[i][0]
		panolar[i].kalan = l[i][1]
	takilan_gun = int(d.get("gun", 0))
	secilen = StringName(d.get("secilen", ""))
	if secilen == &"kapi":
		secilen = &""
	for p in panolar:
		p.tazele()
