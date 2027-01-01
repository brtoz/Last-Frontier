class_name Ana
extends Node
## Açılış, oyun, duraklatma ve kapanış arasındaki geçiş; kayıt anları.

const EMIN := "Emin misin?"
## Emeği geçenler: adlar kök `LICENSE` ile motorun kendi metninden. Bütün izin metinleri "Lisanslar"dadır (`_lisans`).
const EMEK := """Copyright (c) 2026 brtoz. Tüm hakları saklıdır.

Godot Engine ile yapıldı.
Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Yazı tipi: Open Sans SemiBold
Digitized data copyright © 2011, Google Corporation.
Apache License 2.0"""

const EMEK_SECENEK := [["Devam", &"devam"], ["Lisanslar", &"lisans"]]

var girdi := Girdi.new()
var arayuz := Arayuz.new()
var oyun: Oyun
## Sürücü ve testler verir; 0 ise rastgele.
var tohum := 0


func _ready() -> void:
	Ses.ayar_oku()
	arayuz.girdi = girdi
	add_child(girdi)
	add_child(arayuz)
	arayuz.secildi.connect(_secildi)
	girdi.duraklat.connect(_duraklat)
	acilis()


func acilis() -> void:
	_oyun_kur(true)
	oyun.ses.muzik("music_menu", -10.0)
	var s: Array = [["Yeni", &"yeni"]]
	if Kayit.var_mi():
		s.push_front(["Devam", &"devam"])
	arayuz.menu_ac("Son Sınır", s, 0.25, 34)


func _oyun_kur(vitrin: bool, bolge := 1, mola := {}) -> void:
	get_tree().paused = false
	if oyun != null:
		remove_child(oyun)
		oyun.queue_free()
	oyun = Oyun.new()
	if Bolge.var_mi(bolge):
		oyun.B = load(Bolge.YOL % bolge)
	oyun.vitrin = vitrin
	oyun.mola = mola
	oyun.girdi = girdi
	oyun.process_mode = Node.PROCESS_MODE_PAUSABLE
	if tohum != 0:
		oyun.zar.seed = tohum
	add_child(oyun)
	arayuz.oyun = oyun
	oyun.kaybedildi.connect(_kaybedildi)
	oyun.yola_cikti.connect(_kaydet)
	oyun.kapandi.connect(_bolge_bitti)
	oyun.kaydet.connect(_kaydet)
	oyun.kazanildi.connect(_son_yaz)
	oyun.sabah_oldu.connect(_kaydet)


func basla(kayittan: bool) -> void:
	var d := Kayit.oku() if kayittan else {}
	var no := int(d.get("bolge", 1))
	if not Bolge.var_mi(no):                                # sonraki bölge henüz yapılmadı
		_mola(d.get("giris", {}), no - 1)
		return
	_oyun_kur(false, no)
	oyun.sonlar.assign((d.get("sonlar", []) as Array).map(func(s: String) -> StringName: return StringName(s)))
	if d.is_empty():
		Kayit.sil()
		oyun.yeni()
	elif d.has("giris"):
		oyun.yeni(d.giris)
	else:
		oyun.yukle(d)
	# 2.5.0 kaydı; ana kaydı bozuk olup varıştan açılan da burada sayılır
	if oyun.donus.is_empty() and (not oyun.sonlar.is_empty() or oyun.tesis != null and oyun.tesis.secilen != &""):
		oyun.donus = Kayit.secim_oku()
	Kayit.varis_yaz(oyun.yedek_durumu())
	arayuz.karart()
	arayuz.menu_kapat()
	girdi.acik = true
	oyun.muzik_baslat()


func _kaydet() -> void:
	if oyun != null and not oyun.vitrin and not oyun.bitti:
		Kayit.yaz(oyun.durum())
		Kayit.varis_yaz(oyun.yedek_durumu())


## Araç yolun ucunda kayboldu: karart, sonraki bölge varsa oraya geç, yoksa mola sahnesi.
func _bolge_bitti(ne: StringName) -> void:
	if ne != &"yol":
		_oyun_bitti(ne)
		return
	arayuz.perde_gec(1.0, 0.9)
	await get_tree().create_timer(1.1, false).timeout
	basla(true)


## Oyun bitti: kapanış sahnesi ve emeği geçenler.
func _oyun_bitti(ne: StringName) -> void:
	_son_yaz(ne)
	var kadro := {
		son = String(ne), boy = clampi(oyun.denek_gelis - 1, 0, Resim.BOY.size() - 1), soz = oyun.B.sozler.get(StringName("son_" + ne), ""),
		gelenler = oyun.yoldaslar.map(func(y: Yoldas) -> String: return y.ad),
		kisiler = oyun.kisiler.filter(func(k: Kisi) -> bool: return k.rol != Kisi.BASIBOS).map(func(k: Kisi) -> Array: return [String(k.rol), k.yarali]),
	}
	arayuz.perde_gec(1.0, 1.4)
	await get_tree().create_timer(1.6, false).timeout
	_son(kadro)


## Kayıt seçimden hemen önceye döner, görülen son eklenir.
func _son_yaz(ne: StringName) -> void:
	var d := oyun.donus if not oyun.donus.is_empty() else oyun.varis_durumu()
	var sonlar: Array = d.get("sonlar", [])
	if not sonlar.has(String(ne)):
		sonlar.append(String(ne))
	d.sonlar = sonlar
	oyun.donus = d
	d = oyun.yedek_durumu()
	Kayit.yaz(d)
	Kayit.varis_yaz(d)
	oyun.sabitle(d)


## Kapanış sahnesi: yayının dışarısı ilk bölgenin ormanıdır, kapının ardı yer altıdır.
func _son(kadro: Dictionary) -> void:
	_oyun_kur(true, 1 if kadro.son == "yayin" else 5, kadro)
	var bu := oyun
	oyun.ses.muzik("music_story", -9.0)
	girdi.acik = false
	arayuz.menu_kapat()
	arayuz.karart()
	arayuz.perde_gec(0.0, 2.0)
	await get_tree().create_timer(Kapanis.SURE).timeout
	if oyun == bu:
		arayuz.emek_ac("Son Sınır", EMEK, EMEK_SECENEK)


## Motorun, parçalarının ve yazı tipinin izin metinleri; motor bunları kendi içinde taşır, ekrandan da okunabilsin.
static func _lisans() -> PackedStringArray:
	var l: PackedStringArray = ["Godot Engine\n\n" + Engine.get_license_text()]
	l.append("Open Sans SemiBold\nDigitized data copyright (c) 2011, Google Corporation. Apache-2.0")
	for p: Dictionary in Engine.get_copyright_info():
		for b: Dictionary in p.parts:
			l.append("%s\n%s\n%s" % [p.name, "\n".join((b.copyright as Array).map(func(c: String) -> String: return "Copyright (c) " + c)), b.license])
	var m := Engine.get_license_info()
	for ad: String in m:
		l.append("%s\n\n%s" % [ad, m[ad]])
	return l


## Kısa kapanış: gelenler yol kenarında ateşin başında.
func _mola(giris: Dictionary, biten: int) -> void:
	_oyun_kur(true, biten, giris)
	oyun.ses.muzik("music_story", -10.0)
	arayuz.karart()
	arayuz.menu_ac("Devamı gelecek.", [["Baştan", &"yeni"]], 0.12)


## Kayıt hemen kaybedenin başlayacağı ana döner: oyun şimdi kapatılsa da Devam oradan açılır.
func _kaybedildi() -> void:
	Kayit.yaz(oyun.kayip_durumu())
	girdi.acik = false
	await get_tree().create_timer(2.2, false).timeout
	arayuz.menu_ac("Işık söndü.", [["Yeniden", &"devam"]], 0.4)


func _duraklat() -> void:
	if oyun == null or oyun.vitrin or oyun.bitti:
		return
	if get_tree().paused:
		_secildi(&"surdur")
	elif girdi.acik:
		_kaydet()
		get_tree().paused = true
		arayuz.menu_ac("", [["Devam", &"surdur"], ["Ses: kapalı" if Ses.kapali else "Ses: açık", &"ses"], ["Çıkış", &"cikis"]], 0.6)


func _secildi(ne: StringName) -> void:
	match ne:
		&"yeni":                                            # tek kayıt var: silmeden önce ikinci dokunuş ister
			var d := arayuz.secenek(&"yeni")
			if Kayit.var_mi() and d.text != EMIN:
				d.text = EMIN
			else:
				basla(false)
		&"devam":
			if oyun != null and oyun.bitti and not oyun.vitrin:     # kayıptan dönüşe: önce bütün karanlık, sonra yol
				arayuz.menu_kapat()
				arayuz.perde_gec(1.0, 0.5)
				await get_tree().create_timer(0.6).timeout
			basla(true)
		&"lisans": arayuz.lisans_ac(_lisans(), [["Geri", &"emek"]])
		&"emek": arayuz.emek_ac("Son Sınır", EMEK, EMEK_SECENEK)
		&"surdur":
			get_tree().paused = false
			arayuz.menu_kapat()
			girdi.acik = true
		&"ses":
			Ses.sustur(not Ses.kapali)
			arayuz.secenek(&"ses").text = "Ses: kapalı" if Ses.kapali else "Ses: açık"
		&"cikis": acilis()


func _notification(ne: int) -> void:
	match ne:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			_kaydet()
			if ne == NOTIFICATION_APPLICATION_PAUSED and not get_tree().paused:
				_duraklat()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if oyun != null and oyun.vitrin:
				get_tree().quit()
			else:
				_duraklat()
