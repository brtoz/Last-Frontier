class_name Ana
extends Node
## Açılış, oyun, duraklatma ve kapanış arasındaki geçiş; kayıt anları.

const EMIN := "Emin misin?"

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


func _oyun_kur(vitrin: bool) -> void:
	get_tree().paused = false
	if oyun != null:
		remove_child(oyun)
		oyun.queue_free()
	oyun = Oyun.new()
	oyun.vitrin = vitrin
	oyun.girdi = girdi
	oyun.process_mode = Node.PROCESS_MODE_PAUSABLE
	if tohum != 0:
		oyun.zar.seed = tohum
	add_child(oyun)
	arayuz.oyun = oyun
	oyun.kaybedildi.connect(_kaybedildi)
	oyun.kapandi.connect(func() -> void: arayuz.menu_ac("Devamı gelecek.", [["Burada kal", &"kal"], ["Baştan", &"yeni"]], 0.38))
	oyun.sabah_oldu.connect(_kaydet)


func basla(kayittan: bool) -> void:
	var d := Kayit.oku() if kayittan else {}
	_oyun_kur(false)
	if d.is_empty():
		Kayit.sil()
		oyun.yeni()
	else:
		oyun.yukle(d)
	arayuz.karart()
	arayuz.menu_kapat()
	girdi.acik = not oyun.kapanista
	if girdi.acik:
		oyun.muzik_baslat()


func _kaydet() -> void:
	if oyun != null and not oyun.vitrin and not oyun.bitti:
		Kayit.yaz(oyun.durum())


func _kaybedildi() -> void:
	Kayit.sil()
	girdi.acik = false
	await get_tree().create_timer(2.2, false).timeout
	arayuz.menu_ac("Işık söndü.", [["Yeni", &"yeni"]], 0.4)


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
		&"devam": basla(true)
		&"kal":
			arayuz.menu_kapat()
			oyun.burada_kal()
			girdi.acik = true
			_kaydet()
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
