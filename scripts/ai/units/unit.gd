class_name Unit
extends CharacterBody2D
## Yerleşimin birliği (GDD 6). Rolü (işçi/asker) çalışma anında değişebilir; sahne: scenes/units/unit.tscn.
## Katman 3 (units), maske yalnızca 1 (world): duvarların içinden geçer.
##
## Durumlar (GDD 6.5): IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD.
## İşçi:
##   Gündüz JobBoard'dan en yakın BUILD işini alır, hedefe yürür (MOVING), çalışır (WORKING).
##   İş yoksa yerleşim merkezine döner (RETURNING) ve bekler (IDLE).
##   Gece işi bırakır (JobBoard.release) ve merkeze döner; gündüz işi yeniden alır.
## Asker:
##   Menzildeki en yakın zombiye ateş eder (FIGHTING). Gece UnitManager'ın verdiği savunma noktasında
##   durur (DEFENDING); fark ettiği zombiyi menzile almak için savunma hattı içinde yer değiştirir.
##   Gündüz merkez çevresinde devriye gezer (MOVING / IDLE).
## Ölünce işini bırakır, EventBus.unit_died yayar ve kendini siler (GDD 6.6).

signal state_changed(state: State)

enum State { IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD }

const ZOMBIE_GROUPS: Array[StringName] = [Const.GROUP_ZOMBIES]
## Ölü birliğin silinmeden önce görünür kalma süresi (sn).
const DEATH_LINGER_SEC := 0.4
## Atış izinin görünme süresi (sn).
const TRACER_SEC := 0.06

@export var stats: UnitStats
@export var role: StringName = Const.ROLE_WORKER
## Yerleşim merkezi; işçiler burada bekler, askerler çevresinde devriye gezer.
var settlement_x := 0.0
## Merkezde bekleme konumunun kişisel kayması (birlikler üst üste durmasın).
var home_offset := 0.0
## Gece savunma noktası (UnitManager atar). NAN: merkezdeki bekleme konumu.
var defend_x := NAN
## Savunma hattının dış sınırı (duvarın iç tarafı). Asker bunun dışına çıkmaz. NAN: defend_x.
var front_x := NAN

var state: State = State.IDLE
## İşçinin elindeki iş (yoksa null).
var job: Job = null
## Askerin hedeflediği zombi (yoksa null).
var target: Node2D = null

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _job_poll := 0.0
var _patrol_dir := 1.0
var _patrol_wait := 0.0
var _tracer_left := 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var attack: AttackComponent = $AttackComponent
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Node2D = $Visual
@onready var _body: Polygon2D = $Visual/Body
@onready var _helmet: Polygon2D = $Visual/Helmet
@onready var _tracer: Line2D = $Tracer

func _ready() -> void:
	add_to_group(Const.GROUP_UNITS)
	collision_layer = Const.layer_bit(Const.LAYER_UNITS)
	collision_mask = Const.layer_bit(Const.LAYER_WORLD) | Const.layer_bit(Const.LAYER_OBSTACLES)
	if stats == null:
		stats = UnitStats.new()
	health.max_health = stats.max_health
	health.health = stats.max_health
	attack.configure(stats.damage, stats.attack_range, stats.attack_cooldown)
	attack.attacked.connect(_on_attacked)
	health.died.connect(_die)
	_tracer.visible = false
	_patrol_dir = 1.0 if home_offset >= 0.0 else -1.0
	_apply_role()

func _process(delta: float) -> void:
	if _tracer_left > 0.0:
		_tracer_left -= delta
		if _tracer_left <= 0.0:
			_tracer.visible = false

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y += _gravity * delta
	else:
		velocity.y = 0.0
	if GameState.is_game_over:
		velocity.x = 0.0
		_set_state(State.IDLE)
	elif role == Const.ROLE_SOLDIER:
		_think_soldier(delta)
	else:
		_think_worker(delta)
	move_and_slide()

# --- Rol ---
func is_alive() -> bool:
	return state != State.DEAD and not is_queued_for_deletion()

## Rolü değiştirir; işçinin işi varsa bırakılır. EventBus.unit_role_changed yayar.
func set_role(new_role: StringName) -> void:
	if new_role == role or not is_alive():
		return
	_drop_job()
	role = new_role
	target = null
	_patrol_wait = 0.0
	_apply_role()
	_set_state(State.IDLE)
	EventBus.unit_role_changed.emit(self, role)

func _apply_role() -> void:
	if not is_node_ready():
		return
	var soldier := role == Const.ROLE_SOLDIER
	attack.enabled = soldier
	var size := stats.soldier_body_size if soldier else stats.worker_body_size
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y * 0.5)
	var hw := size.x * 0.5
	var h := size.y
	_body.polygon = PackedVector2Array([Vector2(-hw, -h + 6), Vector2(hw, -h + 6), Vector2(hw, 0), Vector2(-hw, 0)])
	_body.color = stats.soldier_color if soldier else stats.worker_color
	_helmet.polygon = PackedVector2Array([Vector2(-hw, -h), Vector2(hw, -h), Vector2(hw, -h + 6), Vector2(-hw, -h + 6)])
	_helmet.color = stats.soldier_helmet_color if soldier else stats.worker_helmet_color

# --- İşçi ---
func _think_worker(delta: float) -> void:
	if DayNightManager.is_night():
		_drop_job()
		_go_home()
		return
	if job != null and not _job_valid():
		_drop_job()
	if job == null:
		_job_poll -= delta
		if _job_poll <= 0.0:
			_job_poll = stats.job_poll_interval
			_take_job(JobBoard.claim_nearest(self, global_position, [Job.Type.BUILD]))
	if job == null:
		_go_home()
		return
	var tx := job.target.global_position.x
	if absf(tx - global_position.x) <= stats.work_reach:
		velocity.x = 0.0
		_set_state(State.WORKING)
		job.add_work(delta * stats.work_speed)
	else:
		_move_to(tx, State.MOVING)

func _job_valid() -> bool:
	return job != null and not job.is_done and job.worker == self and is_instance_valid(job.target)

func _take_job(j: Job) -> void:
	if j == null:
		return
	job = j
	job.completed.connect(_on_job_ended)
	job.cancelled.connect(_on_job_ended)

## İşi bırakır; iş bitmediyse panoda yeniden alınabilir olur.
func _drop_job() -> void:
	if job == null:
		return
	var j := job
	job = null
	if j.completed.is_connected(_on_job_ended):
		j.completed.disconnect(_on_job_ended)
		j.cancelled.disconnect(_on_job_ended)
	if not j.is_done and j.worker == self:
		JobBoard.release(j)

func _on_job_ended(_j: Job) -> void:
	_drop_job()
	_job_poll = 0.0

func _home_x() -> float:
	return settlement_x + home_offset

func _go_home() -> void:
	if not _move_to(_home_x(), State.RETURNING):
		_set_state(State.IDLE)

# --- Asker ---
func _think_soldier(delta: float) -> void:
	var night := DayNightManager.is_night()
	target = Targeting.nearest_in_groups(get_tree(), ZOMBIE_GROUPS, global_position,
			stats.detect_range if night else attack.attack_range, true, self)
	if target != null:
		_face(target.global_position.x)
		if attack.is_in_range(target):
			velocity.x = 0.0
			_set_state(State.FIGHTING)
			attack.try_attack(target)
			return
		# Gece: menzile girmek için savunma hattı içinde ilerle.
		var lim := _defense_limits()
		_set_state(State.FIGHTING)
		if not _move_to(clampf(target.global_position.x, lim.x, lim.y), State.FIGHTING):
			velocity.x = 0.0
		return
	if night:
		if not _move_to(_defend_anchor(), State.DEFENDING):
			_set_state(State.DEFENDING)
	else:
		_patrol(delta)

func _defend_anchor() -> float:
	return _home_x() if is_nan(defend_x) else defend_x

## Askerin gece hareket edebileceği x aralığı: dış sınır (duvarın içi) ile savunma noktasının
## yerleşime doğru `leash` kadar ötesi arası.
func _defense_limits() -> Vector2:
	var anchor := _defend_anchor()
	var front := anchor if is_nan(front_x) else front_x
	var inward := signf(settlement_x - anchor)
	if inward == 0.0:
		return Vector2(anchor - stats.leash, anchor + stats.leash)
	var inner := anchor + inward * stats.leash
	return Vector2(minf(front, inner), maxf(front, inner))

func _patrol(delta: float) -> void:
	if _patrol_wait > 0.0:
		_patrol_wait -= delta
		velocity.x = 0.0
		_set_state(State.IDLE)
		return
	var goal := _home_x() + _patrol_dir * stats.patrol_radius
	if not _move_to(goal, State.MOVING):
		_patrol_dir = -_patrol_dir
		_patrol_wait = stats.patrol_pause
		_set_state(State.IDLE)

func _on_attacked(t: Node, _damage: float) -> void:
	var t2 := t as Node2D
	if t2 == null:
		return
	var from := Vector2(0, -stats.soldier_body_size.y * 0.6)
	_tracer.points = PackedVector2Array([from, to_local(t2.global_position + Vector2(0, -14))])
	_tracer.default_color = stats.tracer_color
	_tracer.visible = true
	_tracer_left = TRACER_SEC

# --- Hareket ---
## x'e doğru yürür ve true döner; zaten oradaysa durur ve false döner.
func _move_to(x: float, moving_state: State) -> bool:
	var dx := x - global_position.x
	if absf(dx) <= stats.arrive_tolerance:
		velocity.x = 0.0
		return false
	velocity.x = signf(dx) * stats.move_speed
	_face(x)
	_set_state(moving_state)
	return true

func _face(x: float) -> void:
	var dx := x - global_position.x
	if dx != 0.0:
		_visual.scale.x = signf(dx)

func _set_state(s: State) -> void:
	if state == s:
		return
	state = s
	state_changed.emit(s)

# --- Ölüm ---
func _die() -> void:
	if state == State.DEAD:
		return
	_set_state(State.DEAD)
	_drop_job()
	target = null
	velocity = Vector2.ZERO
	attack.enabled = false
	remove_from_group(Const.GROUP_UNITS)
	_shape.set_deferred("disabled", true)
	_visual.modulate = Color(0.4, 0.4, 0.4, 0.7)
	EventBus.unit_died.emit(self)
	get_tree().create_timer(DEATH_LINGER_SEC).timeout.connect(queue_free)

## Kayıt yüklenirken sinyal yaymadan kaldırılır.
func remove_silently() -> void:
	_drop_job()
	state = State.DEAD
	remove_from_group(Const.GROUP_UNITS)
	queue_free()
