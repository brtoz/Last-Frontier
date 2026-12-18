extends Node
## Ses yöneticisi (autoload `AudioManager`, Aşama 7). Sözleşme MIMARI → Ses sözleşmesi.
## İskelet koordinatörün; U bölümü (Ses) olay bağlantılarını, havuzu ve geçişleri geliştirir.
## Ses dosyası olmayan kimlikler sessizce yok sayılır: oyun sesler gelmeden de çalışır.

const BANK_PATH := "res://data/audio/sound_bank.tres"
const MUSIC_STATES: Array[StringName] = [&"menu", &"day", &"night", &"story", &"final"]

var bank: SoundBank
var music_state: StringName = &""
var ambience_id: StringName = &""
var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _active := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(BANK_PATH):
		bank = load(BANK_PATH) as SoundBank
	if bank == null:
		bank = SoundBank.new()
	_music_player = _make_player(&"Music")
	_ambience_player = _make_player(&"Ambience")

func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	add_child(p)
	return p

## Dünyada konumlu ses (position verilirse 2B, verilmezse düz). Çalındıysa true.
func play_sfx(id: StringName, position: Variant = null) -> bool:
	return _play(id, &"SFX", position)

## Arayüz sesi.
func play_ui(id: StringName) -> bool:
	return _play(id, &"UI", null)

func _play(id: StringName, default_bus: StringName, position: Variant) -> bool:
	if not bank.has_sound(id):
		return false
	var e := bank.get_entry(id)
	if int(_active.get(id, 0)) >= e.max_instances:
		return false
	var p: Node
	if position is Vector2:
		var p2 := AudioStreamPlayer2D.new()
		p2.global_position = position
		p = p2
	else:
		p = AudioStreamPlayer.new()
	var bus := e.bus if e.bus != &"" else default_bus
	p.set("bus", bus if AudioServer.get_bus_index(bus) >= 0 else &"Master")
	p.set("stream", e.streams[randi() % e.streams.size()])
	p.set("volume_db", e.volume_db)
	p.set("pitch_scale", 1.0 + randf_range(-e.pitch_jitter, e.pitch_jitter))
	add_child(p)
	_active[id] = int(_active.get(id, 0)) + 1
	p.connect("finished", func() -> void:
		_active[id] = maxi(int(_active.get(id, 1)) - 1, 0)
		p.queue_free())
	p.call("play")
	return true

## Müzik durumu: menu, day, night, story, final. Aynı durumda bir şey yapmaz.
func set_music(state: StringName) -> void:
	if state == music_state:
		return
	music_state = state
	_switch(_music_player, bank.music.get(state, &""))

## Bölgenin ortam sesi (bank.ambience[region_id]).
func set_ambience(region_id: StringName) -> void:
	if region_id == ambience_id:
		return
	ambience_id = region_id
	_switch(_ambience_player, bank.ambience.get(region_id, &""))

func _switch(player: AudioStreamPlayer, id: Variant) -> void:
	var sid := StringName(str(id))
	if sid == &"" or not bank.has_sound(sid):
		player.stop()
		player.stream = null
		return
	var e := bank.get_entry(sid)
	player.stream = e.streams[0]
	player.volume_db = e.volume_db
	player.play()

func stop_all() -> void:
	_music_player.stop()
	_ambience_player.stop()
	music_state = &""
	ambience_id = &""
