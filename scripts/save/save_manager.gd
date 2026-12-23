extends Node
## Kayıt sistemi (GDD 16). Autoload: `SaveManager`.
## Her `saveable` düğümün verisi tek bir JSON dosyasında tutulur (user://save/save.json).
## Bozulmaya karşı: önce geçici dosyaya yazılır, önceki kayıt `.bak` olarak saklanır,
## dosya bir sağlama toplamı taşır; yüklerken ana dosya bozuksa yedeğe dönülür.
##
## Üç yuva vardır, birbirinin üzerine yazmaz (KARARLAR 82):
##   SLOT_AUTO (save.json): önemli olaylarda, arka plana alınınca ve "Kaydet ve Ana Menü"de. Oyun bitince silinir.
##   SLOT_MANUAL: yalnız yönetim ekranındaki "Kaydet".
##   SLOT_MORNING: 2. günden başlayarak her gün doğumunda; "Sığınak düştü" ekranı buradan sürdürür.
## Yuva verilmeden okuma/yükleme (ana menüdeki Devam) en yeni kaydı seçer.

const FORMAT_VERSION := 1
const GAME_VERSION := "1.3.0"
## Yükleme sırası: önce autoload'lar, sonra inşa noktaları ve toplanabilirler, birlikler, oyuncu, kalanı.
const LOAD_ORDER: Array[String] = ["resources", "game_state", "day_night", "story", "research", "settlement", "weather", "equipment", "regions", "obstacle:", "cache:", "secret:", "encounter:", "build_site:", "pickup:", "economy", "unit_manager", "vehicle", "player", "story_director", "quests"]

## Aynı kayıt en az bu kadar saniye arayla yazılır (olay kaynaklı otomatik kayıt için).
@export var min_autosave_interval_sec := 5.0
## Açılışta kayıt varsa otomatik yükle.
@export var load_on_start := true

const SLOT_AUTO := &"auto"
const SLOT_MANUAL := &"manual"
const SLOT_MORNING := &"morning"
const SLOTS: Array[StringName] = [SLOT_AUTO, SLOT_MANUAL, SLOT_MORNING]

var save_dir := "user://save"
var save_name := "save.json"
## false: otomatik kayıt yalnızca ana oyun sahnesinde yapılır (testlerde kapatılır).
var require_main_scene := true
## Oyun sahnesi (ana sahne artık menü, W). `require_main_scene` açıkken otomatik kayıt/yükleme yalnızca bu sahnede.
@export_file("*.tscn") var game_scene_path := "res://scenes/world/test_map.tscn"
## true: yükleme sahneyi yeniden yükler. Testlerde false (test sahnesi silinmesin).
var reload_scene_on_load := true

var _loading := false
var _last_save_msec := -1000000

func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)
	EventBus.building_completed.connect(func(_b: Node) -> void: request_autosave())
	EventBus.survivor_rescued.connect(func(_u: Node) -> void: request_autosave())
	EventBus.quest_completed.connect(func(_q: StringName) -> void: request_autosave())
	EventBus.game_over.connect(func(_s: Dictionary) -> void: delete_save(SLOT_AUTO))
	EventBus.game_restart_requested.connect(_on_restart_requested)
	if load_on_start:
		_load_on_start.call_deferred()

func _load_on_start() -> void:
	# Ana sahne ilk karesini çizsin, sonra yükle (test/çalıştırma sahnelerinde yapma).
	await get_tree().process_frame
	if has_save() and _is_game_scene():
		load_game()

func main_path(slot := SLOT_AUTO) -> String:
	return save_dir.path_join(save_name if slot == SLOT_AUTO else "%s_%s.%s" % [save_name.get_basename(), slot, save_name.get_extension()])

func backup_path(slot := SLOT_AUTO) -> String:
	return main_path(slot) + ".bak"

func _tmp_path(slot := SLOT_AUTO) -> String:
	return main_path(slot) + ".tmp"

func log_path() -> String:
	return save_dir.path_join("save_log.txt")

func _slots(slot: StringName) -> Array[StringName]:
	var one: Array[StringName] = [slot]
	return SLOTS if slot == &"" else one

## Bu yuvada (boşsa: herhangi birinde) kayıt var mı.
func has_save(slot: StringName = &"") -> bool:
	return _slots(slot).any(func(s: StringName) -> bool:
		return FileAccess.file_exists(main_path(s)) or FileAccess.file_exists(backup_path(s)))

## Yuvayı (boşsa: hepsini) siler.
func delete_save(slot: StringName = &"") -> void:
	for s in _slots(slot):
		for p in [main_path(s), backup_path(s), _tmp_path(s)]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)

## Yeniden başlanan oyunda öncekinin sabahına dönülmesin; elle alınan kayıt durur.
func _on_restart_requested() -> void:
	delete_save(SLOT_AUTO)
	delete_save(SLOT_MORNING)

# --- Kaydetme ---
## Tüm `saveable` düğümlerin verisini toplar. {save_id: data}
func collect() -> Dictionary:
	var out := {}
	for n in get_tree().get_nodes_in_group(Const.GROUP_SAVEABLE):
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.has_method("get_save_id"):
			continue
		var id: String = n.get_save_id()
		if out.has(id):
			_log("Yinelenen kayıt kimliği: %s" % id)
			continue
		out[id] = n.get_save_data()
	return out

func save_game(slot := SLOT_AUTO) -> bool:
	var ok := _write(collect(), slot)
	EventBus.save_completed.emit(ok)
	return ok

func _write(saveables: Dictionary, slot := SLOT_AUTO) -> bool:
	var main := main_path(slot)
	var backup := backup_path(slot)
	var tmp := _tmp_path(slot)
	var payload := JSON.stringify({"saveables": saveables})
	var envelope := JSON.stringify({
		"version": FORMAT_VERSION,
		"game_version": GAME_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true),
		"saved_unix": Time.get_unix_time_from_system(),
		"checksum": payload.sha256_text(),
		"payload": payload,
	})
	if DirAccess.make_dir_recursive_absolute(save_dir) != OK:
		_log("Kayıt klasörü oluşturulamadı: %s" % save_dir)
		return false
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		_log("Geçici dosya yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(envelope)
	f.close()
	# Yazılan dosyayı doğrula; bozuksa önceki kaydı koru.
	if _parse_file(tmp).is_empty():
		_log("Geçici kayıt doğrulanamadı; önceki kayıt korundu.")
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(main):
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		DirAccess.rename_absolute(main, backup)
	if DirAccess.rename_absolute(tmp, main) != OK:
		_log("Kayıt dosyası yerine taşınamadı.")
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, main)
		return false
	_last_save_msec = Time.get_ticks_msec()
	return true

# --- Okuma ---
## Dosyayı okur ve doğrular. Geçerliyse {"saveables": {...}, "version", "game_version", "saved_at"}, değilse {}.
func _parse_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var env: Variant = JSON.parse_string(text)
	if not env is Dictionary:
		return {}
	for key in ["version", "checksum", "payload"]:
		if not env.has(key):
			return {}
	if not env.payload is String or not (env.version is float or env.version is int):
		return {}
	if int(env.version) > FORMAT_VERSION or int(env.version) < 1:
		return {}
	if String(env.payload).sha256_text() != String(env.checksum):
		return {}
	var payload: Variant = JSON.parse_string(env.payload)
	if not payload is Dictionary or not payload.get("saveables") is Dictionary:
		return {}
	return {
		"saveables": payload.saveables,
		"version": int(env.version),
		"game_version": String(env.get("game_version", "")),
		"saved_at": String(env.get("saved_at", "")),
		# Eski kayıtta alan yok: tarih yazısından.
		"saved_unix": float(env.get("saved_unix", Time.get_unix_time_from_datetime_string(String(env.get("saved_at", "1970-01-01T00:00:00"))))),
	}

## Yuvadaki kayıt; yuva verilmezse en yeni olan. Hiçbiri okunamıyorsa {} (ve günlüğe yazar).
func read_save(slot: StringName = &"") -> Dictionary:
	if not has_save(slot):
		return {}
	var best := {}
	for s in _slots(slot):
		var d := _read_slot(s)
		if not d.is_empty() and (best.is_empty() or float(d.saved_unix) > float(best.saved_unix)):
			best = d
	if not best.is_empty():
		return best
	_log("Kayıt okunamadı (ana ve yedek bozuk); yeni oyun başlatılıyor.")
	return {}

## Yuvanın ana dosyası, olmazsa yedeği.
func _read_slot(slot: StringName) -> Dictionary:
	var d := _parse_file(main_path(slot))
	if not d.is_empty():
		return d
	if FileAccess.file_exists(main_path(slot)):
		_log("Ana kayıt bozuk; yedeğe dönülüyor.")
	return _parse_file(backup_path(slot))

# --- Yükleme ---
## Kaydı yükler (yuva verilmezse en yenisini). Sahneyi yeniden yüklediği için `await` ile çağrılmalı. Kayıt yoksa/bozuksa false (oyun olduğu gibi kalır).
func load_game(slot: StringName = &"") -> bool:
	var d := read_save(slot)
	if d.is_empty():
		EventBus.load_completed.emit(false)
		return false
	_loading = true
	GameState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	JobBoard.reset()
	RegionManager.reset()
	StoryState.reset()
	TechManager.reset()
	get_tree().paused = false
	if reload_scene_on_load:
		get_tree().reload_current_scene.call_deferred()  # basılan düğme kendi dokunuşu işlenirken silinmesin
		await get_tree().process_frame
		await get_tree().process_frame
	apply(d.saveables)
	_loading = false
	_keep_morning_of(d.saveables)
	EventBus.load_completed.emit(true)
	return true

## Başka bir günün kaydı yüklendiyse sabah yuvasındaki o güne ait değildir: yerine yüklenen kayıt geçer.
func _keep_morning_of(saveables: Dictionary) -> void:
	var day := _day_of(saveables)
	if _is_game_scene() and (not has_save(SLOT_MORNING) or _day_of(read_save(SLOT_MORNING).get("saveables", {})) != day):
		_write(saveables, SLOT_MORNING)

func _day_of(saveables: Dictionary) -> int:
	var d: Variant = saveables.get("day_night")
	return int((d as Dictionary).get("day", 0)) if d is Dictionary else 0

## Verileri sıralı olarak düğümlere uygular. Sahnede olmayan kimlikler uyarıyla atlanır.
func apply(saveables: Dictionary) -> void:
	var nodes := {}
	for n in get_tree().get_nodes_in_group(Const.GROUP_SAVEABLE):
		if is_instance_valid(n) and n.has_method("get_save_id"):
			nodes[n.get_save_id()] = n
	var ids: Array = saveables.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _order(a) < _order(b))
	for id: String in ids:
		if not nodes.has(id):
			_log("Kayıttaki '%s' sahnede yok, atlandı." % id)
			continue
		if not saveables[id] is Dictionary:
			_log("'%s' verisi geçersiz, atlandı." % id)
			continue
		nodes[id].load_save_data(saveables[id])
	# Kayıtta hiç yer almayan düğümler (eski sürüm kayıtları): isteyen kendi varsayılanını kurar.
	for id: String in nodes:
		if not saveables.has(id) and nodes[id].has_method("on_missing_from_save"):
			nodes[id].on_missing_from_save()

func _order(id: String) -> int:
	for i in LOAD_ORDER.size():
		if id == LOAD_ORDER[i] or (LOAD_ORDER[i].ends_with(":") and id.begins_with(LOAD_ORDER[i])):
			return i
	return LOAD_ORDER.size()

# --- Otomatik kayıt ---
func is_loading() -> bool:
	return _loading

func _is_game_scene() -> bool:
	if not require_main_scene:
		return true
	var cs := get_tree().current_scene
	return cs != null and cs.scene_file_path == game_scene_path

func _can_autosave() -> bool:
	return not _loading and not GameState.is_game_over and _is_game_scene()

## Olay kaynaklı kayıt: art arda yazmayı önlemek için aralık uygular; kayıt çerçeve sonunda yazılır.
func request_autosave(force := false) -> void:
	if not _can_autosave():
		return
	if not force and Time.get_ticks_msec() - _last_save_msec < int(min_autosave_interval_sec * 1000.0):
		return
	_autosave.call_deferred(force)

func _autosave(force: bool) -> void:
	if not _can_autosave():
		return
	if not force and Time.get_ticks_msec() - _last_save_msec < int(min_autosave_interval_sec * 1000.0):
		return
	save_game()

func _on_day_started(day: int) -> void:
	# Gündüz kaydı yüklenirken de bu sinyal yayılır: o anki durum sabah kaydının yerine geçmesin.
	if day > 1 and not _loading:
		_save_morning.call_deferred()

## Sabah kaydı: öteki gün doğumu işleri (yiyecek, yenilenme) bitince, kare sonunda.
func _save_morning() -> void:
	if _can_autosave():
		save_game(SLOT_MORNING)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _can_autosave():
			save_game()

func _log(msg: String) -> void:
	push_warning("[Kayıt] " + msg)
	if DirAccess.make_dir_recursive_absolute(save_dir) != OK:
		return
	var f := FileAccess.open(log_path(), FileAccess.READ_WRITE if FileAccess.file_exists(log_path()) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s %s" % [Time.get_datetime_string_from_system(true), msg])
	f.close()
