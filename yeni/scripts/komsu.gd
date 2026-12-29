class_name Komsu
extends Figur
## Selim'in bir geceliğine gelen silahlısı. Köylü değildir (`Oyun.kisiler` içinde yoktur): nüfusa, askıya, koltuğa ve revire sayılmaz.
## Gündüz aracın dışında, `Bolge.komsu_x`te bekler; gece projektörün bakmadığı yanı tutar, sabah fabrikaya döner. Vurulursa hemen döner.

## Vuruldu: feneri söndü, bu gece artık yok.
var yarali := false
var _bekle := 0.0
var _fener: Sprite2D
## Sabah dönmeden önce bir kez el sallar.
var _veda := 0.0
var _gorevdeydi := false


func dogur(o: Oyun, x: float) -> void:
	kur(o, &"kisi")
	cizim.sprite_frames = Resim.karakter("komsu", Resim.SILAHLI)
	cizim.play(&"idle")
	position.x = x
	_fener = Resim.dur("dunya/fener")
	o.manzara.isiksiz(_fener)
	add_child(_fener)
	o.manzara.lamba(_fener, Vector2(0, -4), 26, Color("f5a942"), 0.9)


func gorevde() -> bool:
	return oyun.komsu_gunu == oyun.gun and not yarali and not oyun.arac.gidiyor


func dokunulur() -> bool:
	return not yarali


func vurul() -> void:
	yarali = true
	oyun.ses.cal(&"unit_hurt", position.x)
	bir_kez(&"injured", 0.4)
	oyun.olay.emit(&"komsu_vuruldu", &"")


func adim(dt: float) -> void:
	_bekle -= dt
	_fener.visible = gorevde()
	cizim.modulate = Color(0.12, 0.09, 0.08, 0.0).lerp(Color.WHITE, clampf((oyun.B.yoldas_x - position.x) * signf(oyun.B.yoldas_x) / 16.0, 0.0, 1.0))   # kapının karanlığından çıkar, ona döner
	_golge.visible = cizim.modulate.a > 0.5
	if _gorevdeydi and not gorevde() and not yarali and not oyun.arac.gidiyor and oyun.gorunur_mu(position.x):
		_veda = 1.2
	_gorevdeydi = gorevde()
	_fener.position = Vector2(cizim.position.x - yon * 9.0, -14)
	if _kilit > 0.0 and yarali:
		return
	if not gorevde():
		_veda -= dt
		if _veda > 0.0:
			bak(signi(int(oyun.lider.position.x - position.x)))
			oynat(&"el")
			return
		oynat(&"walk")
		if absf(position.x - oyun.B.yoldas_x) < 60.0:
			oyun.yoldasi(oyun.B.yoldas).kapi_arala(1.6)
		if git(oyun.B.yoldas_x, oyun.A.kacis_hiz if yarali else oyun.A.koylu_hiz, dt):
			oyun.komsular.erase(self)
			queue_free()
		return
	if _vur():
		return
	if git(_yeri(), oyun.A.kacis_hiz if oyun.gece else oyun.A.koylu_hiz, dt):
		bak(_yan())
		oynat(&"idle")
	else:
		oynat(&"walk")


## Gece tuttuğu yan değişmez; akşam ışık çevrilirse o da öbür yana yürür.
func _yan() -> int:
	return oyun.komsu_yan if oyun.gece else oyun.komsu_yani()


func _yeri() -> float:
	var sira := oyun.komsular.find(self)
	if oyun.akin_var() and not oyun.gece:                   # baskın günü evi o bekler
		return -oyun.yy * (60.0 + 24.0 * sira)
	if not oyun.gece and oyun.gun_kalan() > oyun.A.alaca * 0.7:
		return oyun.B.komsu_x + 24.0 * sira * signf(oyun.B.komsu_x)
	var yan := _yan()
	var bizden := oyun.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.SILAH and k.yan == yan and not k.yarali).size()
	return oyun.duvar_yeri(yan, bizden + sira)


func _vur() -> bool:
	var z := oyun.nisan(position.x, oyun.A.silahli_menzil)
	if z == null:
		return false
	bak(signi(int(z.position.x - position.x)))
	if _bekle <= 0.0:
		_bekle = oyun.A.silahli_aralik
		bir_kez(&"attack", 0.5)
		oyun.ates(position + Vector2(cizim.position.x + yon * 24, -31), z, oyun.A.silahli_isabet, null)
	oynat(&"idle")
	return true
