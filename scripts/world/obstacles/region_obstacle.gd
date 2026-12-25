class_name RegionObstacle
extends Interactable
## Kilitli bir bölgenin girişini kesen engel (GDD 3.3): yol üzerindeki enkaz, yıkık köprü.
## `Blocker` (katman 7, StaticBody2D) oyuncu ve birlikleri durdurur, zombiler geçer.
## Oyuncu etkileşince maliyet ödenir ve JobBoard'a CLEAR işi ilan edilir; iş bitince engel
## kalkar, `RegionManager.unlock(region_id)` ve `EventBus.obstacle_cleared` çağrılır.
## Temizlenen engel silinmez, gizlenir (kayıt durumu geri yükleyebilsin).
## Aşama 6 (P): `required_flag` doluysa engel o hikâye bayrağı (StoryState) konana kadar kilitlidir:
## etkileşim `locked_hint` ipucunu gösterir, maliyet alınmaz, iş açılmaz. `required_role` doluysa CLEAR
## işini yalnız o roldeki birlik alır (ör. kilitli kapı için mühendis). `work_required <= 0` olan engel
## ödeme yapılınca (ya da bayrakla) anında açılır (ör. anahtar kartla açılan kapı).

enum State { INTACT, CLEARING, CLEARED }

## Açacağı bölgenin kimliği (Region.id).
@export var region_id: StringName = &""
## Görünen ad (prompt metinleri için), ör. "Enkaz".
@export var display_name := "Engel"  # i18n
## Etkileşimdeki fiil, ör. "Temizle", "Onar".
@export var action_verb := "Temizle"  # i18n
## Maliyet: {"wood": 8}
@export var cost: Dictionary = {}
## Temizlenmesi için gereken iş (işçi saniyesi).
@export var work_required := 15.0
## Hikâye bayrağı şartı (StoryState). Boşsa şart yok.
@export var required_flag: StringName = &""
## Bayrak yokken gösterilen ipucu, ör. "Kilitli kapı: anahtar kart gerekli". Boşsa "<ad>: kilitli".
@export var locked_hint := ""
## Boş değilse CLEAR işini yalnız bu roldeki birlik alır (Job.required_role), ör. &"engineer".
@export var required_role: StringName = &""
## GDD 3.3: boş değilse bu araştırma (ResearchManager) tamamlanana kadar engel kilitlidir.
@export var required_research: StringName = &""
## İşçiler CLEAR işini alana kadar (J): iş, sahipsizken kendiliğinden ilerler.
@export var debug_auto_clear := false
## Yerleşimden uzak engel: işçi yolda işi bırakmaz (`Job.keep_worker`), gece yarım kalan iş sabah yeniden bir köylüye
## verilir. Yoksa işçiler yakındaki onarımlara dönüyor, ödenen engel günlerce açılmıyordu.
@export var keep_worker := false
## Otomatik temizlemede saniyedeki iş miktarı.
@export var debug_clear_speed := 1.0
## Kayıt kimliği; boşsa düğüm adı kullanılır.
@export var obstacle_id := ""
## İşçinin durduğu nokta engelin yerleşim tarafında, merkezden bu kadar uzakta (px).
@export var work_offset := 32.0

## Sahipsiz kalan uzak iş (`keep_worker`) için bu aralıkla (sn) köylü aranır.
const STAFF_INTERVAL := 0.5

var state: State = State.INTACT
var job: Job = null
var _staff_left := 0.0

@onready var _blocker: StaticBody2D = $Blocker
@onready var _blocker_shape: CollisionShape2D = $Blocker/CollisionShape2D
@onready var _work_point: Marker2D = $WorkPoint
@onready var _visual: Node2D = $Visual
@onready var _progress_root: Node2D = $Progress
@onready var _progress_fill: ColorRect = $Progress/Fill
var _progress_width := 0.0

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_OBSTACLES)
	add_to_group(Const.GROUP_SAVEABLE)
	_blocker.collision_layer = Const.layer_bit(Const.LAYER_OBSTACLES)
	_blocker.collision_mask = 0
	_progress_width = _progress_fill.size.x
	EventBus.day_started.connect(func(_d: int) -> void: _staff_far_job())
	_set_state(state)

func _process(delta: float) -> void:
	if state != State.CLEARING or job == null or job.is_claimed():
		return
	if debug_auto_clear:
		job.add_work(delta * debug_clear_speed)
	elif keep_worker:
		_staff_left -= delta
		if _staff_left <= 0.0:
			_staff_left = STAFF_INTERVAL
			_staff_far_job()

## Sabah, köylüler onarımlara dağılmadan önce; yetişmezse (yaralı köylü, yüklenen kayıt) biri boşa çıkınca.
func _staff_far_job() -> void:
	if keep_worker and state == State.CLEARING and job != null and not job.is_claimed():
		UnitManager.staff(get_tree(), job)

func is_cleared() -> bool:
	return state == State.CLEARED

## Hikâye bayrağı eksik olduğu için kilitli mi?
func is_locked() -> bool:
	return (required_flag != &"" and not StoryState.has_flag(required_flag)) or needs_research()

## Gerekli araştırma henüz yapılmadı mı?
func needs_research() -> bool:
	return required_research != &"" and is_inside_tree() \
			and not ResearchManager.is_research_done(get_tree(), required_research)

## İşçinin yürüyeceği nokta (yerleşim tarafında).
func get_work_point() -> Marker2D:
	return _work_point

# --- Etkileşim ---
func can_interact(_actor: Node) -> bool:
	# Yetersiz kaynakta da true: prompt eksiği söyler, _on_interact reddeder (`deny`).
	return state == State.INTACT

func get_prompt() -> String:
	match state:
		State.CLEARING:
			return tr("%s: çalışılıyor (%%%d)") % [tr(display_name), int(job.ratio() * 100.0) if job else 0]
		State.CLEARED:
			return tr(display_name)
	if required_flag != &"" and not StoryState.has_flag(required_flag):
		return tr(locked_hint) if locked_hint != "" else tr("%s: kilitli") % tr(display_name)
	if needs_research():
		return tr("%s: %s araştırması gerekli") % [tr(display_name), ResearchManager.title_of(get_tree(), required_research)]
	var missing := missing_resources()
	if not missing.is_empty():
		return tr("%s: %s eksik") % [tr(display_name), BuildingData.format_cost(missing)]
	if cost.is_empty():
		return get_title()
	return "%s (%s)" % [get_title(), BuildingData.format_cost(cost)]

func locked_research() -> String:
	if state != State.INTACT or not needs_research() or (required_flag != &"" and not StoryState.has_flag(required_flag)):
		return ""
	return ResearchManager.title_of(get_tree(), required_research)

func missing_resources() -> Dictionary:
	var out := {}
	for type in cost:
		var lack := int(cost[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out

func _on_interact(_actor: Node) -> void:
	if state != State.INTACT:
		return
	if is_locked() or not ResourceManager.spend(typed_cost(cost)):
		deny()
		return
	if work_required <= 0.0:
		_clear_obstacle(true)
		return
	_start_job(0.0)
	UnitManager.staff(get_tree(), job)

func pay_cost(_actor: Node) -> Dictionary:
	return typed_cost(cost) if state == State.INTACT and not is_locked() else {}

func get_title() -> String:
	return "%s: %s" % [tr(action_verb), tr(display_name)]

# --- İş ---
func _start_job(work_done: float) -> void:
	_place_work_point()
	job = Job.new(Job.Type.CLEAR, _work_point, work_required)
	job.required_role = required_role
	job.keep_worker = keep_worker
	job.work_done = clampf(work_done, 0.0, job.work_required)
	job.progressed.connect(_on_job_progressed)
	job.completed.connect(_on_job_completed)
	job.cancelled.connect(_on_job_cancelled)
	_set_state(State.CLEARING)
	JobBoard.post(job)

## Çalışma noktasını engelin yerleşime (x = 0) bakan yanına koyar.
func _place_work_point() -> void:
	var side := -1.0 if global_position.x > 0.0 else 1.0
	_work_point.position = Vector2(side * work_offset, 0.0)

func _on_job_progressed(_j: Job, _ratio: float) -> void:
	_refresh_visual()

func _on_job_completed(_j: Job) -> void:
	_disconnect_job()
	_clear_obstacle(true)

## İş panodan iptal edilirse maliyet iade edilir, engel yerinde kalır.
func _on_job_cancelled(_j: Job) -> void:
	_disconnect_job()
	for type in cost:
		ResourceManager.add(StringName(type), int(cost[type]))
	_set_state(State.INTACT)

func _clear_obstacle(announce: bool) -> void:
	_set_state(State.CLEARED)
	if region_id != &"":
		RegionManager.unlock(region_id)
	if announce:
		EventBus.obstacle_cleared.emit(self)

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
	var cleared := s == State.CLEARED
	_blocker_shape.set_deferred("disabled", cleared)
	set_deferred("monitorable", s == State.INTACT)
	_refresh_visual()

func _refresh_visual() -> void:
	if not is_node_ready():
		return
	_visual.visible = state != State.CLEARED
	_progress_root.visible = state == State.CLEARING
	if job:
		_progress_fill.size.x = _progress_width * job.ratio()

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "obstacle:" + (obstacle_id if obstacle_id != "" else String(name))

func get_save_data() -> Dictionary:
	var d := {"state": int(state)}
	if state == State.CLEARING and job:
		d["work_done"] = job.work_done
	return d

func load_save_data(data: Dictionary) -> void:
	if job:
		var j := job
		_disconnect_job()
		JobBoard.cancel(j)
	match int(data.get("state", State.INTACT)):
		State.CLEARING:
			_start_job(float(data.get("work_done", 0.0)))
		State.CLEARED:
			_clear_obstacle(false)
		_:
			_set_state(State.INTACT)
