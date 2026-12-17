class_name BuildSite
extends Interactable
## Sabit inşa noktası (GDD 8.1). Oyuncu etkileşince maliyet ödenir, JobBoard'a BUILD işi
## ilan edilir; iş bitince bina oluşur. Bina yıkılınca nokta yeniden kullanılabilir olur.

enum State { EMPTY, BUILDING, BUILT }

## Kurulacak bina (data/buildings/*.tres).
@export var building_data: BuildingData
## D (işçiler) gelene kadar: iş, sahipsizken kendiliğinden ilerler.
@export var debug_auto_build := false
## Otomatik inşada saniyedeki iş miktarı.
@export var debug_build_speed := 1.0
## İşçiler PRODUCE işini almıyorken (J gelene kadar): üretim binasının sahipsiz yuvaları gündüz
## kendiliğinden çalışır (ProductionBuilding.debug_auto_produce).
@export var debug_auto_produce := false
## Otomatik üretimde yuva başına saniyedeki iş.
@export var debug_produce_speed := 1.0
## Kayıt kimliği; boşsa düğüm adı kullanılır. Haritadaki her noktada benzersiz olmalı.
@export var site_id := ""

var state: State = State.EMPTY
var job: Job = null
var building: Building = null

@onready var _progress_root: Node2D = $Progress
@onready var _progress_fill: ColorRect = $Progress/Fill
@onready var _marker: Node2D = $Marker
var _progress_width := 0.0

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_BUILD_SITES)
	add_to_group(Const.GROUP_SAVEABLE)
	_progress_width = _progress_fill.size.x
	_refresh_visual()

func _process(delta: float) -> void:
	if debug_auto_build and state == State.BUILDING and job and not job.is_claimed():
		job.add_work(delta * debug_build_speed)

# --- Etkileşim ---
func can_interact(_actor: Node) -> bool:
	# Yetersiz kaynakta da true: prompt eksiği söyler, _on_interact bir şey yapmaz.
	return state == State.EMPTY and building_data != null

func get_prompt() -> String:
	if building_data == null:
		return "?"
	match state:
		State.BUILDING:
			return "%s inşa ediliyor (%%%d)" % [building_data.display_name, int(job.ratio() * 100.0) if job else 0]
		State.BUILT:
			return building_data.display_name
	if not building_data.prerequisite_met(get_tree()):
		return "%s: %s gerekli" % [building_data.display_name, building_data.prerequisite.display_name]
	var missing := building_data.missing_resources()
	if not missing.is_empty():
		return "%s: %s eksik" % [building_data.display_name, BuildingData.format_cost(missing)]
	return "İnşa et: %s (%s)" % [building_data.display_name, BuildingData.format_cost(building_data.cost)]

func _on_interact(_actor: Node) -> void:
	if state != State.EMPTY or building_data == null:
		return
	if not building_data.prerequisite_met(get_tree()):
		return
	if not ResourceManager.spend(building_data.cost):
		return
	_start_job(0.0)
	EventBus.construction_started.emit(self)

# --- İnşaat ---
func _start_job(work_done: float) -> void:
	job = Job.new(Job.Type.BUILD, self, building_data.work_required)
	job.work_done = clampf(work_done, 0.0, job.work_required)
	job.required_role = building_data.builder_role
	job.progressed.connect(_on_job_progressed)
	job.completed.connect(_on_job_completed)
	job.cancelled.connect(_on_job_cancelled)
	_set_state(State.BUILDING)
	JobBoard.post(job)

func _on_job_progressed(_j: Job, _ratio: float) -> void:
	_refresh_visual()

func _on_job_completed(_j: Job) -> void:
	job = null
	_spawn_building(-1.0)
	EventBus.building_completed.emit(building)

## İş panodan iptal edilirse (JobBoard.cancel) maliyet iade edilir ve nokta boşalır.
func _on_job_cancelled(_j: Job) -> void:
	_disconnect_job()
	_refund_cost()
	_set_state(State.EMPTY)

func _refund_cost() -> void:
	for type in building_data.cost:
		ResourceManager.add(StringName(type), int(building_data.cost[type]))

## health < 0: tam can. state: binanın kendi kayıt verisi (üretim ilerlemesi vb.).
func _spawn_building(health: float, building_state: Dictionary = {}) -> void:
	building = building_data.scene.instantiate() as Building
	building.setup(building_data, self)
	if building is ProductionBuilding:
		building.debug_auto_produce = debug_auto_produce
		building.debug_produce_speed = debug_produce_speed
	building.name = "%s_%s" % [building_data.id, get_save_id().replace(":", "_")]
	_buildings_container().add_child(building)
	building.global_position = global_position
	if health >= 0.0:
		building.health.set_health(health)
	if not building_state.is_empty() and building.has_method("apply_state_data"):
		building.apply_state_data(building_state)
	building.destroyed.connect(_on_building_destroyed)
	_set_state(State.BUILT)

func _on_building_destroyed(_b: Building) -> void:
	building = null
	_set_state(State.EMPTY)

func _buildings_container() -> Node:
	var scene := get_tree().current_scene
	if scene:
		var c := scene.get_node_or_null("Buildings")
		if c:
			return c
	return get_parent()

func _disconnect_job() -> void:
	if job == null:
		return
	if job.progressed.is_connected(_on_job_progressed):
		job.progressed.disconnect(_on_job_progressed)
		job.completed.disconnect(_on_job_completed)
		job.cancelled.disconnect(_on_job_cancelled)
	job = null

func _set_state(s: State) -> void:
	state = s
	# Yalnızca boşken oyuncunun etkileşim alanında görünür.
	set_deferred("monitorable", s == State.EMPTY)
	_refresh_visual()

func _refresh_visual() -> void:
	if not is_node_ready():
		return
	_progress_root.visible = state == State.BUILDING
	_marker.visible = state != State.BUILT
	if job:
		_progress_fill.size.x = _progress_width * job.ratio()

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "build_site:" + (site_id if site_id != "" else String(name))

func get_save_data() -> Dictionary:
	var d := {"state": int(state)}
	if state == State.BUILDING and job:
		d["work_done"] = job.work_done
	elif state == State.BUILT and is_instance_valid(building):
		d["health"] = building.health.health
		if building.has_method("get_state_data"):
			d["building"] = building.get_state_data()
	return d

func load_save_data(data: Dictionary) -> void:
	_clear()
	match int(data.get("state", State.EMPTY)):
		State.BUILDING:
			_start_job(float(data.get("work_done", 0.0)))
		State.BUILT:
			var bs: Variant = data.get("building", {})
			_spawn_building(float(data.get("health", building_data.max_health)), bs if bs is Dictionary else {})
		_:
			_set_state(State.EMPTY)

## Mevcut işi ve binayı kaynak iadesi/sinyal olmadan kaldırır.
func _clear() -> void:
	if job:
		var j := job
		_disconnect_job()
		JobBoard.cancel(j)
	if is_instance_valid(building):
		building.destroyed.disconnect(_on_building_destroyed)
		building.queue_free()
	building = null
	_set_state(State.EMPTY)
