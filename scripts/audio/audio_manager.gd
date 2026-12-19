extends Node
## Ses yöneticisi (autoload `AudioManager`, Aşama 7). Sözleşme MIMARI → Ses sözleşmesi.
## - SFX/UI için oyuncu havuzu (her seste yeni düğüm açılmaz).
## - Müzik, ortam ve hava (yağmur) için çapraz geçiş (crossfade).
## - Aynı karede aynı sesin çoklanması engellenir; kamerası uzak 2B sesler çalınmaz.
## - Oyun duraklayınca SFX ve ortam durur (UI sesleri ve müzik sürer).
## Ses dosyası olmayan kimlikler sessizce yok sayılır: oyun sesler gelmeden de çalışır.

## Bir ses istendi (dosyası olmasa da). Test ve hata ayıklama içindir.
signal sound_requested(id: StringName, bus: StringName)
## Bir ses gerçekten çalındı.
signal sound_played(id: StringName, bus: StringName)

const BANK_PATH := "res://data/audio/sound_bank.tres"
const MUSIC_STATES: Array[StringName] = [&"menu", &"day", &"night", &"story", &"final"]
const SILENT_DB := -60.0

## Müzik/ortam/hava geçişinin süresi (sn).
@export var music_fade_sec := 2.5
@export var ambience_fade_sec := 3.0
## Kamera bu kadar pikselden uzaktaki 2B sesler çalınmaz (ekran yarım genişliği 320).
@export var max_hear_distance := 560.0
## Havuzdaki en çok oyuncu sayısı (aşılırsa yeni ses atlanır).
@export var max_voices := 32

var bank: SoundBank
var music_state: StringName = &""
var ambience_id: StringName = &""
var weather_id: StringName = &""
var night_ambience := false

var _music: Channel
var _ambience: Channel
var _weather: Channel
var _active := {}
var _frame_played := {}
var _free_2d: Array[AudioStreamPlayer2D] = []
var _free_flat: Array[AudioStreamPlayer] = []
var _voice_count := 0

## Çapraz geçişli döngü kanalı: iki oyuncu, biri söner biri yükselir.
class Channel:
	var voices: Array[AudioStreamPlayer] = []
	var gain: Array[float] = [0.0, 0.0]
	var target: Array[float] = [0.0, 0.0]
	var base_db: Array[float] = [0.0, 0.0]
	var current_id: StringName = &""

	func step(delta: float, fade_sec: float) -> void:
		var rate := delta / maxf(fade_sec, 0.01)
		for i in 2:
			gain[i] = move_toward(gain[i], target[i], rate)
			voices[i].volume_db = base_db[i] + (linear_to_db(gain[i]) if gain[i] > 0.0001 else SILENT_DB)
			if gain[i] <= 0.0001 and target[i] <= 0.0 and voices[i].playing:
				voices[i].stop()

	func playing_count() -> int:
		var n := 0
		for v in voices:
			if v.playing:
				n += 1
		return n

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(BANK_PATH):
		bank = load(BANK_PATH) as SoundBank
	if bank == null:
		bank = SoundBank.new()
	_music = _make_channel(&"Music")
	_ambience = _make_channel(&"Ambience")
	_weather = _make_channel(&"Ambience")

func _make_channel(bus: StringName) -> Channel:
	var c := Channel.new()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = _bus_or_master(bus)
		p.process_mode = Node.PROCESS_MODE_ALWAYS if bus == &"Music" else Node.PROCESS_MODE_PAUSABLE
		p.volume_db = SILENT_DB
		add_child(p)
		c.voices.append(p)
	return c

func _bus_or_master(bus: StringName) -> StringName:
	return bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"

func _process(delta: float) -> void:
	if _music == null:
		return
	_music.step(delta, music_fade_sec)
	_ambience.step(delta, ambience_fade_sec)
	_weather.step(delta, ambience_fade_sec)

# --- Kısa sesler ---

## Dünyada konumlu ses (position verilirse 2B, verilmezse düz). Çalındıysa true.
func play_sfx(id: StringName, position: Variant = null) -> bool:
	return _play(id, &"SFX", position)

## Arayüz sesi (oyun duraklıyken de çalar).
func play_ui(id: StringName) -> bool:
	return _play(id, &"UI", null)

func _play(id: StringName, default_bus: StringName, position: Variant) -> bool:
	sound_requested.emit(id, default_bus)
	if not bank.has_sound(id):
		return false
	# Aynı karede aynı ses bir kez.
	var frame := Engine.get_process_frames()
	var frame_key := StringName("%s|%s" % [id, default_bus])
	if int(_frame_played.get(frame_key, -1)) == frame:
		return false
	var e := bank.get_entry(id)
	if int(_active.get(id, 0)) >= e.max_instances:
		return false
	var bus := e.bus if e.bus != &"" else default_bus
	var positional := position is Vector2
	if positional and not _is_audible(position):
		return false
	var p: Node = _acquire(positional, bus == &"UI")
	if p == null:
		return false
	_frame_played[frame_key] = frame
	_active[id] = int(_active.get(id, 0)) + 1
	p.set("bus", _bus_or_master(bus))
	p.set("stream", e.streams[randi() % e.streams.size()])
	p.set("volume_db", e.volume_db)
	p.set("pitch_scale", 1.0 + randf_range(-e.pitch_jitter, e.pitch_jitter))
	p.process_mode = Node.PROCESS_MODE_ALWAYS if bus == &"UI" else Node.PROCESS_MODE_PAUSABLE
	if positional:
		(p as AudioStreamPlayer2D).global_position = position
	p.set_meta(&"sound_id", id)
	p.call("play")
	sound_played.emit(id, bus)
	return true

## Konum kameradan çok uzaksa false. Kamera yoksa (test, menü) hep duyulur.
func _is_audible(pos: Vector2) -> bool:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam == null:
		return true
	return cam.get_screen_center_position().distance_to(pos) <= max_hear_distance

func _acquire(positional: bool, _is_ui: bool) -> Node:
	if positional:
		if not _free_2d.is_empty():
			return _free_2d.pop_back()
	elif not _free_flat.is_empty():
		return _free_flat.pop_back()
	if _voice_count >= max_voices:
		return null
	_voice_count += 1
	var p: Node
	if positional:
		var p2 := AudioStreamPlayer2D.new()
		p2.max_distance = max_hear_distance
		p = p2
	else:
		p = AudioStreamPlayer.new()
	add_child(p)
	p.connect("finished", _on_voice_finished.bind(p))
	return p

func _on_voice_finished(p: Node) -> void:
	var id: StringName = p.get_meta(&"sound_id", &"")
	if id != &"":
		_active[id] = maxi(int(_active.get(id, 1)) - 1, 0)
	p.set_meta(&"sound_id", &"")
	if p is AudioStreamPlayer2D:
		_free_2d.append(p)
	else:
		_free_flat.append(p)

## Şu an çalan kısa ses sayısı (kimliğe göre; boşsa tümü).
func active_count(id: StringName = &"") -> int:
	if id != &"":
		return int(_active.get(id, 0))
	var n := 0
	for k in _active:
		n += int(_active[k])
	return n

# --- Müzik, ortam, hava ---

## Müzik durumu: menu, day, night, story, final. Aynı durumda bir şey yapmaz.
func set_music(state: StringName) -> void:
	if state == music_state:
		return
	music_state = state
	_switch(_music, bank.music.get(state, &""))

## Bölgenin ortam sesi (bank.ambience[region_id]); geceyse `set_night_ambience` ile değişir.
func set_ambience(region_id: StringName) -> void:
	if region_id == ambience_id:
		return
	ambience_id = region_id
	_refresh_ambience()

## Gece ortamı: önce `<bölge>_night`, sonra `night`, yoksa bölge ortamı.
func set_night_ambience(on: bool) -> void:
	if on == night_ambience:
		return
	night_ambience = on
	_refresh_ambience()

## Hava ortamı (ör. &"rain"); boş: kapalı. bank.ambience[weather] kimliğini çalar.
func set_weather(weather: StringName) -> void:
	if weather == weather_id:
		return
	weather_id = weather
	_switch(_weather, bank.ambience.get(weather, &""))

## Ortam için seçilen ses kimliği.
func resolve_ambience_id() -> StringName:
	if night_ambience:
		for key: StringName in [StringName("%s_night" % ambience_id), &"night"]:
			if bank.ambience.has(key):
				return StringName(str(bank.ambience[key]))
	return StringName(str(bank.ambience.get(ambience_id, &"")))

func _refresh_ambience() -> void:
	_switch(_ambience, resolve_ambience_id())

func _switch(ch: Channel, id: Variant) -> void:
	var sid := StringName(str(id))
	if not bank.has_sound(sid):
		sid = &""
	if sid == ch.current_id:
		return
	ch.current_id = sid
	ch.target = [0.0, 0.0]
	if sid == &"":
		return
	# Daha sessiz olan oyuncuyu yeni sese ayır.
	var i := 0 if ch.gain[0] <= ch.gain[1] else 1
	var e := bank.get_entry(sid)
	var stream := e.streams[0]
	_make_loop(stream)
	ch.voices[i].stream = stream
	ch.base_db[i] = e.volume_db
	ch.gain[i] = 0.0
	ch.target[i] = 1.0
	ch.voices[i].play()

func _make_loop(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true

## Kanalın oyuncu başına ses payları [0..1] (test ve hata ayıklama).
func channel_gains(channel: StringName) -> Array[float]:
	var ch := _channel(channel)
	return ch.gain.duplicate() if ch != null else [0.0, 0.0]

func channel_playing(channel: StringName) -> int:
	var ch := _channel(channel)
	return ch.playing_count() if ch != null else 0

func _channel(name: StringName) -> Channel:
	match name:
		&"music": return _music
		&"ambience": return _ambience
		&"weather": return _weather
	return null

func stop_all() -> void:
	for ch: Channel in [_music, _ambience, _weather]:
		ch.target = [0.0, 0.0]
		ch.gain = [0.0, 0.0]
		ch.current_id = &""
		for v in ch.voices:
			v.stop()
	music_state = &""
	ambience_id = &""
	weather_id = &""
	night_ambience = false

## Çıkışta çalan döngü seslerini bırak (yoksa Godot "resources still in use at exit" uyarısı verir).
func _exit_tree() -> void:
	stop_all()
	for ch: Channel in [_music, _ambience, _weather]:
		if ch == null:
			continue
		for v in ch.voices:
			v.stream = null
	bank = null
	# Durdurulan çalma nesnelerini ses sunucusu kendi iş parçacığında bırakır; çıkıştan önce bir karışım turu bekle.
	OS.delay_msec(200)
