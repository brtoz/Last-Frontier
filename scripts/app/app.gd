extends Node
## Uygulama katmanı (autoload `App`, GDD 17.5): sahne geçişleri (ana menü ↔ oyun), Android yaşam döngüsü
## (arka plana alınınca duraklat + otomatik kaydet) ve geri tuşu. Oyun mantığına karışmaz.

const MENU_SCENE := "res://scenes/ui/menu/main_menu.tscn"
const GAME_SCENE := "res://scenes/world/test_map.tscn"

## Testlerde false: sahne değiştirilmez, yalnızca `last_request` yazılır.
var scene_change_enabled := true
## Son sahne/uygulama isteği: &"new_game", &"continue", &"main_menu", &"quit".
var last_request: StringName = &""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Geri tuşu uygulamayı kendiliğinden kapatmasın; `NOTIFICATION_WM_GO_BACK_REQUEST` bize gelir.
	get_tree().set_quit_on_go_back(false)
	_sync_scene_flags.call_deferred()

# --- Sahne geçişleri ---
func start_new_game() -> void:
	last_request = &"new_game"
	SaveManager.delete_save()
	_reset_game_state()
	_enter_game_flags(true)
	get_tree().paused = false
	if scene_change_enabled:
		_change_scene(GAME_SCENE)
		AudioManager.set_music(&"day")

## Kayıt varsa oyuna geçer ve kaydı yükler. Kayıt yoksa false.
func continue_game() -> bool:
	if not SaveManager.has_save():
		return false
	last_request = &"continue"
	_enter_game_flags(true)
	get_tree().paused = false
	if not scene_change_enabled:
		return true
	_change_scene(GAME_SCENE)
	await get_tree().process_frame
	await get_tree().process_frame
	var ok: bool = await SaveManager.load_game()
	AudioManager.set_music(&"night" if DayNightManager.is_night() else &"day")
	return ok

func go_main_menu() -> void:
	last_request = &"main_menu"
	get_tree().paused = false
	_enter_game_flags(false)
	if scene_change_enabled:
		_change_scene(MENU_SCENE)

## Sahne kare sonunda değişir: basılan düğme kendi dokunuşu işlenirken ağaçtan çıkarsa motor hata yazar.
func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file.call_deferred(path)

func quit_game() -> void:
	last_request = &"quit"
	if scene_change_enabled:
		get_tree().quit()

func _reset_game_state() -> void:
	GameState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	JobBoard.reset()
	RegionManager.reset()
	StoryState.reset()
	TechManager.reset()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()

## Ana sahne artık menü olduğundan SaveManager "ana sahne = oyun sahnesi" varsayımı bozulur:
## oyundayken otomatik kayda izin ver, menüdeyken verme (boş dünyayı kaydın üstüne yazmasın).
func _enter_game_flags(in_game: bool) -> void:
	SaveManager.require_main_scene = not in_game

func _sync_scene_flags() -> void:
	var cs := get_tree().current_scene
	if cs != null and cs.scene_file_path == GAME_SCENE:
		SaveManager.require_main_scene = false

func in_game() -> bool:
	var cs := get_tree().current_scene
	return cs != null and pause_menu() != null

# --- Pencere arama ---
func pause_menu() -> PauseMenu:
	return get_tree().get_first_node_in_group(PauseMenu.GROUP) as PauseMenu

func main_menu() -> MainMenu:
	return get_tree().get_first_node_in_group(MainMenu.GROUP) as MainMenu

func _ui_node(node_name: String) -> Node:
	var cs := get_tree().current_scene
	return cs.get_node_or_null("UI/" + node_name) if cs != null else null

# --- Android yaşam döngüsü ---
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			on_app_backgrounded()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			handle_back()

## Uygulama arka plana alındı: oyundaysak duraklat ve kaydet. Geri gelince duraklatma menüsü açık kalır.
func on_app_backgrounded() -> void:
	var pm := pause_menu()
	if pm == null or GameState.is_game_over:
		return
	pm.open()
	SaveManager.request_autosave(true)

func _unhandled_input(event: InputEvent) -> void:
	# Masaüstünde Esc oyunda zaten `open_menu` (yönetim ekranı); yalnızca menüdeyken geri say.
	if event.is_action_pressed(&"ui_cancel") and main_menu() != null:
		handle_back()
		get_viewport().set_input_as_handled()

# --- Geri tuşu ---
## Android geri tuşu: açık pencereyi kapatır, yoksa oyunda duraklatma menüsünü açar; ana menüde çıkış onayı sorar.
## Dönüş: yapılan işin adı (`&"none"`: bir şey yapılmadı).
func handle_back() -> StringName:
	var mm := main_menu()
	if mm != null:
		return mm.handle_back()
	var pm := pause_menu()
	if pm == null:
		return &"none"
	if GameState.is_game_over:
		return &"none"
	# Ara sahne açıksa geri tuşu onu geçer (B2 isteği).
	var cs := get_tree().get_first_node_in_group(&"cutscene_player") as CutscenePlayer
	if cs != null and cs.is_playing():
		cs.skip()
		return &"skipped_cutscene"
	var ending := _ui_node("EndingScreen")
	if ending != null and ending.has_method("is_shown") and ending.is_shown():
		return &"none"
	if pm.is_open():
		var ss := pm.settings_screen()
		if ss.is_open():
			ss.close()
			return &"closed_settings"
		pm.close()
		return &"closed_pause"
	var vm := _ui_node("VehicleMenu")
	if vm != null and vm.has_method("is_open") and vm.is_open():
		vm.close()
		return &"closed_vehicle"
	var mgmt := _ui_node("ManagementMenu")
	if mgmt != null and mgmt.has_method("is_open") and mgmt.is_open():
		mgmt.close()
		return &"closed_management"
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg is DialogueBox and (dlg as DialogueBox).is_blocking():
		return &"none"
	pm.open()
	return &"opened_pause"
