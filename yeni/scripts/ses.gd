class_name Ses
extends Node
## Bütün sesler: müzik ve ortam geçişi, yerinden duyulan kısa sesler.

const YOL := "res://assets/ses/%s.ogg"
## Kısa seslerin ses düzeyi (dB); yazılmayan -6.
const DUZEY := {hurda = -9.0, step = -20.0, step_b = -20.0, rifle_shot = -9.0, cekic_a = -10.0, cekic_b = -10.0, zombie_attack = -8.0,
	nightfall = -3.0, dawn = -3.0, build_done = -8.0, dialogue_open = -14.0}

static var kapali := false

var _havuz: Array[AudioStreamPlayer2D] = []
var _sira := 0
var _muzik := AudioStreamPlayer.new()
var _ortam := AudioStreamPlayer.new()
var _muzik_ad := ""
var _ortam_ad := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_mute(0, kapali)
	add_child(_muzik)
	add_child(_ortam)
	for i in 14:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 1100.0
		p.attenuation = 1.6
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_havuz.append(p)


static func sustur(k: bool) -> void:
	kapali = k
	AudioServer.set_bus_mute(0, k)


func cal(ad: StringName, x: float, perde := 1.0) -> void:
	var p := _havuz[_sira]
	_sira = (_sira + 1) % _havuz.size()
	p.stream = load(YOL % ad)
	p.position = Vector2(x, -110)
	p.volume_db = DUZEY.get(String(ad), -6.0)
	p.pitch_scale = perde
	p.play()


func muzik(ad: String, db := -8.0) -> void:
	if ad != _muzik_ad:
		_muzik_ad = ad
		_gec(_muzik, ad, db, 2.5)


func ortam(ad: String, db := -8.0) -> void:
	if ad != _ortam_ad:
		_ortam_ad = ad
		_gec(_ortam, ad, db, 2.0)


func _gec(p: AudioStreamPlayer, ad: String, db: float, sure: float) -> void:
	var t := create_tween()
	if p.playing:
		t.tween_property(p, "volume_db", -50.0, sure)
	t.tween_callback(func() -> void:
		p.stop()
		if ad != "":
			var a: AudioStreamOggVorbis = load(YOL % ad)
			a.loop = true
			p.stream = a
			p.volume_db = -50.0
			p.play())
	if ad != "":
		t.tween_property(p, "volume_db", db, sure)
