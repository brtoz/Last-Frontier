class_name Zombi
extends Figur
## yuruyen, kosan ve tukuren gece gelir, gezen gündüz ormanda dolanır, bekci yuvanın önünden ayrılmaz.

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
## Yuva bekçisinin yeri.
var sira := 0
## Baskında yuvanın ağzından çıktı: oradan uzaklaşmaz.
var yuvadan := false
## Baskın sırasında gündüz yerleşime yürüyen.
var akin := false
## Fıçıyla birlikte gitti: hurdası kalmaz.
var patladi := false
## Tüküren hazırlanıyor: kalan süre. Bu sırada isabet alırsa atışı bozulur.
var hazirlik := 0.0
var _bogaz: Node2D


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
			cizim.sprite_frames = Resim.karakter("spitter", Resim.YURUYEN)
			_bogaz = Node2D.new()
			_bogaz.draw.connect(_bogaz_ciz)
			o.manzara.isiksiz(_bogaz)
			add_child(_bogaz)
		_: cizim.sprite_frames = Resim.karakter("walker", Resim.YURUYEN)
	cizim.play(&"walk")
	_inle = o.zar.randf_range(1.0, 6.0)
	_goz = Node2D.new()
	_goz.draw.connect(func() -> void:
		if String(cizim.animation) in ["walk", "run", "idle"]:
			_goz.draw_rect(Rect2(9 if yon > 0 else -11, -33 if tur == &"kosan" else -38, 2, 1), Color("ffcf6a")))
	o.manzara.pencere(_goz)
	add_child(_goz)


func gececi() -> bool:
	return tur in [&"yuruyen", &"kosan", &"tukuren"] and not yuvadan


func vuruldu(kim: Kisi) -> void:
	can -= 1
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
	oyun.zombiler.erase(self)
	oyun.ses.cal(&"zombie_death", position.x, oyun.zar.randf_range(0.9, 1.1))
	var n: int = 0 if patladi else oyun.A.ganimet[&"yuva" if yuvadan else tur]
	if yuvadan:
		oyun.baskin.olen += 1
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


## Yuvanın ağzından çıkar: karanlıktan ışığa.
func belir() -> void:
	cizim.self_modulate = Color(0.08, 0.08, 0.1)
	create_tween().tween_property(cizim, "self_modulate", Color.WHITE, 0.9).set_delay(0.15)
	oyun.kirinti(position + Vector2(0, -2), [Color("6b4e38"), Color("523b2b")], 6, 45.0)


func kac() -> void:
	kaciyor = true


func adim(dt: float) -> void:
	if oldu:
		return
	_goz.position.x = cizim.position.x                      # çizim kalabalıkta aralanınca göz de kayar
	_goz.queue_redraw()
	_ara -= dt
	_inle -= dt
	if _inle <= 0.0:
		_inle = oyun.zar.randf_range(5.0, 10.0)
		oyun.ses.cal(&"zombie_attack", position.x, oyun.zar.randf_range(0.6, 0.8))
	if kaciyor:
		oynat(&"run" if tur == &"kosan" else &"walk")
		git(yan * 4000.0, 95.0, dt)
		if absf(position.x - oyun.lider.position.x) > 480.0:
			oyun.zombiler.erase(self)
			queue_free()
		return
	if tur == &"tukuren":
		_tukuren(dt)
		return
	if _vur(dt):
		return
	var hiz: float = oyun.A.zombi_hiz[tur]
	var hedef := _gece_hedef() if gececi() else _gunduz_hedef()
	if git(hedef, hiz, dt):
		if gececi() and _hedef_yapi != null and _ara <= 0.0:
			_ara = oyun.A.vurus_ara
			bak(-yan)
			bir_kez(&"attack", 0.6)
			_hedef_yapi.vurul()
		oynat(&"idle" if tur != &"kosan" else &"walk")
	else:
		oynat(&"run" if tur == &"kosan" else &"walk")


## Gece: önündeki duvara, yoksa karargâha; duvarın dışında yakaladığı aletliye ya da lidere yönelir.
func _gece_hedef() -> float:
	var d := oyun.dis_duvar(yan)
	var engel := d.position.x + yan * 14.0 if d != null else yan * 74.0
	_hedef_yapi = d if d != null else oyun.yapilar[&"K"]
	if (position.x - engel) * yan < -4.0:           # duvarın içinde kaldıysa karargâha yürür
		engel = yan * 74.0
		_hedef_yapi = oyun.yapilar[&"K"]
	var av := _yakin_av(150.0, engel)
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
	return yan * 620.0 if is_nan(av) else av


## Duvarın dışında durur, arkasındaki insanlara tükürür; yapıya dokunmaz. Menzilinde kimse yoksa bekler.
func _tukuren(dt: float) -> void:
	var av := _yakin_av(oyun.A.tukur_menzil, NAN)
	if hazirlik > 0.0:
		hazirlik -= dt
		_bogaz.queue_redraw()
		cizim.rotation = -yon * 0.16 * minf(1.0, (oyun.A.tukur_hazirlik - hazirlik) * 2.0)
		if hazirlik > 0.0:
			return
		_hazirlan(false)
		_ara = oyun.A.tukur_ara
		if not is_nan(av):
			bak(int(signf(av - position.x)))
			bir_kez(&"attack", 0.5)
			oyun.tukur(position + Vector2(yon * 12.0, -38), av)
		return
	if not is_nan(av) and _ara <= 0.0:
		bak(int(signf(av - position.x)))
		_hazirlan(true)
		return
	var hedef := position.x if not is_nan(av) else _tukur_yeri()
	if git(hedef, oyun.A.zombi_hiz[tur], dt):
		bak(-yan)
		oynat(&"idle")
	else:
		oynat(&"walk")


func _hazirlan(basla: bool) -> void:
	hazirlik = oyun.A.tukur_hazirlik if basla else 0.0
	_bogaz.queue_redraw()
	cizim.rotation = 0.0
	if basla:
		cizim.play(&"idle")
		oyun.ses.cal(&"zombie_attack", position.x, 0.5)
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


## Şişen boğazı: hazırlık ilerledikçe büyür ve parlar.
func _bogaz_ciz() -> void:
	if hazirlik <= 0.0 or oldu:
		return
	var p := 1.0 - hazirlik / oyun.A.tukur_hazirlik
	var yer := Vector2(cizim.position.x + yon * 7.0, -34)
	_bogaz.draw_circle(yer, 5.0 + 6.0 * p, Color(0.72, 0.95, 0.3, 0.16 + 0.2 * p))
	_bogaz.draw_circle(yer, 2.0 + 3.0 * p, Color(0.8, 1.0, 0.4, 0.95))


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
	return iyi


## Temas eden kişiye ya da lidere: önce hazırlanır, sonra vurur.
func _vur(dt: float) -> bool:
	var l := oyun.lider
	var lidere := l.ayakta() and absf(l.position.x - position.x) < 16.0
	var kisi: Kisi = null
	if not lidere:
		for k in oyun.kisiler:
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
