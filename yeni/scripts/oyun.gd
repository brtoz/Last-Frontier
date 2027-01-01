class_name Oyun
extends Node2D
## Dünya ve kurallar: gün akışı, kimin ne yapabileceği, zombiler, hurda, kayıt durumu.
## Kişiler, zombiler ve yapılar kendi işini kendi görür; burada yalnız ortak sorular ve olaylar durur.

## Ne olduysa: sürücü, testler ve ses bunu dinler. (ad, ayrıntı)
signal olay(ad: StringName, ne: StringName)
signal konus(soz: String, kim: Node2D, telsiz: bool)
signal sabah_oldu
signal kaybedildi
## Kontak ödendi: `giris` hazır, kaydedilebilir.
signal yola_cikti
## Bölge bitti: `yol` araçla çıkıldı, `yayin` ve `kapi` oyunun iki sonu.
signal kapandi(ne: StringName)
## Son gecenin süresi doldu: son görülmüş sayılır, kapanış sahnesi sürerken kapatılan oyun geceyi yeniden oynatmaz.
signal kazanildi(ne: StringName)
## Geri dönülmez bir an başladı: kaydedilsin.
signal kaydet

const A: Ayar = preload("res://data/ayar.tres")

## Bölgenin haritası, bedelleri ve geceleri. Sahneye eklenmeden önce değiştirilebilir.
var B: Bolge = preload("res://data/bolge1.tres")
## Yuvanın ve çıkış yolunun yanı: 1 doğu, -1 batı. Yerleşim, takım ve araba buna göre dizilir.
var yy := 1

var zar := RandomNumberGenerator.new()
var girdi: Girdi
## Açılış ekranının arkasında duran sahne: gece, kimse kımıldamaz.
var vitrin := false
## Kapanış sahnesi: bölgeden çıkanların (`giris`) yol kenarındaki molası. Yalnız vitrinde.
var mola := {}

var gun := 1
var t := 0.0
var gece := false
## Oyun başından beri geçen süre.
var gecen := 0.0
var yuva_yok := false
## Yola çıkınca dolar: sonraki bölgeye kimler ve ne kadar hurda gidiyor.
var giris := {}
## Önceki bölgeden gelenlerin geceleri büyüten sayısı (`Bolge.gelen_ek`): herkes ya da yalnız silahlılar.
var gelen_sayi := 0
## Önceki bölgeden gelen giriş durumu (1. bölgede boş); bölge boyunca değişmez. Karargâh yıkılınca bölge bununla yeniden başlar.
var geldi := {}
## Varıştan sonraki dönüş anının tam kaydı: 1. bölgede 4. günün sabahı (`Bolge.donus_gunu`), 5. bölgede son ödemenin hemen öncesi. Yoksa boş.
## Ne zaman kullanılacağını `kayip_durumu` söyler.
var donus := {}
## Araç bölgeye giriyor: oyuncu izler, ilk dokunuş kısaltır.
var varis := false
## Bölgelerde bulunup bizimle gelenler ve onların öğrettiği yapılar.
var yoldaslar: Array[Yoldas] = []
var ogrenilen: Array[StringName] = []
## Gidiş ya da yıkılış oynuyor: oyuncu karışamaz, ödeme kapalı.
var kapanista := false
var bitti := false
var sarsinti := 0.0

var manzara := Manzara.new()
var ses := Ses.new()
var yasam := Yasam.new()
var lider := Lider.new()
var ece := Ece.new()
var kamera := Camera2D.new()
var kisiler: Array[Kisi] = []
var zombiler: Array[Zombi] = []
var yapilar: Dictionary[StringName, Yapi] = {}
## Evin içindeki boru ağızları (yalnız yeri olan bölgede) ve bir geceliğine gelen komşular.
var borular: Array[Boru] = []
var komsular: Array[Komsu] = []
## Komşunun son tutulduğu gün ve o gece tuttuğu yan.
var komsu_gunu := 0
var komsu_yan := 1
var enkazlar: Array[Enkaz] = []
var sandiklar: Array[Sandik] = []
var hurdalar: Array[Hurda] = []
## Yere düşmüş çekiç ve silahlar.
var aletler: Array[Node2D] = []
var baskin := Baskin.new()
var arac := Arac.new()
## Yeri olmayan bölgede yoktur.
var projektor: Projektor
## Yalnız yer altında vardır (`Bolge.isik_en_cok`, `Bolge.pano`).
var jenerator: Jenerator
var tesis: Tesis
## Denek 0'ın şimdiye kadarki gelişi: her gelişinde daha dayanıklıdır.
var denek_gelis := 0
## Yayın gecesi sürüyor: şafak yoktur, süre dolunca kazanılır.
var son_gece := false
## Yayının sesiyle zombilerin durduğu kalan süre.
var donuk := 0.0
## Görülen sonlar; bir son gören, hangi gece kaybederse kaybetsin seçime döner.
var sonlar: Array[StringName] = []
## Baskında yanan eski ışıklar yuvanın ağzını aydınlatıyor.
var kapi_isigi := false

var _gezen := 0
var _dalga := 0
var _tan := INF
var _dalga_listesi: Array = []
var _sayac := 0.0
var _kamera_x := 0.0
## Kameranın lidere göre kayması; bakılan yöne yavaşça geçer.
var _bakis := 70.0
var _yuva: AnimatedSprite2D
## Yuvanın gözleri: gece yananlar ve baskında uyananlar.
var _goz: Sprite2D
var _goz_uyanik: Sprite2D
## Patlamadan sonra kameranın yuvada kaldığı süre.
var _patladi := 0.0
var _hava: Tween
var _ates: AnimatedSprite2D
var _alarm := -99.0
## Son gecenin ya da kapanışın kaydı: ortasında kapatılan oyun oranın başından açılır.
var _sabit := {}
## Son gecede ilk Denek 0 gitmeden ikincisi gelmez: bekleyenin yanı.
var _denek_bekler := 0
var _kapanis: Kapanis
## Bu gecenin ağır yanı: [gün, yuva yok mu, yan].
var _agir := [0, false, 0]
var _denekli := [0, false]
var _isaret := 0
## Yuvanın çevresindeki eski ışık direklerinin yanan kısmı.
var _direkler: Array[Sprite2D] = []
## Yıkılan yuvanın ardındaki kapı (`Bolge.gecit_cizim`) ve ışığı.
var _gecit: Sprite2D
var _gecit_isigi: Sprite2D


func _ready() -> void:
	if zar.seed == 0:
		zar.randomize()
	yy = B.yuva_yani
	manzara.yuva_x = B.yuva_x
	manzara.yuva_yani = yy
	manzara.ortam = B.ortam
	manzara.hava = B.hava
	manzara.hava_pus = B.hava_pus
	manzara.agir = _hava_tabani()
	manzara.yagisli = B.yagmur
	manzara.kapali = 1.0 if B.yagmur else 0.0
	add_child(manzara)
	add_child(ses)
	_susle()
	_yerleri_kur()
	lider.oyun = self
	lider.position.x = B.baslangic_x
	manzara.yer_alti = B.isik_en_cok > 0
	add_child(lider)
	manzara.lamba(lider, Vector2(0, -24), 46, Color("c9b48f"), 0.4)
	ece.oyun = self
	ece.position.x = B.baslangic_x + 90.0 * yy
	add_child(ece)
	add_child(kamera)
	yasam.oyun = self
	add_child(yasam)
	kamera.make_current()
	kamera_atla()
	for y: Yapi in yapilar.values():
		y.tazele()
	_isik_ver()
	if vitrin:
		lider.visible = false
		gece = true
		for n: Node in [lider, ece]:
			n.set_physics_process(false)
		ece.cizim.play(&"point")
		if mola.has("son"):
			_kapanis = Kapanis.new()
			_kapanis.kur(self)
			add_child(_kapanis)
		elif not mola.is_empty():
			_mola_kur()
		_isik_ver()


## Yeni bölgenin başlangıcı: ateşin başında bekleyenler, yolda hurda, kamplar; önceki bölgeden gelenler (`gelen`) varsa onlar da.
## Bekleyen 1. bölgede iki kişidir; sonra gelene göre değişir: yapı yapacak iki çift el ve toplam en az üç kişi hep bulunur.
func yeni(gelen := {}) -> void:
	geldi = gelen
	var yolcular: Array[StringName] = []
	yolcular.assign((geldi.get("yolcular", []) as Array).map(func(r: String) -> StringName: return StringName(r)))
	gelen_sayi = yolcular.size() if not B.gelen_silahli else yolcular.count(Kisi.SILAH)
	if yolcular.is_empty() and B.yalniz_pay > 0.0:
		gelen_sayi = -1
	for ad: String in geldi.get("gelenler", []):
		_yoldas_yap(StringName(ad), Yoldas.EVDE, B.baslangic_x)
	if B.yoldas != &"" and yoldasi(B.yoldas) == null:
		_yoldas_yap(B.yoldas, Yoldas.KAPALI, B.yoldas_x)
	ogrenilen.assign((geldi.get("ogrenilen", []) as Array).map(func(a: String) -> StringName: return StringName(a)))
	if B.varis_x != 0.0:
		_varis_basla(yolcular)
	else:
		for r in yolcular:
			_kisi_yap(B.baslangic_x - (30.0 + 18.0 * kisiler.size()) * yy, r)
	lider.canta = mini(int(geldi.get("canta", 0)), A.canta)
	gecen = geldi.get("gecen", 0.0)
	if jenerator != null:
		jenerator.isik = B.isik_ilk
	for x in B.yol_hurdasi:
		_yerde_hurda(x)
	var bekleyen := maxi(2 - yolcular.filter(func(r: StringName) -> bool: return r != Kisi.SILAH).size(), 3 - yolcular.size() if B.no > 1 else 0)
	for i in maxi(0, bekleyen):
		_kisi_yap((-60.0 - 30.0 * i) * yy, Kisi.BOS)
	for x in B.kamp:
		for i in B.kamp[x]:
			_kisi_yap(x, Kisi.BASIBOS).otur(x, i)
	_bekci_koy()


## Araç yoldan gelir ve bozulur; kamera ondadır.
func _varis_basla(yolcular: Array[StringName]) -> void:
	varis = true
	for f: Figur in [lider, ece]:
		f.visible = false
		f.set_physics_process(false)
	lider.yon = yy
	ece.bindi = true
	for y in yoldaslar:
		if y.hal == Yoldas.EVDE:
			y.bindi = true
			y.visible = false
	if B.varis_durak != 0.0:                               # gelen araç orada ilk enkaz olur
		enkazlar[0].visible = false
	arac.gel(yolcular)
	lider.position.x = arac.position.x


func _varis_isle() -> void:
	if arac.geliyor:
		if girdi != null and (girdi.yon != 0 or girdi.ode):
			arac.atla()
		lider.position.x = arac.position.x
		return
	varis = false
	enkazlar[0].visible = true
	lider.position.x = B.durak() + 34.0 * yy
	ece.position.x = B.durak() + 64.0 * yy
	ece.bindi = false
	for f: Figur in [lider, ece]:
		f.visible = true
		f.bak(yy)
		f.set_physics_process(true)
	for y in yoldaslar:
		if y.bindi:
			y.bindi = false
			y.visible = true
			y.position.x = B.durak() + 10.0 * yy
	arac.tazele()
	ses.cal(&"kapi", lider.position.x)
	muzik_baslat()
	ece.soyle(&"vardik", yoldasi(B.usta))
	olay.emit(&"vardi", &"")


# --- Kuruluş ---

func _yerleri_kur() -> void:
	for ad: StringName in B.yer:
		var y: Yapi = Boru.new() if ad.begins_with("KP") else Yapi.new()
		y.kur(self, ad)
		if y is Boru:
			borular.append(y)
		yapilar[ad] = y
		add_child(y)
	if yapilar.has(&"PR"):
		projektor = Projektor.new()
		projektor.kur(self, yapilar[&"PR"])
		add_child(projektor)
	_ates = AnimatedSprite2D.new()
	_ates.sprite_frames = Resim.efekt("campfire", 4, 6.0, true)
	_ates.offset.y = -18
	_ates.position = Vector2(B.ates_x, 2)
	_ates.z_index = -2
	_ates.play(&"o")
	add_child(_ates)
	manzara.lamba(_ates, Vector2(0, -12), 104, Color("f58a3c"), 1.25)
	var i := 0
	for x: float in B.enkaz:
		var e := Enkaz.new()
		e.kur(self, x, B.enkaz[x], B.enkaz_cizim[i % B.enkaz_cizim.size()])
		enkazlar.append(e)
		add_child(e)
		i += 1
	for x: float in B.sandik:
		var s := Sandik.new()
		s.kur(self, x, B.sandik[x])
		sandiklar.append(s)
		add_child(s)
	for x: float in B.kamp:
		_sus("dunya/kamp_cadir", x - 86.0, -5)
		_sus("dunya/sus_ates", x + 2.0, -4)
	if B.ray != "":
		var ray := _sus(B.ray, (B.yuva_x + B.arac_x) * 0.5 + 40.0 * -yy, -7)
		ray.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ray.region_enabled = true
		ray.region_rect = Rect2(0, 0, absf(B.arac_x - B.yuva_x) + 80.0, ray.texture.get_height())
		ray.position.y = 2.0 + ray.texture.get_height()
		_sus(B.ray + "_basi", B.arac_x - 118.0 * yy, -7).flip_h = yy > 0
	arac.kur(self)
	add_child(arac)
	if B.yuva_direk != "":
		for v: Array in [[-300.0, 1], [-190.0, 1], [150.0, -1], [230.0, -1]]:   # hepsi kapıya bakar
			_sus(B.yuva_direk, B.yuva_x + v[0] * yy, -6).flip_h = v[1] * yy < 0
			var d := _sus(B.yuva_direk + "_isik", B.yuva_x + v[0] * yy, -6)
			d.flip_h = v[1] * yy < 0
			d.visible = false
			manzara.isiksiz(d)
			_direkler.append(d)
	if B.yuva_cizim != "":
		_yuva_kur()
	baskin.kur(self)
	add_child(baskin)
	if B.isik_en_cok > 0:
		jenerator = Jenerator.new()
		jenerator.kur(self)
		add_child(jenerator)
	if not B.pano.is_empty():
		tesis = Tesis.new()
		tesis.kur(self)
		add_child(tesis)


func _yuva_kur() -> void:
	_yuva = AnimatedSprite2D.new()
	_yuva.sprite_frames = Resim.efekt("../" + B.yuva_cizim, 2, 0.8, true)
	_yuva.offset.y = -75
	_yuva.flip_h = yy < 0
	_yuva.position = Vector2(B.yuva_x, 2)
	_yuva.z_index = -5
	_yuva.play(&"o")
	add_child(_yuva)
	_goz = _sus(B.yuva_cizim + "_goz", B.yuva_x, -4)
	_goz.flip_h = yy < 0
	manzara.pencere(_goz)
	_goz_uyanik = _sus(B.yuva_cizim + "_uyan", B.yuva_x - 7.0 * yy, -4)
	_goz_uyanik.flip_h = yy < 0
	_goz_uyanik.hframes = 7
	manzara.isiksiz(_goz_uyanik)
	_goz_uyanik.visible = false


func _sus(yol: String, x: float, z: int) -> Sprite2D:
	var s := Resim.dur(yol)
	s.position = Vector2(roundf(x), 2)
	s.z_index = z
	add_child(s)
	return s


## Boş ormanın seyrek süsleri: aralarda yalnız ağaç, çalı, taş. Dizilişi her oyunda aynıdır.
func _susle() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var dolu: Array[float] = [B.arac_x, B.yuva_x, B.durak()]
	dolu.append_array(B.enkaz.keys())
	dolu.append_array(B.kamp.keys())
	dolu.append_array(B.sandik.keys())
	if not B.pano.is_empty():
		dolu.append_array(B.pano + ([B.kulube_x, B.son_kapi_x] as Array[float]))
	if B.yoldas != &"":
		dolu.append_array([B.yoldas_x, B.yoldas_durak])
	var x := B.harita.x - 200.0
	while x < B.harita.y + 200.0:
		x += r.randf_range(B.sus_ara.x, B.sus_ara.y)
		var uzak := dolu.all(func(d: float) -> bool: return absf(d - x) > 130.0)
		if absf(x) > 520.0 and uzak:
			_sus(B.susler[r.randi() % B.susler.size()], x, -7).flip_h = r.randf() < 0.5
	x = B.harita.x - 200.0
	var tur := 0
	var kume := 0                                           # ağaçlar ikili üçlü durur, aralarında açıklık kalır
	while x < B.harita.y + 200.0 and not B.agaclar.is_empty():
		kume = r.randi_range(1, 3) if kume == 0 else kume - 1
		x += r.randf_range(62, 104) if kume > 0 else r.randf_range(380, 640)
		if absf(x) > 540.0 and not (x > B.agacsiz.x and x < B.agacsiz.y) and dolu.all(func(d: float) -> bool: return absf(d - x) > 170.0):
			tur = (tur + r.randi_range(1, B.agaclar.size() - 1)) % B.agaclar.size()             # yan yana iki aynı ağaç durmaz
			var s := Resim.dur(B.agaclar[tur], 2)
			s.position = Vector2(roundf(x), 1)
			s.z_index = -8
			s.flip_h = r.randf() < 0.5
			s.modulate = Color(0.82, 0.8, 0.8)
			add_child(s)
	for i in 3:                                             # sık orman haritanın iki ucunu geniş ekranda da kapatır
		_sus(B.gecis, B.harita.x - 250.0 - 330.0 * i, 7 - i).flip_h = i % 2 == 1
		_sus(B.gecis, B.harita.y + 260.0 + 330.0 * i, 7 - i).flip_h = i % 2 == 1
	for i in 5:
		_sus(B.yer_sus, -256.0 + 128.0 * i, -9).position.y = 13


func _kisi_yap(x: float, r: StringName) -> Kisi:
	var k := Kisi.new()
	kisiler.append(k)
	k.dogur(self, x, r)
	add_child(k)
	return k


func _yoldas_yap(ad: StringName, hal: int, x: float) -> Yoldas:
	var y := Yoldas.new()
	yoldaslar.append(y)
	y.dogur(self, ad, hal, x)
	add_child(y)
	return y


func yoldasi(ad: StringName) -> Yoldas:
	for y in yoldaslar:
		if y.ad == ad:
			return y
	return null


## Aracı onaracak kişi daha kapısının ardında: araç ve arka avludaki enkaz da orada kilitli.
func usta_kapali() -> bool:
	var u := yoldasi(B.usta) if B.usta != &"" else null
	return u != null and u.hal == Yoldas.KAPALI


func zombi_yap(x: float, tur: StringName) -> Zombi:
	var z := Zombi.new()
	z.dogur(self, x, tur)
	zombiler.append(z)
	add_child(z)
	return z


func _bekci_koy() -> void:
	if yuva_yok:
		return
	for i in B.yuva_bekcisi:
		if zombiler.filter(func(z: Zombi) -> bool: return z.tur == &"bekci" and z.sira == i).is_empty() and absf(lider.position.x - B.yuva_x) > 500.0:
			zombi_yap(B.yuva_x + (30.0 * i - 60.0) * yy, &"bekci").sira = i


# --- Zaman ---

func gun_kalan() -> float:
	return 0.0 if gece else gunduz() - t


## Bugünün gündüzü: güneşinki bölgeden, yer altınınki jeneratörün yanan lambalarından.
func gunduz() -> float:
	return B.gun_uzunlugu(gun) if jenerator == null else B.isik_taban + B.isik_saniye * jenerator.isik


## Bu gece Denek 0 geliyor mu.
func denek_gecesi() -> bool:
	if _denekli[0] != gun:
		_denekli = [gun, _dalga_sec().any(func(q: Array) -> bool: return q[2] == &"denek")]
	return _denekli[1]


func _physics_process(dt: float) -> void:
	if vitrin or bitti:
		return
	gecen += dt
	if varis:
		_varis_isle()
		return
	_sayac += dt
	if _sayac > 0.25:
		_sayac = 0.0
		_dagit()
		for y: Yapi in yapilar.values():
			y.tazele()
		if not ece.soylenen.has(&"arac") and absf(lider.position.x - B.arac_x) < 170.0 and absf(_kamera_x - B.arac_x) < 200.0:
			ece.soyle(&"arac", lider)
		if yuva_yok and not baskin.surer() and _patladi < -4.0 and not ece.soylenen.has(&"yol"):
			ece.soyle(&"yol")                                # fitil yanarken kapatılmıştı
		if not ece.soylenen.has(&"direk") and yapilar.has(&"FI") and yapi_acik(yapilar[&"FI"]) and not gece and absf(lider.position.x) < 320.0:
			ece.soyle(&"direk")
	if arac.gidiyor:
		_gidis()
		return
	if tesis != null and kapanista:
		return
	t += dt
	donuk = maxf(0.0, donuk - dt)
	if gece:
		_gece_isle()
	else:
		_gunduz_isle()


func _gunduz_isle() -> void:
	var g := B.gezen(gun)
	if _gezen < g.size() and t >= float(g[_gezen][0]):
		var yan := int(g[_gezen][1]) if not yuva_yok else -yy
		_gezen += 1
		if zombiler.size() < A.zombi_en_cok:
			zombi_yap(yan * (900.0 if absf(lider.position.x - yan * 900.0) > 380.0 else 1400.0), &"gezen")
	if gun >= B.telsiz_gunu and t > 2.5 and not baskin.surer() and not ece.soylenen.has(&"telsiz"):
		ece.soyle(&"telsiz")
	_isaret_ver()
	if gun_kalan() < A.alaca:
		ses.muzik("")
		ses.ortam(B.gunduz_sesi if jenerator != null else "amb_wind" if not _yagiyor() else "amb_rain", -12.0 if not _yagiyor() else -10.0)
	elif _yagiyor():                                        # yağmur her yerde aynı duyulur
		ses.ortam("amb_rain", -10.0)
	else:                                                   # yuvanın çevresinde kuş susar, rüzgâr kalır
		ses.ortam("amb_wind" if manzara.kasvet > (0.25 if ses.ortam_ad() == "amb_wind" else 0.5) else _gunduz_sesi(), -10.0)
	if t >= gunduz() and (tesis == null or not tesis.odeniyor()):   # başlanmış son ödeme bitmeden gece çökmez
		_gece_basla()


## Bu gece hangi yan ağır (`Bolge.agir_yan`).
func agir_yan() -> int:
	if _agir[0] != gun or _agir[1] != yuva_yok:
		_agir = [gun, yuva_yok, B.agir_yan(_dalga_sec())]
	return _agir[2]


## Projektör yeri olan bölgede akşam, ağır yandan üç ağır adım duyulur; kuşlar da o yandan kalkar (`Yasam`), Kemal oraya döner (`Yoldas`).
func isaret_vakti() -> bool:
	return projektor != null and not gece and not yuva_yok and gun_kalan() < A.isaret_ani


## Karanlıktan yaklaşan ya da içeri giren en yakın İri'nin ya da Denek 0'ın yanı; yoksa ya da ışık o yandaysa 0. Ekranda olması gerekmez:
## projektörün başında bekleyen de duvar vurulmadan önce haber alır.
func iri_yani() -> int:
	var yan := 0
	var en := A.iri_haber
	for z in zombiler if gece else []:
		if z.buyuk() and not z.kaciyor and absf(z.position.x) < en:
			en = absf(z.position.x)
			yan = z.yan
	return 0 if projektor != null and projektor.kurulu() and projektor.yan == yan else yan


func _isaret_ver() -> void:
	if not isaret_vakti():
		_isaret = 0
	elif _isaret < A.isaret_sayisi and gun_kalan() < A.isaret_ani - 1.1 * _isaret:
		_isaret += 1
		ses.cal(&"agir_adim", lider.position.x + agir_yan() * 330.0, 0.95)


## Orası şimdi aydınlık mı: zombi yavaşlar, İri normal hasar alır.
func isikta(x: float) -> bool:
	if kapi_isigi and absf(B.yuva_x - x) < B.kapi_isigi:
		return true
	return projektor != null and projektor.aydinlatir(x)


func _yagiyor() -> bool:
	return B.yagmur and not yuva_yok


func _gunduz_sesi() -> String:
	return "amb_rain" if _yagiyor() else B.gunduz_sesi


func _gece_sesi() -> String:
	return "amb_rain" if _yagiyor() else B.gece_sesi


func _gece_basla() -> void:
	gece = true
	t = 0.0
	_dalga = 0
	_tan = INF
	if tesis != null and lider.odeme_hedefi() in [tesis.yayin, tesis.kapi]:   # parası yetmeyenin yarım ödemesi geceye sarkmaz
		lider.hedef_birak()
	son_gece = tesis != null and tesis.secilen == &"yayin"
	_denek_bekler = 0
	_dalga_listesi = _dalga_sec()
	if arac.erken_yer():
		arac.indir()
	for z in zombiler:
		if z.tur == &"gezen":
			z.kac()
	for h: Hurda in hurdalar.duplicate():
		if h.gun < gun and not h.ucuyor():
			hurdalar.erase(h)
			h.queue_free()
	ses.cal(&"nightfall", lider.position.x)
	_gece_muzigi()
	ses.ortam(_gece_sesi(), -10.0)
	komsu_yan = komsu_yani()
	for b in borular:
		b.gece_kur()
	if son_gece:
		_sabit = durum()
		kaydet.emit()
	olay.emit(&"gece", &"")


func _gece_muzigi() -> void:
	if son_gece:
		ses.muzik("music_final", -11.0)
	else:
		ses.muzik("music_night", -13.0)


## İlk gece savunmasız yerleşime tek zombi gelir. Gündüz yuvanın ağzında ölenler o yanın dalgasından düşer.
func _dalga_sec() -> Array:
	if son_gece:
		return B.son_gece(gun, gelen_sayi)
	var d := B.dalga(gun, not yuva_yok, arac.kapida(), gelen_sayi)
	var savunma := rol_var(Kisi.SILAH) or dis_duvar(1) != null or dis_duvar(-1) != null
	if gun == 1 and not savunma:
		return d.slice(0, 1)
	var dus := baskin.olen
	while dus > 0 and d.any(func(q: Array) -> bool: return q[1] == yy):
		d.remove_at(d.find_custom(func(q: Array) -> bool: return q[1] == yy))
		dus -= 1
	return d


## Bu gece vakti gelenler; ekran kalabalıksa bir kısmı daha bekliyordur.
func _gelmis_dalga() -> int:
	return _dalga_listesi.filter(func(q: Array) -> bool: return float(q[0]) < t).size()


func _gece_isle() -> void:
	while _dalga < _dalga_listesi.size() and t >= float(_dalga_listesi[_dalga][0]) and zombiler.size() < A.zombi_en_cok:
		var yan := int(_dalga_listesi[_dalga][1])
		var x := maxf(A.dogus, lider.position.x * yan + A.liderden_uzak)
		if yan == yy and (B.yuva_x - lider.position.x) * yy < 1000.0:    # lider yuvanın yanındaysa ağzından çıkarlar
			x = absf(B.yuva_x)
		if _dalga_listesi[_dalga][2] == &"denek":
			_denek_bekler = yan
			_dalga += 1
			continue
		zombi_yap(yan * x, _dalga_listesi[_dalga][2])
		ses.cal(&"hisirti", lider.position.x + yan * 380.0, zar.randf_range(0.85, 1.1))
		_dalga += 1
	if _denek_bekler != 0 and not zombiler.any(func(z: Zombi) -> bool: return z.tur == &"denek"):
		_denek_gelir(_denek_bekler)
		_denek_bekler = 0
	if tesis != null:
		if gun == 1 and denek_gelis == 0 and t - get_physics_process_delta_time() < 40.0 and t >= 40.0:   # henüz görünmez, yalnız duyulur
			ses.cal(&"denek", lider.position.x + agir_yan() * 420.0, 0.8)
		if son_gece:
			_son_gece_isle()
			return
	var gelen := zombiler.any(func(z: Zombi) -> bool: return z.gececi() and not z.kaciyor)
	if gelen or _dalga < _dalga_listesi.size() or borular.any(func(b: Boru) -> bool: return b.bekler()):
		_tan = INF
	elif is_inf(_tan):
		_tan = maxf(A.gece_en_az, t + A.erken_tan)
	if t >= minf(_tan, B.gece_uzunlugu(gun)):
		_sabah()


## Işığın bittiği yerden, ağır ağır. Kaçıncı gelişiyse o kadar dayanır.
func _denek_gelir(yan: int) -> void:
	var z := zombi_yap(yan * maxf(A.dogus, lider.position.x * yan + A.liderden_uzak), &"denek")
	z.can = B.denek_can[mini(denek_gelis, B.denek_can.size() - 1)]
	z.tam = z.can
	z.boyla(denek_gelis)
	denek_gelis += 1
	ses.cal(&"denek", lider.position.x + yan * 380.0, 0.9)
	olay.emit(&"denek", &"geldi")


## Yayın gecesi: ne erken biter ne şafağı vardır.
func _son_gece_isle() -> void:
	for n in B.nabiz:
		if t >= n and t - get_physics_process_delta_time() < n:
			tesis.nabiz()
	if t >= B.son_gece_suresi and not kapanista:
		kapanista = true
		lider.hedef_birak()
		if girdi != null:
			girdi.acik = false
		kazanildi.emit(&"yayin")
		tesis.yayin_bitti()


func _sabah() -> void:
	gece = false
	t = 0.0
	gun += 1
	_gezen = 0
	for z in zombiler:
		if z.gececi():
			z.kac()
	for b in borular:
		b.sus()
	var k := yapilar[&"K"]
	k.can = mini(k.can + A.karargah_sabah, k.en_cok_can())
	dusur(24.0, A.sabah_geliri[k.seviye], 0.5, -40.0)
	var yerler := B.gunluk_yerler.duplicate()
	for i in A.gunluk_hurda:
		_yerde_hurda(yerler.pop_at(zar.randi() % yerler.size()))
	var iyi := kisiler.filter(func(q: Kisi) -> bool: return q.yarali)
	for q: Kisi in iyi:
		q.kalk()
	if not iyi.is_empty():
		ses.cal(&"iyilesti", iyi[0].position.x)
	var bulunan := yoldasi(B.yoldas)
	if bulunan != null and B.yoldas_gunu > 0 and gun >= B.yoldas_gunu:            # hiç gidilmediyse kendisi gelir
		bulunan.cik()
	_yeni_gelen()
	_bekci_koy()
	baskin.sabah()
	if jenerator != null:
		jenerator.sabah()
	if tesis != null:
		tesis.sabah()
	ses.cal(&"dawn", lider.position.x)
	ses.muzik("music_day", -11.0)
	ses.ortam(_gunduz_sesi(), -10.0)
	olay.emit(&"sabah", &"")
	_sabahi_al()
	sabah_oldu.emit()


## Yerleşim boşaldıysa bir kişi kendiliğinden gelir; nüfus azsa kamplardan birine bir başıboş oturur.
func _yeni_gelen() -> void:
	if koylu_sayisi() == 0:
		_kisi_yap(B.gelen_x, Kisi.BOS)
	if gun >= 3 and koylu_sayisi() < A.nufus_az and kampta(B.kapi_dibi) < 2:  # kamptakilerden biri kapının dışına gelir, yine bir hurda ister
		for k in kisiler:
			if k.rol == Kisi.BASIBOS and k.oturuyor and k.kamp != B.kapi_dibi:
				k.kamp_sira = bos_sira(B.kapi_dibi)
				k.kamp = B.kapi_dibi
				k.oturuyor = false
				break
	var kampta_kimse := kisiler.any(func(k: Kisi) -> bool: return k.rol == Kisi.BASIBOS)
	var kilit := not kampta_kimse and not rol_var(Kisi.CEKIC) and not rol_var(Kisi.BOS)   # herkes silahlı: iş yapacak biri gelsin
	if kisiler.size() >= A.nufus_en_cok and not kilit:
		return
	if koylu_sayisi() < A.nufus_hedef or not kampta_kimse:
		var kamplar := B.kamp.keys()
		var x: float = kamplar[gun % 2]
		var n := kampta(x)
		if n < A.kamp_en_cok:
			_kisi_yap(x, Kisi.BASIBOS).otur(x, bos_sira(x))


func saat() -> float:
	if _kapanis != null:
		return _kapanis.saat
	if not mola.is_empty():
		return 19.7
	if vitrin or gece:
		return 1.0
	var kalan := gun_kalan()
	if jenerator != null:                                   # güneş yok: ışığı `_yer_isigi` verir
		return 13.0
	if kalan < A.alaca:
		return lerpf(20.6, 16.8, kalan / A.alaca)
	if gun == 1:
		return lerpf(7.0, 16.8, t / (B.gun_uzunlugu(1) - A.alaca))
	if t < 6.0:
		return lerpf(5.4, 7.4, t / 6.0)
	return lerpf(7.4, 16.8, (t - 6.0) / (B.gun_uzunlugu(gun) - A.alaca - 6.0))


## Yer altında gün: sabah lambalarla açılır, akşam ateş ve fenerler öne geçer, son lamba sönünce gecedir.
func _yer_isigi() -> void:
	var kalan := gun_kalan()
	var k := 1.0
	manzara.yer_los = 0.0
	if _kapanis != null:
		k = 0.0
	elif not gece and not vitrin:
		k = 1.0 - clampf((kalan - 0.4) / 2.6, 0.0, 1.0)
		if gun > 1 and not varis:
			k = maxf(k, 1.0 - t / 2.4)
		if not kapanista:
			manzara.yer_los = 0.8 * smoothstep(26.0, 14.0, kalan)
	elif tesis != null:
		k = tesis.gece_payi()
	manzara.yer_koyu = k


func _isik_ver() -> void:
	if manzara.yer_alti:
		_yer_isigi()
	manzara.saat_ver(saat())


# --- Kamera ---

func kamera_atla() -> void:
	_bakis = 70.0 * lider.yon
	_kamera_x = lider.position.x + _bakis
	_kamera_koy(0.0)


func _kamera_koy(sars: float) -> void:
	var h := get_viewport_rect().size.y
	var l := lider.position.x                               # lidere göre tam piksel: yürürken çizim titremez
	kamera.position = Vector2(roundf(l) + roundf(_kamera_x + sars - l), roundf(66.0 - h * 0.5))


func _process(dt: float) -> void:
	_isik_ver()
	if vitrin:
		_kamera_koy(0.0)
		return
	if not kapanista or arac.gidiyor or tesis != null and tesis.secilen == &"kapi":
		if girdi == null or not girdi.ode:                  # öderken durur; koşarken biraz daha ileri bakar
			var ileri := (96.0 if girdi != null and girdi.kos else 70.0) * lider.yon
			if _yuvaya_bak():                               # yanan fitil ve patlama kaçarken de görünür
				ileri = clampf(B.yuva_x - 40.0 * yy - lider.position.x, -210.0, 210.0)
			_bakis = lerpf(_bakis, ileri, 1.0 - exp(-dt * 2.6))
		var uzak := lider.position.x + _bakis - _kamera_x
		_kamera_x += uzak * (1.0 - exp(-dt * (9.0 if absf(uzak) < 160.0 else 3.0)))
	elif tesis != null:                                     # yayından sonra: diz çökene bakar
		_kamera_x = lerpf(_kamera_x, tesis.bakis(), 1.0 - exp(-dt * 2.0))
	sarsinti = maxf(0.0, sarsinti - dt)
	_patladi -= dt
	_kamera_koy(sin(sarsinti * 80.0) * minf(4.0, 1.5 + sarsinti * 6.0) if sarsinti > 0.0 else 0.0)


## Fitil yanarken ve patlamadan sonraki kısa sürede, lider yakınsa kamera yuvaya döner.
func _yuvaya_bak() -> bool:
	return (baskin.evre == Baskin.FITIL or _patladi > 0.0) and absf(lider.position.x - B.yuva_x) < 700.0


# --- Ortak sorular ---

func gorunur_mu(x: float) -> bool:
	return absf(x - kamera.position.x) < get_viewport_rect().size.x * 0.5 - 12.0


func seviye(ad: StringName) -> int:
	return yapilar[ad].seviye if yapilar.has(ad) else 0


## Ayakta olan biri var mı; revirde yatan sayılmaz.
func rol_var(r: StringName) -> bool:
	return saglam_sayisi(r) > 0


func saglam_sayisi(r: StringName) -> int:
	var n := 0                                              # her karede sorulur: süzgeç yerine düz döngü
	for k in kisiler:
		if k.rol == r and not k.yarali:
			n += 1
	return n


## Revirdeki boş yatak; revir yoksa ya da doluysa -1.
func bos_yatak() -> int:
	if seviye(&"RE") > 0:
		for i in A.yatak:
			if not kisiler.any(func(k: Kisi) -> bool: return k.yarali and k.yatak == i):
				return i
	return -1


func rol_sayisi(r: StringName) -> int:
	var n := 0
	for k in kisiler:
		if k.rol == r:
			n += 1
	return n


func koylu_sayisi() -> int:
	return kisiler.size() - rol_sayisi(Kisi.BASIBOS)


## Aynı roldekiler (silahlıda aynı yandakiler) arasındaki sırası; yan yana durma yerini verir.
func rol_sirasi(kim: Kisi) -> int:
	var i := 0
	for k in kisiler:
		if k == kim:
			return i
		if k.rol == kim.rol and not k.yarali and (k.rol != Kisi.SILAH or k.yan == kim.yan):
			i += 1
	return i


## Yeni silahlı az tutulan yana geçer; eşitse yuvanın yanına.
func bos_yan(kim: Kisi) -> int:
	if yuva_yok:
		return -yy
	var d := 0
	for k in kisiler:
		if k != kim and k.rol == Kisi.SILAH:
			d += k.yan
	return yy if d * yy <= 0 else -yy


## Komşu parasını aldı: üçü sırayla kapıdan çıkar; dönmekte olan varsa o da geri gelir.
func komsu_gel() -> void:
	komsu_gunu = gun
	komsu_yan = komsu_yani()
	for i in A.komsu_kisi - komsular.filter(func(k: Komsu) -> bool: return not k.yarali).size():
		var k := Komsu.new()
		komsular.append(k)
		k.dogur(self, B.yoldas_x + 22.0 * i * signf(B.yoldas_x))
		add_child(k)
	ses.cal(&"rescue", B.yoldas_x)
	olay.emit(&"komsu", &"")


## Projektörün bakmadığı yan; projektör yoksa silahlımızın az olduğu yan. Yuva yokken tehlike tek yandandır.
func komsu_yani() -> int:
	if yuva_yok:
		return -yy
	if projektor != null and projektor.kurulu():
		return -projektor.yan
	var fark := 0
	for k in kisiler:
		if k.rol == Kisi.SILAH and not k.yarali:
			fark += k.yan
	return -signi(fark) if fark != 0 else -yy


## Yapı şimdi ödenebilir mi (zincir kuralı).
func yapi_acik(y: Yapi) -> bool:
	var cekic := rol_var(Kisi.CEKIC)
	match y.kimlik:
		&"K":
			if y.seviye == 0:
				return true
			return y.seviye == 1 and cekic and seviye(&"CT") > 0 and seviye(&"ST") > 0 and seviye(&"DE") + seviye(&"DW") > 0
		&"CT", &"ST":
			if y.seviye > 0:
				var bekleyen := aletler.filter(alinir).size() + yapilar[&"CT"].raf + yapilar[&"ST"].raf
				if y.kimlik == &"CT" and rol_sayisi(Kisi.CEKIC) + y.raf >= A.cekicli_en_cok:
					return false
				if y.kimlik == &"ST" and rol_sayisi(Kisi.CEKIC) + yapilar[&"CT"].raf == 0:
					bekleyen += B.el_ayir
				return y.raf < 3 and rol_sayisi(Kisi.BOS) > bekleyen
			return seviye(&"K") >= 1
		&"RE", &"PR": return y.seviye == 0 and ogrenilen.has(y.kimlik) and seviye(&"K") >= 1 and cekic
		&"DE", &"DW":
			if y.seviye > 0:
				return y.seviye == 1 and seviye(&"K") >= 2 and cekic
			return seviye(&"CT" if y.kimlik == &"DE" else &"ST") > 0 and cekic
		&"FI":
			if y.seviye > 0:
				return baskin.hazir() if y.seviye >= B.fici_sayisi() else gun >= B.fici2_gunu and cekic and not yuva_yok
			return not yuva_yok and seviye(&"K") >= 2 and cekic
		&"KP1", &"KP2": return y.seviye == 0 and gun >= 2 and not yuva_yok and seviye(&"K") >= 1 and cekic
		&"XE": return y.seviye == 0 and seviye(&"AE1") > 0 and seviye(&"AE2") > 0 and cekic
		&"XW": return y.seviye == 0 and seviye(&"AW1") > 0 and seviye(&"AW2") > 0 and cekic
	return y.seviye == 0 and seviye(&"K") >= 2 and cekic


func odemeler() -> Array[Odeme]:
	var l: Array[Odeme] = []
	for y: Yapi in yapilar.values():
		l.append(y.odeme)
	for e in enkazlar:
		l.append(e.odeme)
	if baskin.odeme != null:
		l.append(baskin.odeme)
	l.append(arac.odeme)
	for y in yoldaslar:
		if y.odeme != null:
			l.append(y.odeme)
	if projektor != null:
		l.append(projektor.odeme)
	if jenerator != null:
		l.append(jenerator.odeme)
	if tesis != null:
		l.append(tesis.yayin)
		l.append(tesis.kapi)
		for p in tesis.panolar:
			l.append(p.odeme)
	var yolcu := arac.yolcu_alir()
	for k in kisiler:
		if k.rol == Kisi.BASIBOS or yolcu:
			l.append(k.odeme)
	return l


## Kişinin yapabileceği en yakın iş; yuva yanının duvarı önce gelir. Bir işe en çok `ayni_iste` kişi.
func is_bul(kim: Kisi) -> IsYeri:
	var iyi: IsYeri = null
	var en := INF
	var adaylar: Array[IsYeri] = []
	adaylar.assign(yapilar.values())
	if not gece and kim.rol == Kisi.CEKIC:
		for e in enkazlar:
			if gun_kalan() > A.alaca + absf(e.position.x - kim.position.x) / A.koylu_hiz + 8.0:
				adaylar.append(e)
		if arac.yetisir(kim):
			adaylar.append(arac)
		if tesis != null and tesis.isi() != null and yoldasi(B.usta) == null and gun_kalan() > A.alaca + absf(tesis.isi().position.x - kim.position.x) / A.koylu_hiz + 8.0:
			adaylar.append(tesis.isi())                       # ustası gelmemişse çekiçli takar
	for y in adaylar:
		if not y.is_var() or (kim.rol != Kisi.CEKIC and not y.elle_olur()):
			continue
		var kac := 0
		for k in kisiler:
			if k != kim and k.isim == y:
				kac += 1
		if kac >= A.ayni_iste:
			continue
		var m := absf(y.position.x - kim.position.x)
		if y == kim.isim:
			m -= 5000.0
		elif y.kimlik == &"DE" and y.kalan > 0.0:                 # yuva yanı
			m -= 2000.0
		if m < en:
			en = m
			iyi = y
	return iyi


func is_sirasi(kim: Kisi) -> int:
	for k in kisiler:
		if k == kim:
			return 0
		if k.isim == kim.isim:
			return 1
	return 0


## Yerdeki alete şimdi gidilebilir mi: başında zombi yoksa; tüfekse geriye yapı yapacak el de kalıyorsa.
func alinir(a: Node2D) -> bool:
	if a.get_meta(&"alet") == Kisi.SILAH and rol_sayisi(Kisi.CEKIC) == 0 and rol_sayisi(Kisi.BOS) <= B.el_ayir:
		return false
	return zombi_yakin(a.position.x, 200.0) == null


## Boş duran kişinin gidip alacağı alet: yerde ya da tezgâhta. Her alete bir kişi gider.
func alet_bul(kim: Kisi) -> Node2D:
	var i := rol_sirasi(kim)
	var l: Array[Node2D] = []
	l.append_array(aletler.filter(alinir))
	for ad: StringName in [&"CT", &"ST"]:
		for n in yapilar[ad].raf:
			l.append(yapilar[ad])
	return l[i] if i < l.size() else null


## O yandaki en dış sağlam duvar.
func dis_duvar(yan: int) -> Yapi:
	for ad: StringName in ([&"XE", &"DE"] if yan == yy else [&"XW", &"DW"]):
		if seviye(ad) > 0:
			return yapilar[ad]
	return null


## Gece o yanın duvarının içindeki `sira`ncı yer. Borulu bölgede ağzın önü boş kalsın diye beşten sonrası aralara girer.
func duvar_yeri(yan: int, sira: int) -> float:
	var d := dis_duvar(yan)
	var icine := 24.0 * sira if borular.is_empty() else 24.0 * (sira % 5) + 12.0 * int(sira / 5.0)
	return (d.position.x if d != null else yan * 90.0) - yan * (26.0 + icine)


func zombi_yakin(x: float, menzil: float) -> Zombi:
	var iyi: Zombi = null
	if tesis != null and kapanista:                         # bitti: kimse ateş etmez
		return null
	for z in zombiler:
		if not z.kaciyor and absf(z.position.x - x) < menzil:
			menzil = absf(z.position.x - x)
			iyi = z
	return iyi


## Ateş edilecek zombi: önce atışa hazırlanan Tüküren, yoksa en yakındaki.
func nisan(x: float, menzil: float) -> Zombi:
	var iyi: Zombi = null
	if tesis != null and kapanista:
		return null
	var en := menzil
	for z in zombiler:
		if z.hazirlik > 0.0 and absf(z.position.x - x) < en:
			en = absf(z.position.x - x)
			iyi = z
	return iyi if iyi != null else zombi_yakin(x, menzil)


## Silahlının gündüz peşine düşeceği gezen.
func av_bul(kim: Kisi) -> Zombi:
	for z in zombiler:
		if z.tur == &"gezen" and not z.kaciyor and z.yan == kim.yan and absf(z.position.x) < A.av_menzili:
			return z
	return null


func kampta(x: float) -> int:
	return kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.BASIBOS and k.kamp == x).size()


func bos_sira(x: float) -> int:
	for i in 3:
		if not kisiler.any(func(k: Kisi) -> bool: return k.rol == Kisi.BASIBOS and k.kamp == x and k.kamp_sira == i and (k.oturuyor or k.kaciyor)):
			return i
	return 2


## Kaçan kişinin sığınacağı en yakın kamp ve oradaki yeri; kamp doluysa öbürü.
func kamp_yeri(x: float) -> Array:
	var iyi: float = B.kamp.keys()[0]
	for k: float in B.kamp:
		var dolu := kampta(k) > A.kamp_en_cok
		var iyi_dolu := kampta(iyi) > A.kamp_en_cok
		if (dolu == iyi_dolu and absf(k - x) < absf(iyi - x)) or (iyi_dolu and not dolu):
			iyi = k
	return [iyi, bos_sira(iyi)]


# --- Olaylar ---

func hurda_koy(yer: Vector2, hiz: Vector2, bekle: float) -> Hurda:
	var h := Hurda.new()
	h.oyun = self
	h.position = yer
	h.hiz = hiz
	h.bekle = bekle
	h.gun = gun
	h.frame = zar.randi() % 3
	hurdalar.append(h)
	add_child(h)
	return h


func _yerde_hurda(x: float) -> void:
	hurda_koy(Vector2(x, -4), Vector2.ZERO, 0.0)


## `n` parçayı `x`te havadan yere saçar.
func dusur(x: float, n: int, bekle: float, y: float) -> void:
	for i in n:
		hurda_koy(Vector2(x, y), Vector2(zar.randf_range(-30, 30), zar.randf_range(-90, -50)), bekle + 0.45)


func cantaya_ucur(h: Hurda) -> void:
	lider.yolda += 1
	h.uc(func() -> Vector2: return lider.position + Vector2(-lider.yon * 8, -26), func() -> void:
		hurdalar.erase(h)
		lider.yolda -= 1
		lider.canta += 1
		ses.cal(&"hurda", lider.position.x, 1.0 + 0.02 * lider.canta))
	olay.emit(&"hurda", &"")


func lidere_at(yer: Vector2) -> void:
	cantaya_ucur(hurda_koy(yer, Vector2.ZERO, 0.0))


func alet_dusur(x: float, r: StringName) -> void:
	var s := Resim.dur("dunya/yer_cekic" if r == Kisi.CEKIC else "dunya/yer_silah")
	s.position = Vector2(x, 1)
	s.z_index = 3
	s.set_meta(&"alet", r)
	aletler.append(s)
	add_child(s)


func ates(namlu: Vector2, z: Zombi, isabet: float, kim: Kisi) -> void:
	ses.cal(&"rifle_shot", namlu.x, zar.randf_range(0.93, 1.08))
	efekt(&"muzzle_flash", namlu, 3, 20).flip_h = z.position.x < namlu.x
	var iz := Line2D.new()
	iz.width = 1.0
	iz.default_color = Color("ffe9a0", 0.7)
	iz.points = PackedVector2Array([namlu, Vector2(z.position.x + z.cizim.position.x, -30)])
	manzara.isiksiz(iz)
	add_child(iz)
	create_tween().tween_property(iz, "modulate:a", 0.0, 0.1).finished.connect(iz.queue_free)
	if zar.randf() < isabet:
		z.vuruldu(kim)


## Tükürük yay çizip hedefin atış anındaki yerine düşer; oradan çekilen kurtulur.
func tukur(yer: Vector2, x: float) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Resim.efekt("tukuruk", 4, 10.0, true)
	s.flip_h = x < yer.x
	s.position = yer
	var hale := Sprite2D.new()
	hale.texture = Resim.isik(30)
	hale.modulate = Color(0.72, 0.92, 0.28, 0.5)
	hale.scale = Vector2(0.75, 0.75)
	manzara.parlat(hale)
	s.add_child(hale)
	s.z_index = 7
	manzara.isiksiz(s)
	add_child(s)
	s.play(&"o")
	ses.cal(&"tukur", yer.x)
	kirinti(yer, [Color("d9ea7a"), Color("93b02e")], 7, 60.0)
	olay.emit(&"tukuruk", &"")
	var tw := create_tween()
	tw.tween_method(func(p: float) -> void: s.position = yer.lerp(Vector2(x, -20), p) + Vector2(0, -70.0 * sin(p * PI)), 0.0, 1.0, A.tukur_ucus)
	tw.tween_callback(func() -> void:
		s.queue_free()
		_tukuruk_dustu(x, signf(x - yer.x)))


## Yalnız insanı vurur; yapı zarar görmez.
func _tukuruk_dustu(x: float, yon: float) -> void:
	kirinti(Vector2(x, -8), [Color("d9ea7a"), Color("78942a")], 14, 85.0)
	ses.cal(&"sicra", x)
	var iz := _sus("efekt/leke", x, 1)                      # yerde bir süre kalan iz
	iz.position.y = 4
	var sol := create_tween()
	sol.tween_property(iz, "modulate:a", 0.0, 1.5).set_delay(3.5)
	sol.tween_callback(iz.queue_free)
	if bitti or kapanista:
		return
	var en := A.tukur_yaricap
	var kisi: Figur = null                                  # `Kisi` ya da `Komsu`
	for k in kisiler:
		if k.dokunulur() and absf(k.position.x - x) < en:
			en = absf(k.position.x - x)
			kisi = k
	for k in komsular:
		if k.dokunulur() and absf(k.position.x - x) < en:
			en = absf(k.position.x - x)
			kisi = k
	if lider.ayakta() and absf(lider.position.x - x) < en:
		lider.vurul(int(yon))
	elif kisi != null:
		olay.emit(&"tukuruk_vurdu", kisi.rol if kisi is Kisi else &"komsu")
		kisi.vurul()


## Lider uzaktayken yerleşim vurulursa biri asılı demire vurur: o yandan, kısık duyulur.
func alarm(x: float) -> void:
	if absf(lider.position.x - x) < A.alarm_uzak or gecen < _alarm + A.alarm_ara:
		return
	_alarm = gecen
	ses.cal(&"alarm", lider.position.x + signf(x - lider.position.x) * 400.0)
	olay.emit(&"alarm", &"")


func efekt(ad: StringName, yer: Vector2, kare: int, hiz: float) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Resim.efekt(ad, kare, hiz, false)
	s.position = yer
	s.z_index = 7
	manzara.isiksiz(s)
	add_child(s)
	s.play(&"o")
	s.animation_finished.connect(s.queue_free)
	return s


func toz(x: float) -> void:
	var s := efekt(&"dust", Vector2(x, -34), 6, 14)
	s.material = null
	s.modulate = Color(1.15, 0.98, 0.78, 0.6)


## Bir kerelik kıymık, yaprak ya da toz saçılması.
func kirinti(yer: Vector2, renkler: Array, n: int, hiz: float, boy := 2.0, omur := 0.7) -> void:
	var p := CPUParticles2D.new()
	p.position = yer
	p.z_index = 7
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = omur
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = hiz * 0.4
	p.initial_velocity_max = hiz
	p.scale_amount_min = 1.0
	p.scale_amount_max = boy
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.set_color(0, renkler[0])
	g.set_color(1, renkler[1])
	g.set_offset(1, 0.5)
	p.color_initial_ramp = g
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Çekicin indiği yer: tahtadan kıymık ve toz, hurdadan kıvılcım.
func vurus_izi(y: IsYeri, x: float) -> void:
	if y is Enkaz or y is Arac or y is Pano:
		kirinti(Vector2(x, -20), [Color("ffe9a0"), Color("e08f42")], 5, 80.0)
	else:
		kirinti(Vector2(x, -16), [Color("a68566"), Color("d8c09a")], 7, 70.0)


## Yan yana duranların çizimi en az 20 px aralanır; kurallar gerçek yeri kullanır, çizim biraz kayar.
## Duran lider yerinden oynamaz, yanındakiler ona yer açar.
func _dagit() -> void:
	var l: Array[Figur] = [ece]
	for y in yoldaslar:
		if y.durgun() and y.hal == Yoldas.EVDE:
			l.append(y)
	for k in komsular:
		if k.durgun():
			l.append(k)
		else:
			k.kayma = 0.0
	for k in kisiler:
		if k.durgun() and not k.kulede and not k.yarali:
			l.append(k)
		else:
			k.kayma = 0.0
	if lider.visible and lider.ayakta() and lider.durgun():
		l.append(lider)
	l.sort_custom(func(a: Figur, b: Figur) -> bool: return a.position.x < b.position.x or (a.position.x == b.position.x and a.get_index() < b.get_index()))
	var yer: Array[float] = []
	yer.assign(l.map(func(f: Figur) -> float: return f.position.x))
	for tur in 24:
		for i in l.size() - 1:
			var eksik := 20.0 - (yer[i + 1] - yer[i])
			if eksik > 0.0:
				var sol := 0.0 if _yerinde(l[i]) else (1.0 if _yerinde(l[i + 1]) else 0.5)
				yer[i] -= eksik * sol
				yer[i + 1] += eksik * (1.0 - sol)
	for i in l.size():
		if not _yerinde(l[i]):
			l[i].kayma = clampf(yer[i] - l[i].position.x, -60.0, 60.0)
	for yan: int in [-1, 1]:                                # zombiler duvardan dışarı doğru sıralanır
		var son := -INF
		var z := zombiler.filter(func(q: Zombi) -> bool: return q.yan == yan and not q.kaciyor)
		z.sort_custom(func(a: Zombi, b: Zombi) -> bool: return absf(a.position.x) < absf(b.position.x))
		for q: Zombi in z:
			var x := maxf(absf(q.position.x), son + 18.0)
			q.kayma = yan * minf(x - absf(q.position.x), 54.0)
			son = absf(q.position.x) + absf(q.kayma)


## Lider ve arabayı iten: kalabalıkta çizimi kaymaz.
func _yerinde(f: Figur) -> bool:
	return f == lider or (f == baskin.iten and baskin.surer())


func kaybet() -> void:
	if tesis != null and kapanista:                         # son gece dolduysa artık kaybedilmez
		return
	bitti = true
	ses.muzik("")
	ses.ortam("")
	ses.cal(&"game_over", lider.position.x)
	for n: Node in get_children():
		if n is Figur:
			n.set_physics_process(false)
	lider.hedef_birak()
	kapanista = true                                   # kamera sönen karargâha kayar
	create_tween().tween_property(self, "_kamera_x", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	var isik := create_tween()
	isik.tween_property(manzara, "yanik", 0.0, 1.8)
	isik.tween_callback(_ates.hide)
	yasam.sus()
	olay.emit(&"kaybetti", &"")
	kaybedildi.emit()


# --- Baskın ve yuva ---

## Baskın sırasında yerleşime gelen var mı: çekiçliler ve aletsizler karargâha girer.
func akin_var() -> bool:
	for z in zombiler:
		if z.akin and not z.kaciyor:
			return true
	return false


## Fıçı yaklaşınca yuva uyanır; aynı anda öbür yandan birkaç zombi savunmasız yerleşime yürür.
func yuva_uyandi() -> void:
	_goz.visible = false
	_goz_uyanik.visible = true
	yuva_gozu(1.0)
	_havayi_degistir(1.0, 2.5, 0.0)
	ses.muzik("")
	ses.cal(&"ugultu", B.yuva_x - 300.0 * yy)
	ses.cal(&"zombie_attack", B.yuva_x - 300.0 * yy, 0.45)
	sarsinti = 0.35
	for i in 3:                                             # kemerden toprak dökülür
		kirinti(Vector2(B.yuva_x + (25.0 * i - 32.0) * yy, -58), [Color("6b4e38"), Color("3d2b21")], 7, 18.0)
	var yandan := B.akin
	for b in borular:                                       # açık ağızdan evin içine, kapalı ağız için araç yanından duvara
		if b.kapali():
			yandan += 1
		else:
			b.akin(B.boru_akin[int(b.ince())])
	for i in yandan:
		zombi_yap(-yy * (A.dogus + 40.0 * i), &"yuruyen").akin = true
	olay.emit(&"yuva_uyandi", &"")
	_kapi_isigi_yak()


## Kemal eski ışıkların kolunu indirir: dört direk birden yanar, çıkan zombi yavaşlar.
func _kapi_isigi_yak() -> void:
	var u := yoldasi(B.usta) if B.kapi_isigi > 0.0 else null
	if u == null or u.hal != Yoldas.EVDE:
		return
	kapi_isigi = true
	ses.cal(&"lamba", B.yuva_x - 300.0 * yy)
	for d in _direkler:
		d.visible = true
	ece.soyle(&"isik")
	olay.emit(&"kapi_isigi", &"")


func _kapi_isigi_sondur() -> void:
	kapi_isigi = false
	for d in _direkler:
		d.visible = false


## İçeride kalan gözler; hepsi sönünce yuva boşalmıştır.
func yuva_gozu(oran: float) -> void:
	_goz_uyanik.frame = ceili(clampf(oran, 0.0, 1.0) * 6.0)


## Baskın yarıda kaldı: gözler söner, hava açılır.
func yuva_yatisti() -> void:
	_kapi_isigi_sondur()
	_goz.visible = not yuva_yok
	_goz_uyanik.visible = false
	_havayi_degistir(_hava_tabani(), 5.0, 1.0)
	if not gece and gun_kalan() > A.alaca:
		ses.muzik("music_day", -11.0)


## Yağmurlu bölgede hava yuva yok olana dek hafif ağırdır.
func _hava_tabani() -> float:
	return Manzara.YAGMUR_AGIR if _yagiyor() else 0.0


func _havayi_degistir(agir: float, sure: float, bekle: float) -> void:
	if _hava != null:
		_hava.kill()
	_hava = create_tween()
	_hava.tween_property(manzara, "agir", agir, sure).set_delay(bekle)


## Fıçı `x`te patladı: yakındaki her zombi ölür, yol açılır, o yan susar.
func yuvayi_yik(x: float) -> void:
	yuva_yok = true
	_yuva_ciz()
	_kapi_isigi_sondur()
	if projektor != null:
		projektor.cevir(-yy)
	ses.cal(&"patlama", clampf(x, lider.position.x - 420.0, lider.position.x + 420.0))
	ses.sessizlik(1.8)
	sarsinti = 0.6
	_patladi = 3.2
	_patlama_ciz(x)
	yasam.urkut(x)
	for z: Zombi in zombiler.duplicate():
		if z.yuvadan or z.tur == &"bekci" or absf(z.position.x - x) < A.patlama:
			z.patladi = true
			z.can = 1
			z.vuruldu(null)
	if lider.ayakta() and absf(lider.position.x - x) < A.patlama_insan:
		lider.vurul(-1)
	for k: Kisi in kisiler.duplicate():
		if k.dokunulur() and absf(k.position.x - x) < A.patlama_insan:
			k.vurul()
	if B.aku:
		arac.aku_cik()
	for b in borular:
		b.sus()
		create_tween().tween_callback(b.alevlen).set_delay(1.0)
	komsu_yan = -yy
	for i in A.yuva_odul:
		hurda_koy(Vector2(x + 40.0 * yy, -40), Vector2(-(46.0 + 13.0 * i) * yy, -170.0 - 26.0 * ((i * 3) % 5)), 1.2)  # alevin içinden savrulur
	for k in kisiler:                                       # tehlike artık yalnız öbür yanda
		k.yan = -yy
	if gece:
		_dalga_listesi = _dalga_listesi.slice(0, _dalga) + _dalga_listesi.slice(_dalga).filter(func(q: Array) -> bool: return q[1] != yy)
	_havayi_degistir(0.0, 4.5, 1.2)                         # önce duman, sonra açılan hava ve geçen kuşlar
	create_tween().tween_property(manzara, "kasvet_gucu", 0.0, 5.0).set_delay(1.0)
	if B.yagmur:                                            # yağmur diner, bulut açılır, güneş görünür
		create_tween().tween_property(manzara, "kapali", 0.0, 7.0).set_delay(1.8)
	create_tween().tween_callback(func() -> void:
		if not gece:
			yasam.suru_gecir()).set_delay(4.5)
	create_tween().tween_callback(func() -> void:
		ece.soyle(&"yol")
		if not gece:
			ses.muzik("music_day", -11.0)).set_delay(3.0)
	olay.emit(&"patladi", &"")


func _yuva_ciz() -> void:
	_yuva.stop()
	_yuva.sprite_frames = Resim.efekt("../" + B.yuva_cizim + "_acik", 1, 1.0, false)
	_yuva.play(&"o")
	_goz.visible = false
	_goz_uyanik.visible = false
	var iz := _sus("dunya/yanik", B.yuva_x - 24.0 * yy, -8)
	iz.position.y = 22
	if B.gecit_cizim != "":
		_gecit = Resim.dur(B.gecit_cizim, 7)
		_gecit.position = Vector2(B.yuva_x - 7.0 * yy, 3)
		_gecit.flip_h = yy < 0
		_gecit.z_index = -5
		add_child(_gecit)
		_gecit_isigi = manzara.lamba(_gecit, Vector2(0, -38), 104, Color("dcebf2"), 0.0)
		manzara.hep_yak(_gecit_isigi)
	baskin.bayrak_koy.call_deferred()


## Araç yaklaştı: kart okunur, kilidin ışığı yeşile döner, kapı iki yana çekilir; aralıktan soğuk beyaz ışık vurur.
func _gecidi_ac() -> void:
	ses.cal(&"gecit", B.yuva_x + 200.0 * -yy)
	_gecit.frame = 1
	manzara.isiksiz(_gecit)
	var tw := create_tween()
	tw.tween_interval(0.45)
	for i in 5:
		tw.tween_callback(func() -> void:
			_gecit.frame = i + 2
			manzara.lamba_gucu(_gecit_isigi, 0.3 * (i + 1)))
		tw.tween_interval(0.22)
	olay.emit(&"gecit", &"")


## Ateş topu, savrulan toprak ve taş, yerde açılan toz, yükselen duman, bir süre yanan parçalar.
func _patlama_ciz(x: float) -> void:
	_isilti()
	for v: Array in [[44.0, -71.0, 0.0, &"patlama"], [102.0, -83.0, 0.14, &"patlama_b"], [2.0, -66.0, 0.24, &"patlama_b"]]:  # iki ayrı top: yan yana aynası çıkmaz
		create_tween().tween_callback(func() -> void:
			efekt(v[3], Vector2(x + v[0] * yy, v[1]), 10, 11)).set_delay(v[2])
	var p := PointLight2D.new()                             # gündüz de parlar: saate bağlı lambalardan ayrı
	p.position = Vector2(x + 40.0 * yy, -40)
	p.texture = Resim.isik(104)
	p.texture_scale = 3.0
	p.color = Color("ffb45a")
	p.range_item_cull_mask = 1 | Manzara.YER_ISIGI
	add_child(p)
	var tw := create_tween()
	tw.tween_property(p, "energy", 0.0, 1.2).from(2.2).set_ease(Tween.EASE_OUT)
	tw.tween_callback(p.queue_free)
	kirinti(Vector2(x + 40.0 * yy, -30), [Color("4a3328"), Color("8c8c7e")], 44, 230.0, 3.0, 1.3)
	kirinti(Vector2(x + 40.0 * yy, -40), [Color("f5c542"), Color("c4652d")], 26, 260.0, 1.0, 1.0)
	for yan: float in [-1.0, 1.0]:                          # basınç yerde iki yana toz sürer
		var y := _duman(Vector2(x + 40.0 * yy + 40.0 * yan, -8), 16, 1.5, 14.0, 0.25, 0.6)
		y.direction = Vector2(yan, -0.08)
		y.spread = 7.0
		y.gravity = Vector2(0, -7)
		y.initial_velocity_min = 90.0
		y.initial_velocity_max = 330.0
		y.damping_min = 130.0
		y.damping_max = 190.0
		y.explosiveness = 0.9
		y.modulate = Color(2.3, 1.9, 1.5)
	_duman(Vector2(x + 44.0 * yy, -44), 36, 4.5, 58.0, 2.4, 0.75).explosiveness = 0.3
	for v: Array in [[-54.0, 34.0], [70.0, 60.0], [118.0, 46.0]]:
		_alev(x + v[0] * yy, v[1])


func _duman(yer: Vector2, sayi: int, omur: float, genis: float, sure: float, koyu: float) -> CPUParticles2D:
	var d := CPUParticles2D.new()
	d.position = yer
	d.z_index = 6
	d.texture = preload("res://assets/efekt/duman.png")
	var m := CanvasItemMaterial.new()
	m.particles_animation = true
	m.particles_anim_h_frames = 3
	m.particles_anim_v_frames = 1
	d.material = m
	d.amount = sayi
	d.lifetime = omur
	d.anim_offset_max = 1.0
	d.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	d.emission_rect_extents = Vector2(genis, minf(genis, 26.0))
	d.direction = Vector2(0.25, -1)
	d.spread = 14.0
	d.gravity = Vector2(3, -2)
	d.initial_velocity_min = 16.0
	d.initial_velocity_max = 36.0
	d.scale_amount_min = minf(0.25 + genis * 0.008, 0.6)    # büyütülmez: pikseli dünyanınkiyle aynı kalsın
	d.scale_amount_max = minf(0.5 + genis * 0.013, 1.0)
	var g := Gradient.new()
	g.set_color(0, Color(0.20, 0.17, 0.15, 0.0))
	g.set_color(1, Color(0.50, 0.47, 0.44, 0.0))
	g.add_point(0.12, Color(0.22, 0.19, 0.17, koyu))
	g.add_point(0.55, Color(0.38, 0.35, 0.33, koyu * 0.55))
	d.color_ramp = g
	add_child(d)
	var tw := create_tween()
	tw.tween_callback(func() -> void: d.emitting = false).set_delay(sure)
	tw.tween_callback(d.queue_free).set_delay(omur + 0.5)
	return d


## Yerde bir süre yanan parça: küçülerek söner, dumanı ince ince tüter.
func _alev(x: float, sure: float) -> void:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Resim.efekt("alev", 3, 8.0, true)
	a.position = Vector2(x, -2)
	a.z_index = 1
	manzara.isiksiz(a)
	add_child(a)
	a.play(&"o")
	manzara.lamba(a, Vector2(0, -4), 39, Color("f58a3c"), 0.9)
	_duman(Vector2(x, -8), 7, 5.0, 2.0, sure, 0.45)
	create_tween().tween_callback(a.queue_free).set_delay(sure)


## Tek beyaz parlama.
func _isilti() -> void:
	var k := CanvasLayer.new()
	var r := ColorRect.new()
	r.color = Color("fff3d8", 0.8)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_child(r)
	add_child(k)
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_property(r, "color:a", 0.0, 0.35)
	tw.tween_callback(k.queue_free)


# --- Yolculuk ---

## Kontak ödendi: lider biner, araç yerleşimin içinden geçip açılan yoldan gider. Geri dönülmez.
func yola_cik() -> void:
	giris = {
		yolcular = arac.yolcular.map(func(r: StringName) -> String: return r),
		canta = lider.canta + lider.yolda, gun = gun, gecen = gecen,
		gelenler = yoldaslar.map(func(y: Yoldas) -> String: return y.ad), ogrenilen = [],
	}
	for a in ogrenilen + B.ogretir:
		if not giris.ogrenilen.has(String(a)):
			giris.ogrenilen.append(String(a))
	if B.kart:
		giris.kart = true
	for y in yoldaslar:                                    # henüz binmemiş olan da araçtadır
		y.bindi = true
		y.position.x = arac.position.x
		y.visible = false
	kapanista = true
	lider.hedef_birak()
	lider.visible = false
	lider.set_physics_process(false)
	lider.yon = yy
	if girdi != null:
		girdi.acik = false
	for z in zombiler:
		z.kac()
	if yapilar.has(&"RE"):                                 # arkada yanık kalan ışık
		yapilar[&"RE"].yanik_birak()
	if projektor != null:
		projektor.yola_bak()
	arac.git()
	ses.muzik("music_story", -8.0)
	olay.emit(&"yola_cikti", &"")
	yola_cikti.emit()


func _gidis() -> void:
	lider.position.x = arac.position.x
	if B.kart:                                              # kartın sözü duyulmadan yola çıkıldıysa Selim yolda söyler
		var s := yoldasi(B.yoldas)
		if not ece.soylenen.has(&"kart"):
			ece.soyle(&"kart", s)
		elif not ece.soylenen.has(&"kart2") and gecen > ece.son_soz + 4.2:
			ece.soyle(&"kart2", s)
	if arac.position.x * yy > 300.0 and (not B.kart or ece.soylenen.has(&"kart2")):
		ece.soyle(&"veda")
	if arac.position.x * yy > 1300.0:
		ece.soyle(&"yolda")
	if _gecit != null:
		var uzak := absf(B.yuva_x - arac.position.x)
		if _gecit.frame == 0 and uzak < 370.0:
			_gecidi_ac()
		arac.modulate = Color.WHITE.lerp(Color(0.34, 0.38, 0.44), clampf((260.0 - uzak) / 180.0, 0.0, 1.0))   # ışığın önünde karaltı
	if arac.position.x * yy >= B.cikis_x * yy:
		bolgeyi_bitir(&"yol")


func bolgeyi_bitir(ne: StringName) -> void:
	bitti = true
	kapandi.emit(ne)


## Yol kenarında akşam: araç, ateş ve gelenler.
func _mola_kur() -> void:
	if B.yagmur:                                            # yağmur geride kaldı
		yuva_yok = true
		manzara.kapali = 0.0
		manzara.agir = 0.0
	var x := B.mola_x
	for e in enkazlar:
		e.visible = false
	arac.asama = Arac.PARCA.size()
	arac.aku = Arac.TAKILI
	arac.kart = true
	arac.position.x = x - 112.0 * yy
	arac.tazele()
	_ates.position.x = x + 62.0 * yy
	yasam._kivilcim.position.x = _ates.position.x
	lider.visible = true
	lider.position.x = x + 24.0 * yy
	lider.bak(yy)
	ece.position.x = x + 96.0 * yy
	ece.bak(-yy)
	ece.cizim.play(&"sit")
	var yerler: Array[float] = [122.0, 0.0, 148.0, -26.0]
	var i := 0
	for r: String in mola.get("yolcular", []):
		var k := _kisi_yap(x + yerler[i % 4] * yy, StringName(r))
		k.set_physics_process(false)
		k.bak(yy if yerler[i % 4] < 62.0 else -yy)
		if r == "bos":
			k.cizim.play(&"sit")
		i += 1
	i = 0
	for ad: String in mola.get("gelenler", []):
		var y := _yoldas_yap(StringName(ad), Yoldas.EVDE, x + (174.0 + 26.0 * i) * yy)
		y.set_physics_process(false)
		y.bak(-yy)
		if y.cizim.sprite_frames.has_animation(&"sit") and ad == "kemal":
			y.cizim.play(&"sit")
		i += 1
	_kamera_x = x + 20.0 * yy
	if B.mola_ufku != "":                                   # sıradaki bölge uzaktan görünür
		var u := _sus(B.mola_ufku, _kamera_x + 190.0 * yy, -57)
		u.position.y = -44
		manzara.isiksiz(u)


# --- Kayıt ---

## Kaybeden buradan başlar: 1. bölgede alınmışsa 4. günün sabahı; yayın gecesini kaybeden ve bir son görmüş olan seçimden; öteki herkes varıştan.
func kayip_durumu() -> Dictionary:
	if B.donus_gunu > 0 or not sonlar.is_empty() or tesis != null and tesis.secilen != &"":
		return yedek_durumu()
	return varis_durumu()


## Ana kayıt okunamazsa açılacak an. Dönüş kaydı kendini de taşır: oradan açılıp yeniden kaybeden aynı ana döner.
func yedek_durumu() -> Dictionary:
	return donus.merged({donus = donus}) if not donus.is_empty() else varis_durumu()


## Dönüş sabahı bir kez alınır, sonra değişmez: kaybederek kaynak çoğaltılamaz. Kaydında o sabah olmayan (2.5.0 ve öncesi) gündüz açıldıysa
## açıldığı anı, gece açıldıysa ilk sabahını alır.
func _sabahi_al() -> void:
	if B.donus_gunu > 0 and gun >= B.donus_gunu and donus.is_empty():
		donus = durum()


## Bölgeye varış anı.
func varis_durumu() -> Dictionary:
	var d := {surum = Kayit.SURUM, bolge = B.no, giris = geldi}
	if not sonlar.is_empty():
		d.sonlar = sonlar.map(func(s: StringName) -> String: return s)
	return d


## İki sondan birine ödendi: hurda çantada sayılarak ödemeden önceki an alınır. Akşamın ucunda ödeyen de dönünce ötekine yürüyecek vakit
## bulsun diye saat geri alınır, ama günde bir kez (`geri`): kaybedip kaybedip aynı akşam hurda toplanamaz. O gün hakkı biten, saati yine
## geri almak gerekecek kadar geç öderse eldeki an kalır.
func secimi_kaydet(bedel: int, hemen := false) -> void:
	var son_an := gunduz() - B.secim_aksam
	var geri: bool = int(donus.get("gun", 0)) == gun and donus.get("geri", false)
	if t <= son_an or not geri:
		var d := durum()
		d.erase("donus")
		d.lider.canta += bedel
		d.t = minf(t, son_an)
		d.geri = geri or t > son_an
		donus = d
	if hemen:                                               # kapanış başladı: ortasında kapatılsa da buradan açılır
		_sabit = yedek_durumu()


## 2.0.0-2.2.0 ara kayıtlarında varış durumu yazılı değildir. 1. bölge baştan başlar; sonrakinde kaç kişi gelindiyse o kadar kişi
## (yerleşimdekilerden, önce silahlılar) ve sabit bir çanta sayılır: kayıttaki çanta alınsaydı biriktirip kaybetmek kazandırırdı.
func _varis_kestir(d: Dictionary) -> Dictionary:
	if B.no == 1:
		return {}
	var rol: Array = (d.get("arac", [0, 0.0, 0.0, []])[3] as Array).duplicate()
	for r: StringName in [Kisi.SILAH, Kisi.CEKIC, Kisi.BOS]:
		for i in rol_sayisi(r):
			rol.append(String(r))
	while rol.size() < gelen_sayi:
		rol.append(String(Kisi.BOS))
	rol.resize(maxi(0, gelen_sayi))
	return {
		yolcular = rol, canta = A.varis_canta, gun = 1, gecen = 0.0,
		gelenler = yoldaslar.filter(func(y: Yoldas) -> bool: return y.ad != B.yoldas).map(func(y: Yoldas) -> String: return y.ad),
		ogrenilen = ogrenilen.filter(func(a: StringName) -> bool: return not B.ogretir.has(a)).map(func(a: StringName) -> String: return a),
	}


## Bundan sonra hep bu yazılır: oyun bitti, geriye yalnız kapanış kaldı.
func sabitle(d: Dictionary) -> void:
	_sabit = d


func durum() -> Dictionary:
	if not giris.is_empty():
		return {surum = Kayit.SURUM, bolge = B.no + 1, giris = giris}
	if varis:
		return varis_durumu()
	if not _sabit.is_empty():
		return _sabit
	var patlar := baskin.evre == Baskin.FITIL               # yanan fitil patlamış sayılır
	var baskinda := baskin.surer() and not patlar and not yuva_yok   # yarıda kapatılan baskın: takım direğin yanında, fıçı yerinde, bayrağın hurdası yerde
	var evde := yapilar[&"FI"].position.x if yapilar.has(&"FI") else 0.0
	var d := {
		surum = Kayit.SURUM, bolge = B.no, gun = gun, t = t, gece = gece, gecen = gecen, gezen = _gezen,
		yuva_yok = yuva_yok or patlar, gelen = gelen_sayi,
		baskin = [baskin.son_gun if not baskinda or baskin.evre == Baskin.DONUS else 0, baskin.olen],
		arac = [arac.asama, arac.kalan, arac.position.x, arac.yolcular.map(func(r: StringName) -> String: return r), arac.aku, arac.aku_x, arac.odenen, arac.kart],
		dalga_bekler = maxi(0, _gelmis_dalga() - _dalga) if gece else 0,
		borular = borular.map(func(b: Boru) -> Array: return b.kayit()),
		komsu = [komsu_gunu, komsu_yan, komsular.filter(func(k: Komsu) -> bool: return not k.yarali).map(func(k: Komsu) -> float: return k.position.x)],
		projektor = projektor.yan if projektor != null else 0,
		yoldaslar = yoldaslar.map(func(y: Yoldas) -> Array: return [String(y.ad), y.hal, y.position.x, y.durdu]),
		ogrenilen = ogrenilen.map(func(a: StringName) -> String: return a),
		lider = {x = (evde if baskinda else lider.position.x) if lider.ayakta() else 0.0, mermi = lider.mermi if lider.ayakta() else A.mermi, canta = lider.canta + lider.yolda + (lider.odeme_hedefi().dolu + lider.odeme_hedefi().yolda if lider.odeme_hedefi() != null else 0)},
		ece = {x = ece.position.x, sira = ece.sira, soz = ece.soylenen.map(func(s: StringName) -> String: return s)},
		yapilar = {}, kisiler = [], zombiler = [],
		varis = geldi,
		enkaz = enkazlar.map(func(e: Enkaz) -> Array: return [e.katman, e.kalan]),
		sandik = sandiklar.map(func(s: Sandik) -> int: return s.hurda),
		hurda = hurdalar.filter(func(h: Hurda) -> bool: return not h.ucuyor()).map(func(h: Hurda) -> Array: return [h.position.x, h.gun]),
		alet = aletler.map(func(a: Node2D) -> Array: return [a.position.x, a.get_meta(&"alet")]),
	}
	if not donus.is_empty():
		d.donus = donus
	if not sonlar.is_empty():
		d.sonlar = sonlar.map(func(s: StringName) -> String: return s)
	if jenerator != null:
		d.isik = jenerator.isik
	if tesis != null:
		d.tesis = tesis.kayit()
		d.denek = denek_gelis
	for ad in yapilar:
		var y := yapilar[ad]
		d.yapilar[String(ad)] = [y.seviye, y.kalan, y.can, y.raf]
	if patlar:
		for i in A.yuva_odul:
			d.hurda.append([baskin.position.x + (20.0 - 14.0 * i) * yy, gun])
	if baskinda and baskin.evre != Baskin.DONUS:
		for i in B.bedel[&"BA"]:
			d.hurda.append([evde + 8.0 * i * yy, gun])
	for k in kisiler:
		d.kisiler.append([evde + 20.0 * yy if baskinda and baskin.uye_mi(k) else k.position.x, String(k.rol), k.cep, k.kamp, k.kamp_sira, k.yan, k.yolcu, k.yatak if k.yarali else -1])
	for r in arac.tasinanlar():
		d.kisiler.append([B.kapi_x, String(r), 0, 0.0, 0, yy, false, -1])
	for z in zombiler:
		if not z.kaciyor and not z.yuvadan and not z.akin and not (patlar and (z.tur == &"bekci" or absf(z.position.x - baskin.position.x) < A.patlama)):
			d.zombiler.append([z.position.x, String(z.tur), z.can, z.sira, z.borudan])
	return d


func yukle(d: Dictionary) -> void:
	gun = int(d.gun)
	t = d.t
	gece = d.gece
	gecen = d.gecen
	_gezen = int(d.gezen)
	gelen_sayi = int(d.get("gelen", 0))
	yuva_yok = d.get("yuva_yok", false)                     # sürüm 1'de yuva, baskın ve araç alanları yok
	if yuva_yok:
		_yuva_ciz()
		manzara.kasvet_gucu = 0.0
		manzara.kapali = 0.0
		manzara.agir = 0.0
	baskin.son_gun = int(d.get("baskin", [0, 0])[0])
	baskin.olen = int(d.get("baskin", [0, 0])[1])
	lider.position.x = d.lider.x
	lider.mermi = int(d.lider.mermi)
	lider.canta = mini(int(d.lider.canta), A.canta)
	ece.position.x = d.ece.x
	ece.sira = int(d.ece.sira)
	ece.soylenen.assign((d.ece.soz as Array).map(func(s: String) -> StringName: return StringName(s)))
	for v: Array in d.get("yoldaslar", []):
		_yoldas_yap(StringName(v[0]), int(v[1]), v[2]).durdu = v[3]
	ogrenilen.assign((d.get("ogrenilen", []) as Array).map(func(s: String) -> StringName: return StringName(s)))
	for ad: String in d.yapilar:
		var y := yapilar[StringName(ad)]
		var v: Array = d.yapilar[ad]
		y.seviye = int(v[0])
		y.kalan = v[1]
		y.can = int(v[2])
		y.raf = int(v[3])
	for v: Array in d.kisiler:
		var k := _kisi_yap(v[0], StringName(v[1]))
		k.cep = int(v[2])
		k.yan = int(v[5]) if not yuva_yok else -yy
		k.yolcu = v.size() > 6 and v[6]
		if v.size() > 7 and int(v[7]) >= 0:                  # sürüm 3
			k.yarala(int(v[7]))
		if k.rol == Kisi.BASIBOS:
			k.otur(v[3], int(v[4]))
	for v: Array in d.zombiler:
		var z := zombi_yap(v[0], StringName(v[1]))
		z.can = int(v[2])
		z.sira = int(v[3])
		z.borudan = v.size() > 4 and v[4]
	for i in enkazlar.size():
		enkazlar[i].katman = int(d.enkaz[i][0])
		enkazlar[i].kalan = d.enkaz[i][1]
		enkazlar[i].tazele()
	for i in sandiklar.size():
		sandiklar[i].hurda = int(d.sandik[i])
		sandiklar[i].tazele()
	for v: Array in d.hurda:
		_yerde_hurda(v[0])
		hurdalar[-1].gun = int(v[1])
	for v: Array in d.alet:
		alet_dusur(v[0], StringName(v[1]))
	geldi = d.varis if d.get("varis") is Dictionary else _varis_kestir(d)
	donus = d.donus if d.get("donus") is Dictionary and Kayit.gecerli(d.donus) else {}
	var a: Array = d.get("arac", [0, 0.0, B.arac_x, []])
	arac.asama = int(a[0])
	arac.kalan = a[1]
	arac.position.x = a[2]
	arac.yolcular.assign((a[3] as Array).map(func(r: String) -> StringName: return StringName(r)))
	if a.size() > 4:
		arac.aku = int(a[4])
		arac.aku_x = a[5]
	if B.aku and yuva_yok and arac.aku == Arac.YOK:         # fitil yanarken kapatılmıştı
		arac.aku_cik()
	arac.odenen = int(a[6]) if a.size() > 6 else arac.asama
	arac.kart = a.size() > 7 and a[7]
	var km: Array = d.get("komsu", [0, 1, []])              # 2.3.0 ve öncesinde yok
	komsu_gunu = int(km[0])
	komsu_yan = int(km[1])
	for x: float in km[2]:
		var k := Komsu.new()
		komsular.append(k)
		k.dogur(self, x)
		add_child(k)
	if projektor != null:
		projektor.yan = int(d.get("projektor", yy)) if not yuva_yok else -yy
	arac.usta_surer = arac.ustali() and arac.calisir() and not arac.kapida()   # kamyon kapıya gelirken kapatılmıştı
	arac._aku_koy()
	arac.farlar_yolda()
	if jenerator != null:
		jenerator.isik = int(d.get("isik", 0))
	if tesis != null:
		tesis.kayittan(d.get("tesis", {}))
		denek_gelis = int(d.get("denek", 0))
		son_gece = gece and tesis.secilen == &"yayin"
		for z in zombiler:
			if z.tur == &"denek":
				z.tam = B.denek_can[clampi(denek_gelis - 1, 0, B.denek_can.size() - 1)]
				z.boyla(denek_gelis - 1)
		if not sonlar.is_empty():                            # seçim yeniden: iki bedel yeniden söylenebilir
			for s: StringName in [&"yayin", &"kapida"]:
				ece.soylenen.erase(s)
	if ece.soylenen.has(&"kapanis"):                        # sürüm 1'deki adı
		ece.soylenen.append(&"telsiz")
	for y: Yapi in yapilar.values():
		y.tazele()
	if gece:
		_dalga_listesi = _dalga_sec()
		_dalga = maxi(0, _gelmis_dalga() - int(d.get("dalga_bekler", 0)))
		var br: Array = d.get("borular", [])                 # 2.3.0 ve öncesinde yok
		for i in borular.size():
			borular[i].gece_kur(t)
			if i < br.size() and not yuva_yok:
				borular[i].kayittan(br[i])
	if son_gece:
		_sabit = durum()
	if not gece:
		_sabahi_al()
	kamera_atla()


func muzik_baslat() -> void:
	if gece:
		_gece_muzigi()
		ses.ortam(_gece_sesi(), -10.0)
	else:
		ses.muzik("music_day", -11.0)
		ses.ortam(_gunduz_sesi(), -10.0)
