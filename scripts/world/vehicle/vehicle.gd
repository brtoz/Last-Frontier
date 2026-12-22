class_name Vehicle
extends Node2D
## Araç (Aşama 6, P; KARARLAR 28, GDD 3.3 ve 7.1). Askerî bölgedeki hurda araç, mühendisin BUILD işiyle
## onarılır (maliyet metal + yakıt). Onarılınca `arac_onarildi` bayrağı konur ve araç yerleşime taşınır.
## Yerleşimdeki araç yalnız gündüz, yakıt harcayarak açık bölgelerden birinin girişine götürür; varış
## noktasında ikinci bir etkileşim (yakıtla) yerleşime geri getirir.
## Etkileşim noktaları (VehiclePoint) `top_level`'dır, dünya koordinatına yerleşir: Wreck (hurda),
## Selector (eski hedef tabelası, R ile gizlendi; hedef yolculuk ekranından seçilir), Drive (yola çık), ReturnPoint (dönüş). Araç düğümü Başlangıç bölgesinin
## içindedir (yerleşimi içeren bölge hiç devre dışı kalmaz), böylece noktalar uzak bölgede de çalışır.
## Arayüz (R) için API: `destinations()`, `fuel_cost(id)`, `can_travel(id)`, `travel_to(id) -> bool`,
## `return_home() -> bool`, `is_repaired()`, `at_home()`, `location`. Bulmak için `Vehicle.find(tree)`.

enum State { BROKEN, REPAIRING, READY }

const GROUP := &"vehicle"
const FLAG_REPAIRED := &"arac_onarildi"
## Yolculuk sinyalinde yerleşime dönüşün kimliği.
const HOME := &"baslangic"

## Hurda aracın dünya x konumu (Askerî bölgesi).
@export var wreck_x := 5350.0
## Onarılan aracın yerleşimdeki dünya x konumu (sol yakın duvarın hemen dışında, batı kampı ile
## Araştırma Masası arasındaki boşluk).
@export var parking_x := -590.0
## Hedef seçme tabelasının dünya x konumu (Çiftlik ile Mühendislik Atölyesi arasındaki boşluk).
## Araçla aynı yerde olamaz: oyuncu en yakın etkileşimi seçer, iki nokta ayrı durmalı.
@export var selector_x := -18.0
## Onarım maliyeti.
@export var repair_cost: Dictionary = {&"metal": 20, &"fuel": 6}
## Onarım işi (işçi saniyesi).
@export var repair_work := 60.0
## Onarım işini alabilecek rol.
@export var repair_role: StringName = Const.ROLE_ENGINEER
## Bu kadar px yol için 1 yakıt (yerleşimden bölge girişine). `vehicle_fuel_cost` çarpanıyla çarpılır.
@export var distance_per_fuel := 1500.0
@export var min_fuel_cost := 1
## Varış noktası bölge sınırından bu kadar içeride (engelin etkileşim alanının dışında).
@export var entrance_margin := 140.0
## Dönüş de yalnız gündüz mü? (Varsayılan: hayır, gece bastırınca da dönülebilir.)
@export var return_needs_day := false

var state: State = State.BROKEN
## Aracın bulunduğu yer: &"" yerleşim, aksi hâlde varış bölgesinin kimliği.
var location: StringName = &""
var job: Job = null
var _dest_index := 0

@onready var _wreck: VehiclePoint = $Wreck
@onready var _selector: VehiclePoint = $Selector
@onready var _drive: VehiclePoint = $Drive
@onready var _return: VehiclePoint = $ReturnPoint
@onready var _work_point: Marker2D = $Wreck/WorkPoint
@onready var _progress_root: Node2D = $Wreck/Progress
@onready var _progress_fill: ColorRect = $Wreck/Progress/Fill
var _progress_width := 0.0

static func find(tree: SceneTree) -> Vehicle:
	return tree.get_first_node_in_group(GROUP) as Vehicle if tree else null

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	_progress_width = _progress_fill.size.x
	for p: Node2D in [_wreck, _selector, _drive, _return]:
		p.top_level = true
	_wreck.global_position = Vector2(wreck_x, 0.0)
	_drive.global_position = Vector2(parking_x, 0.0)
	_selector.global_position = Vector2(selector_x, 0.0)
	_work_point.position = Vector2(-40.0 if wreck_x > 0.0 else 40.0, 0.0)
	EventBus.story_flag_set.connect(_on_story_flag_set)
	EventBus.player_revived.connect(func(_bag_lost: bool) -> void: _bring_home())
	if StoryState.has_flag(FLAG_REPAIRED):
		state = State.READY
	_refresh()

func is_repaired() -> bool:
	return state == State.READY

func at_home() -> bool:
	return location == &""

# --- Onarım ---
func can_repair() -> bool:
	return state == State.BROKEN and ResourceManager.can_afford(_typed(repair_cost))

## Maliyeti öder ve onarım işini panoya koyar. Olmadıysa false.
func start_repair() -> bool:
	if state != State.BROKEN or not ResourceManager.spend(_typed(repair_cost)):
		return false
	_start_job(0.0)
	UnitManager.staff(get_tree(), job)
	return true

func _start_job(work_done: float) -> void:
	job = Job.new(Job.Type.BUILD, _work_point, repair_work)
	job.required_role = repair_role
	job.work_done = clampf(work_done, 0.0, job.work_required)
	job.progressed.connect(_on_job_progressed)
	job.completed.connect(_on_job_completed)
	job.cancelled.connect(_on_job_cancelled)
	state = State.REPAIRING
	JobBoard.post(job)
	_refresh()

func _on_job_progressed(_j: Job, _ratio: float) -> void:
	_refresh()

func _on_job_completed(_j: Job) -> void:
	_disconnect_job()
	_set_ready()

func _on_job_cancelled(_j: Job) -> void:
	_disconnect_job()
	for type in repair_cost:
		ResourceManager.add(StringName(type), int(repair_cost[type]))
	state = State.BROKEN
	_refresh()

func _disconnect_job() -> void:
	if job == null:
		return
	if job.progressed.is_connected(_on_job_progressed):
		job.progressed.disconnect(_on_job_progressed)
		job.completed.disconnect(_on_job_completed)
		job.cancelled.disconnect(_on_job_cancelled)
	job = null

## İşi iade etmeden panodan kaldırır (bayrak dışarıdan konduğunda, kayıt yüklenirken).
func _drop_job() -> void:
	if job == null:
		return
	var j := job
	_disconnect_job()
	JobBoard.cancel(j)

func _set_ready() -> void:
	_drop_job()
	state = State.READY
	location = &""
	StoryState.set_flag(FLAG_REPAIRED)
	_refresh()

func _on_story_flag_set(flag: StringName) -> void:
	if flag == FLAG_REPAIRED and state != State.READY:
		_set_ready()

# --- Yolculuk ---
## Gidilebilecek bölgeler: açık, yerleşimi içermeyen bölgeler; yakından uzağa.
func destinations() -> Array[StringName]:
	var out: Array[StringName] = []
	for r in RegionManager.regions():
		if r.is_unlocked and not r.contains_x(0.0):
			out.append(r.id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return absf(entrance_x(a)) < absf(entrance_x(b)))
	return out

## Bölgenin araçla varılan giriş noktası (yerleşime bakan sınırın biraz içi).
func entrance_x(region_id: StringName) -> float:
	var r := RegionManager.get_region(region_id)
	if r == null:
		return parking_x
	if r.center_x() < 0.0:
		return r.x_max() - entrance_margin
	return r.x_min() + entrance_margin

## Yerleşim ile bölge girişi arasındaki tek yön yakıt maliyeti.
func fuel_cost(region_id: StringName) -> int:
	var dist := absf(entrance_x(region_id) - parking_x)
	var raw := dist / maxf(distance_per_fuel, 1.0) * TechManager.modifier(&"vehicle_fuel_cost")
	return maxi(min_fuel_cost, ceili(raw - 0.0001))

func can_travel(region_id: StringName) -> bool:
	return is_repaired() and at_home() and not DayNightManager.is_night() \
		and destinations().has(region_id) and ResourceManager.get_amount(Const.RES_FUEL) >= fuel_cost(region_id)

## Yakıtı harcar, oyuncuyu bölgenin girişine götürür. Olmadıysa false.
func travel_to(region_id: StringName) -> bool:
	if not can_travel(region_id):
		return false
	if not ResourceManager.spend({Const.RES_FUEL: fuel_cost(region_id)}):
		return false
	location = region_id
	var ex := entrance_x(region_id)
	var inward := -1.0 if ex < 0.0 else 1.0
	_move_player(ex + inward * 24.0)
	_refresh()
	EventBus.vehicle_traveled.emit(region_id)
	return true

func can_return() -> bool:
	return is_repaired() and not at_home() and not (return_needs_day and DayNightManager.is_night()) \
		and ResourceManager.get_amount(Const.RES_FUEL) >= fuel_cost(location)

## Varış noktasından yerleşime döner (yakıtla). Olmadıysa false.
func return_home() -> bool:
	if not can_return():
		return false
	if not ResourceManager.spend({Const.RES_FUEL: fuel_cost(location)}):
		return false
	location = &""
	_move_player(parking_x + 24.0)
	_refresh()
	EventBus.vehicle_traveled.emit(HOME)
	return true

## Düşen lider Karargâh'ta kalkınca uzakta kalan araç da yerleşime döner (yakıt gitmez; yoksa lider araca yürüyerek
## dönmek zorunda kalırdı).
func _bring_home() -> void:
	if at_home():
		return
	location = &""
	_refresh()

## Seçili hedef (etkileşim metniyle seçilir); hedef yoksa &"".
func selected_destination() -> StringName:
	var d := destinations()
	if d.is_empty():
		return &""
	_dest_index = posmod(_dest_index, d.size())
	return d[_dest_index]

func select_next() -> void:
	var d := destinations()
	if d.is_empty():
		return
	_dest_index = posmod(_dest_index + 1, d.size())

func _move_player(x: float) -> void:
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if player == null:
		return
	player.global_position = Vector2(x, player.global_position.y)
	if player is CharacterBody2D:
		(player as CharacterBody2D).velocity = Vector2.ZERO
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()
	RegionManager.refresh()

static func _region_name(region_id: StringName) -> String:
	var data := RegionData.for_id(region_id)
	return TranslationServer.translate(data.display_name) if data and data.display_name != "" else String(region_id)

func _typed(c: Dictionary) -> Dictionary:
	var out := {}
	for type in c:
		out[StringName(type)] = int(c[type])
	return out

# --- Etkileşim noktaları ---
func point_can_interact(kind: VehiclePoint.Kind) -> bool:
	match kind:
		VehiclePoint.Kind.WRECK:
			return state == State.BROKEN
		VehiclePoint.Kind.SELECT:
			# R: hedef tabelası kaldırıldı; hedef, "Sür" noktasının açtığı yolculuk ekranında seçilir.
			return false
		VehiclePoint.Kind.DRIVE:
			return is_repaired() and at_home()
		VehiclePoint.Kind.RETURN:
			return is_repaired() and not at_home()
	return false

func point_prompt(kind: VehiclePoint.Kind) -> String:
	match kind:
		VehiclePoint.Kind.WRECK:
			if state == State.REPAIRING:
				return tr("Hurda araç: onarılıyor (%%%d)") % [int(job.ratio() * 100.0) if job else 0]
			var missing := _missing(_typed(repair_cost))
			if not missing.is_empty():
				return tr("Hurda araç: %s eksik") % BuildingData.format_cost(missing)
			return tr("Onar: Hurda araç (%s)") % BuildingData.format_cost(repair_cost)
		VehiclePoint.Kind.SELECT:
			var d := destinations()
			if d.is_empty():
				return tr("Hedef: açık bölge yok")
			return tr("Hedef: %s (%d/%d) ›") % [_region_name(selected_destination()), _dest_index + 1, d.size()]
		VehiclePoint.Kind.DRIVE:
			if DayNightManager.is_night():
				return tr("Araç: yalnız gündüz")
			var dest := selected_destination()
			if dest == &"":
				return tr("Araç: açık bölge yok")
			if menu_available():
				return tr("Sür: hedef seç")
			var cost := fuel_cost(dest)
			var lack := cost - ResourceManager.get_amount(Const.RES_FUEL)
			if lack > 0:
				return tr("Sür: %s (%d yakıt eksik)") % [_region_name(dest), lack]
			return tr("Sür: %s (%d yakıt)") % [_region_name(dest), cost]
		VehiclePoint.Kind.RETURN:
			if return_needs_day and DayNightManager.is_night():
				return tr("Araç: yalnız gündüz")
			var cost := fuel_cost(location)
			var lack := cost - ResourceManager.get_amount(Const.RES_FUEL)
			if lack > 0:
				return tr("Dön: Yerleşim (%d yakıt eksik)") % lack
			return tr("Dön: Yerleşim (%d yakıt)") % cost
	return ""

## Noktanın basılı tutarak ödenen bedeli (engel varsa ya da yolculuk ekranı açılacaksa boş).
func point_cost(kind: VehiclePoint.Kind) -> Dictionary:
	match kind:
		VehiclePoint.Kind.WRECK:
			return _typed(repair_cost) if state == State.BROKEN else {}
		VehiclePoint.Kind.DRIVE:
			if menu_available() or DayNightManager.is_night() or selected_destination() == &"":
				return {}
			return {Const.RES_FUEL: fuel_cost(selected_destination())}
		VehiclePoint.Kind.RETURN:
			if at_home() or (return_needs_day and DayNightManager.is_night()):
				return {}
			return {Const.RES_FUEL: fuel_cost(location)}
	return {}

func point_title(kind: VehiclePoint.Kind) -> String:
	match kind:
		VehiclePoint.Kind.WRECK:
			return tr("Onar: Hurda araç")
		VehiclePoint.Kind.DRIVE:
			return tr("Sür: %s") % _region_name(selected_destination())
		VehiclePoint.Kind.RETURN:
			return tr("Dön: Yerleşim")
	return point_prompt(kind)

## Noktanın eylemini yapar. Kaynak yetmediği için yapılamadıysa false (nokta reddeder).
func point_interact(kind: VehiclePoint.Kind) -> bool:
	match kind:
		VehiclePoint.Kind.WRECK:
			return start_repair()
		VehiclePoint.Kind.SELECT:
			select_next()
		VehiclePoint.Kind.DRIVE:
			# R: yolculuk ekranı varsa hedef orada seçilir; yoksa (arayüzsüz sahne) seçili hedefe gider.
			if menu_available():
				EventBus.vehicle_menu_requested.emit(self)
			else:
				return travel_to(selected_destination())
		VehiclePoint.Kind.RETURN:
			return return_home()
	return true

## Yolculuk ekranı (R) dinliyor mu.
func menu_available() -> bool:
	return not EventBus.vehicle_menu_requested.get_connections().is_empty()

func _missing(cost: Dictionary) -> Dictionary:
	var out := {}
	for type in cost:
		var lack := int(cost[type]) - ResourceManager.get_amount(type)
		if lack > 0:
			out[type] = lack
	return out

# --- Görünüm ---
func _refresh() -> void:
	if not is_node_ready():
		return
	_set_point(_wreck, state != State.READY, state == State.BROKEN)
	_progress_root.visible = state == State.REPAIRING
	if job:
		_progress_fill.size.x = _progress_width * job.ratio()
	var home := is_repaired() and at_home()
	_set_point(_drive, home, home)
	_set_point(_selector, false, false)
	var away := is_repaired() and not at_home()
	if away:
		_return.global_position = Vector2(entrance_x(location), 0.0)
	_set_point(_return, away, away)

func _set_point(p: Area2D, shown: bool, interactive: bool) -> void:
	p.visible = shown
	p.set_deferred("monitorable", interactive)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "vehicle"

func get_save_data() -> Dictionary:
	var d := {"state": int(state), "location": String(location), "dest": _dest_index}
	if state == State.REPAIRING and job:
		d["work_done"] = job.work_done
	return d

func load_save_data(data: Dictionary) -> void:
	_drop_job()
	_dest_index = int(data.get("dest", 0))
	location = &""
	match int(data.get("state", State.BROKEN)):
		State.READY:
			state = State.READY
			StoryState.set_flag(FLAG_REPAIRED)
			var loc := StringName(String(data.get("location", "")))
			if loc != &"" and RegionManager.get_region(loc) != null:
				location = loc
		State.REPAIRING:
			_start_job(float(data.get("work_done", 0.0)))
		_:
			state = State.READY if StoryState.has_flag(FLAG_REPAIRED) else State.BROKEN
	_refresh()
