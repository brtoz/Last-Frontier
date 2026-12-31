class_name Ses
extends Node
## Bütün sesler: müzik ve ortam geçişi, yerinden duyulan kısa sesler.

const YOL := "res://assets/ses/%s.ogg"
## Kısa seslerin ses düzeyi (dB); yazılmayan -6.
const DUZEY := {hurda = -9.0, step = -20.0, step_b = -20.0, rifle_shot = -9.0, cekic_a = -10.0, cekic_b = -10.0, zombie_attack = -8.0,
	nightfall = -3.0, dawn = -3.0, build_done = -8.0, dialogue_open = -14.0,
	duduk = -6.0, fitil = -8.0, patlama = 0.0, arac_kalkis = -8.0,
	bayrak = -8.0, gicir = -15.0, ugultu = -3.0, parca = -7.0, kapi = -6.0, korna = -9.0, alarm = -8.0,
	hirilti = -4.0, sicra = -6.0, demir_kapi = -7.0, bozulma = -4.0, yatak = -14.0,
	agir_adim = -5.0, sekme = -10.0, disli = -8.0, lamba = -8.0, lastik = -4.0, iri_vurus = -4.0,
	boru_vur = -4.0, boru_surt = -7.0, kapak_vur = -6.0, kapak_kop = -5.0, surgu = -10.0, ray = -14.0, gecit = -4.0, boru_alev = -7.0,
	role = -13.0, besle = -8.0, jen_oksur = -7.0, jen_sus = -10.0, yara_kapan = -13.0, denek_soluk = -9.0, denek_cekil = -6.0,
	yayin_ac = -4.0, nabiz = -4.0, yayildi = -4.0, kapi_kapan = -3.0,
	denek = -7.0, hisirti = -6.0, kanat = -14.0, melee_hit = -9.0, game_over = -6.0, rescue = -9.0, upgrade = -9.0}

## Durmadan yinelenen sesler. Sıkıştırılmış sesin her çalınışı çözücüyü baştan kurar (masaüstünde 0,35-0,5 ms); açılışta
## bir kez çözülüp düz dalga olarak saklanınca bu iş kalkar. Duyulan ses aynıdır.
const SIK: Array[String] = ["step", "step_b", "hurda", "rifle_shot", "zombie_attack", "zombie_death", "melee_hit", "unit_hurt", "cekic_a", "cekic_b"]
static var _acik := {}

## Oyun kaydından ayrı durur: "Yeni" silmez.
static var ayar_yolu := "user://ayar.cfg"
static var kapali := false

var _havuz: Array[AudioStreamPlayer2D] = []
var _sira := 0
var _muzik := AudioStreamPlayer.new()
var _ortam := AudioStreamPlayer.new()
var _muzik_ad := ""
var _ortam_ad := ""
## Gündüz müziği bittiğinden beri geçen süre.
var _sus := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_mute(0, kapali)
	if AudioServer.get_bus_effect_count(0) == 0:            # telefon hoparlörü için genel düzey; tepe sınırlı
		var s := AudioEffectHardLimiter.new()
		s.pre_gain_db = 6.0
		s.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, s)
	for ad in SIK:
		if not _acik.has(ad):
			_acik[ad] = coz(load(YOL % ad))
	add_child(_muzik)
	add_child(_ortam)
	for i in 14:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 1100.0
		p.attenuation = 1.6
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_havuz.append(p)


static func coz(a: AudioStreamOggVorbis) -> AudioStreamWAV:
	var hiz := AudioServer.get_mix_rate()
	var p := a.instantiate_playback()
	p.start(0.0)
	var k := p.mix_audio(1.0, ceili(a.get_length() * hiz))
	var b := PackedByteArray()
	b.resize(k.size() * 4)
	for i in k.size():
		b.encode_s16(i * 4, clampi(roundi(k[i].x * 32767.0), -32768, 32767))
		b.encode_s16(i * 4 + 2, clampi(roundi(k[i].y * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = true
	w.mix_rate = roundi(hiz)
	w.data = b
	return w


static func sustur(k: bool) -> void:
	kapali = k
	AudioServer.set_bus_mute(0, k)
	var c := ConfigFile.new()
	c.set_value("ses", "kapali", k)
	c.save(ayar_yolu)


static func ayar_oku() -> void:
	var c := ConfigFile.new()
	if c.load(ayar_yolu) == OK:
		kapali = c.get_value("ses", "kapali", false)
		AudioServer.set_bus_mute(0, kapali)


func cal(ad: StringName, x: float, perde := 1.0) -> AudioStreamPlayer2D:
	var p := _havuz[_sira]
	_sira = (_sira + 1) % _havuz.size()
	p.stream = _acik[String(ad)] if _acik.has(String(ad)) else load(YOL % ad)
	p.position = Vector2(x, -110)
	p.volume_db = DUZEY.get(String(ad), -6.0)
	p.pitch_scale = perde
	p.play()
	return p


func muzik(ad: String, db := -8.0) -> void:
	if ad != _muzik_ad:
		_muzik_ad = ad
		_sus = 0.0
		_gec(_muzik, ad, db, 2.5)


func ortam(ad: String, db := -8.0) -> void:
	if ad != _ortam_ad:
		_ortam_ad = ad
		_gec(_ortam, ad, db, 2.0)


## Patlamadan sonraki sessizlik: müzik ve ortam `sure` boyunca susar.
func sessizlik(sure: float) -> void:
	for p: AudioStreamPlayer in [_muzik, _ortam]:
		p.stream_paused = true
		create_tween().tween_callback(p.set_stream_paused.bind(false)).set_delay(sure)


func ortam_ad() -> String:
	return _ortam_ad


## Gündüz müziği seyrektir: bir kez çalar, bir süre yalnız orman duyulur.
func _process(dt: float) -> void:
	# Motor hatası (Godot #124217): çalan sesin düzeyi değişince eski kayıt, ses iş parçacığı okurken silinebiliyor ve oyun
	# çöküyor. Her karede süren karışımın bitmesi beklenir. Bu satırlar duraklamada da çalışmalı, erken dönüşün üstünde kalmalı.
	AudioServer.lock()
	AudioServer.unlock()
	if _muzik_ad != "music_day" or _muzik.playing or get_tree().paused:
		return
	_sus += dt
	if _sus > 38.0:
		_sus = 0.0
		_muzik.play()


func _gec(p: AudioStreamPlayer, ad: String, db: float, sure: float) -> void:
	if p.has_meta(&"gecis"):                                # hızlı değişimde eski geçiş kesilir
		(p.get_meta(&"gecis") as Tween).kill()
	var t := create_tween()
	p.set_meta(&"gecis", t)
	if p.playing:
		t.tween_property(p, "volume_db", -50.0, sure)
	t.tween_callback(func() -> void:
		p.stop()
		if ad != "":
			var a: AudioStreamOggVorbis = load(YOL % ad)
			a.loop = ad != "music_day"
			p.stream = a
			p.volume_db = -50.0
			p.play())
	if ad != "":
		t.tween_property(p, "volume_db", db, sure)
