class_name Boru
extends Yapi
## Evin içindeki boru ağzı (KP1 kalın: yürüyen, KP2 ince: koşan) ve kapağı. Ağız baştan vardır; ödenen kapaktır.
## Gece ağızdan çıkan duvarı görmez, karargâha yürür. Kapak kapalıyken çıkmak isteyen ona vurur, sonra döner.
## Dayanımı biten kapak açık sarkar ama yeniden ödenmez: sabah çekiçliler onarır. Yuva yok olunca ağız susar.

## Çıkacaklar: [kalan süre, tür, baskın akını mı].
var _sira: Array[Array] = []
## Kapağı zorlayanlar: [tür, kalan vuruş, vuruşa kalan süre, akın mı].
var _zorlayan: Array[Array] = []
## Çıkıştan önceki üç vuruşa kalan süre.
var _haber := INF
var _vurus := 0
var _goz: Sprite2D
var _sars := 0.0
var _agiz: Sprite2D
## Çıkmadan önce borunun içinden gelen sürtünme duyuldu.
var _surttu := false


func kur(o: Oyun, ad: StringName) -> void:
	super(o, ad)
	var cizim := "dunya/sny_boru_%s" % ("ince" if ince() else "kalin")
	var bak := -1 if position.x > 0.0 else 1                 # ağzı karargâha bakar
	var agiz := Resim.dur(cizim)
	_agiz = agiz
	_goz = Resim.dur(cizim + "_goz")
	_goz.visible = false
	o.manzara.isiksiz(_goz)
	for s: Sprite2D in [agiz, _goz]:
		add_child(s)
		move_child(s, 0 if s == agiz else 1)
	for s: Sprite2D in [agiz, _goz, _ana]:
		s.position.y = 1
		s.scale.x = bak


func ince() -> bool:
	return kimlik == &"KP2"


func kapali() -> bool:
	return seviye > 0 and can > 0


func en_cok_can() -> int:
	return oyun.A.kapak_can


func hasarli() -> bool:
	return seviye > 0 and can < en_cok_can() and not oyun.yuva_yok


## Gecenin çıkışları; kayıttan açılan gecede yalnız `simdi`den sonrakiler.
func gece_kur(simdi := 0.0) -> void:
	sus()
	if oyun.yuva_yok:
		return
	var b := oyun.B.boru(oyun.gun, ince())
	for i in int(b[1]):
		var kalan_sure := float(b[0]) + oyun.A.boru_ara * i - simdi
		if kalan_sure > 0.0:
			_sira.append([kalan_sure, _tur(), false])
	if float(b[0]) > simdi and (int(b[1]) > 0 or oyun.gun == 1):   # ilk gece kimse çıkmaz, yalnız ses
		_haber = maxf(0.0, float(b[0]) - simdi - oyun.A.boru_haber)


func _tur() -> StringName:
	return &"kosan" if ince() else &"yuruyen"


## Baskında yuva uyandı: açık ağızdan evin içine çıkarlar.
func akin(kac: int) -> void:
	for i in kac:
		_sira.append([0.5 + oyun.A.boru_ara * i, _tur(), true])
	_haber = 0.0


## Çıkacak ya da kapağı zorlayan var mı: gece bitmez.
func bekler() -> bool:
	return not _sira.is_empty() or not _zorlayan.is_empty()


func sus() -> void:
	_sira.clear()
	_zorlayan.clear()
	_haber = INF
	_vurus = 0
	_goz.visible = false


## Geceleyin kayda: bekleyenler ve kapağı zorlayanlar. Baskının akını yazılmaz: baskın kayıtta yarıda kalır.
func kayit() -> Array:
	var ad := func(q: Array) -> Array: return q.map(func(v: Variant) -> Variant: return String(v) if v is StringName else v)
	return [_sira.filter(func(q: Array) -> bool: return not q[2]).map(ad), _zorlayan.filter(func(z: Array) -> bool: return not z[3]).map(ad)]


## `gece_kur`dan sonra: çıkanlar sayılmış, zorlayanlar kapağın başındadır.
func kayittan(d: Array) -> void:
	_sira.assign((d[0] as Array).map(func(q: Array) -> Array: return [float(q[0]), StringName(q[1]), false]))
	_zorlayan.assign((d[1] as Array).map(func(z: Array) -> Array: return [StringName(z[0]), int(z[1]), float(z[2]), false]))


## Borudan gelen ses: ağız ekranda değilse o yandan duyulur.
func _ses(ad: StringName, perde: float) -> void:
	var l := oyun.lider.position.x
	oyun.ses.cal(ad, l + clampf(position.x - l, -330.0, 330.0), perde)


func _physics_process(dt: float) -> void:
	super(dt)
	if oyun.vitrin or oyun.bitti or oyun.varis:
		return
	_haber -= dt
	if _haber <= 0.0:                                       # üç tok vuruş, dökülen pas
		_vurus += 1
		_haber = 0.55 if _vurus < 3 else INF
		_vurus = _vurus % 3
		_ses(&"boru_vur", 0.8 if not ince() else 1.05)
		_sars = 0.14
		oyun.kirinti(position + Vector2(18.0 * -signf(position.x), -34), [Color("a65a33"), Color("7a3f26")], 6, 26.0)
		oyun.olay.emit(&"boru_ses", kimlik)
		if oyun.gun == 1:
			oyun.ece.soyle(&"boru")
	for q: Array in _sira.duplicate():
		q[0] -= dt
		if q[0] <= 0.0 and oyun.zombiler.size() < oyun.A.zombi_en_cok:
			_sira.erase(q)
			if kapali():
				_zorlayan.append([q[1], oyun.A.kapak_vurus, 0.0, q[2]])
			else:
				_cikar(q[1], q[2])
	var geliyor := _sira.any(func(q: Array) -> bool: return q[0] < 1.2)
	_goz.visible = not kapali() and geliyor
	if geliyor and not _surttu:                             # içinden sürtünerek gelir: ağız titrer, pas dökülür
		_ses(&"boru_surt", 0.9 if not ince() else 1.15)
		oyun.kirinti(position + Vector2(18.0 * -signf(position.x), -34), [Color("6b4e38"), Color("54382a")], 5, 16.0)
	_surttu = geliyor
	_agiz.position.x = float(int(oyun.gecen * 24.0) % 2) if geliyor and fmod(oyun.gecen, 0.5) < 0.3 else 0.0
	_zorla(dt)
	if _sars > 0.0:
		_sars -= dt
		_ana.position.y = 1.0 - (2.0 if _sars > 0.06 else 0.0)
		_agiz.position.y = 1.0 - (1.0 if _sars > 0.06 else 0.0)
	if oyun.gun >= 2 and not oyun.gece and absf(oyun.lider.position.x - position.x) < 80.0 and oyun.yapi_acik(self):
		oyun.ece.soyle(&"iki_agiz", oyun.yoldasi(oyun.B.usta))


func _zorla(dt: float) -> void:
	for z: Array in _zorlayan.duplicate():
		if not kapali():
			_zorlayan.erase(z)
			_cikar(z[0], z[3])
			continue
		z[2] -= dt
		if z[2] > 0.0:
			continue
		z[1] -= 1
		z[2] = oyun.A.vurus_ara
		can -= 1
		_sars = 0.12
		_ses(&"kapak_vur", 0.9 if not ince() else 1.15)
		oyun.kirinti(position + Vector2(18.0 * -signf(position.x), -22), [Color("a65a33"), Color("8f8a80")], 3, 40.0)
		if can == oyun.A.kapak_gevsek - 1 or can == 0:      # cıvata düşer, sonra menteşesinden sarkar
			_ses(&"kapak_kop", 1.0)
			tazele()
		if can == 0:
			oyun.toz(position.x)
			oyun.olay.emit(&"kapak_acildi", kimlik)
		if z[1] <= 0:
			_zorlayan.erase(z)


func _cikar(tur: StringName, baskinda: bool) -> void:
	var z := oyun.zombi_yap(position.x - 14.0 * signf(position.x), tur)
	z.akin = baskinda
	z.borudan_cik()
	oyun.olay.emit(&"borudan", tur)


func bitir(k: Kisi) -> void:
	super(k)
	can = en_cok_can()
	tazele()


## Yuva patladı: alev borudan yürür, kapak havaya kalkıp düşer. Kimseye zarar vermez.
func alevlen() -> void:
	sus()
	var agiz := position + Vector2(20.0 * -signf(position.x), -20)
	var yan := -signf(position.x)
	oyun.efekt(&"boru_alev", position + Vector2((10.0 + 50.0) * yan, -28), 9, 11).flip_h = yan > 0.0
	oyun.kirinti(agiz, [Color("f5c542"), Color("c4652d")], 14, 150.0, 1.0, 0.8)
	oyun._duman(agiz, 8, 2.6, 8.0, 1.2, 0.45)
	oyun.ses.cal(&"boru_alev", position.x)
	if seviye > 0:
		can = 0
		var tw := create_tween()
		tw.tween_property(_ana, "position:y", -46.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_ana, "position:y", 1.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(tazele)
	else:
		tazele()


func tazele() -> void:
	bedel_yenile()
	_kazik.visible = seviye == 0 and (kalan > 0.0 or oyun.yapi_acik(self))
	_ana.visible = seviye > 0 or kalan > 0.0
	_ana.modulate.a = 1.0
	if kalan > 0.0:                                         # takılırken aşağıdan yukarı belirir
		_ana.frame = 0
		_ana.modulate.a = 0.35 + 0.65 * (1.0 - kalan / oyun.B.is_yuku[kimlik])
	else:
		_ana.frame = 2 if can <= 0 else (1 if can < oyun.A.kapak_gevsek else 0)
