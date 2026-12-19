class_name Unit
extends CharacterBody2D
## Yerleşimin birliği (GDD 6). Rolü çalışma anında değişebilir; sahne: scenes/units/unit.tscn.
## Katman 3 (units), maske 1 (world) + 7 (obstacles): duvarların içinden geçer, bölge engelinde durur.
##
## Durumlar (GDD 6.5): IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD, INJURED.
## İşçi (ve mühendis):
##   Gündüz JobBoard'dan iş alır; öncelik `stats.job_priority` (BUILD > REPAIR > CLEAR > PRODUCE).
##   Daha öncelikli bir iş açılırsa elindekini bırakıp ona geçer (PRODUCE hiç bitmez).
##   Hedefe yürür (MOVING), çalışır (WORKING). İş yoksa merkeze döner (RETURNING) ve bekler (IDLE).
##   Gece işi bırakır (JobBoard.release) ve merkeze döner; gündüz yeniden iş alır.
## Mühendis: `required_role = engineer` işleri önce alır; onarımı `engineer_repair_mult` kat hızlı yapar.
## Asker:
##   Menzildeki en yakın zombiye ateş eder (FIGHTING); her atış `ammo_per_shot` mühimmat harcar.
##   Mühimmat yoksa kısa menzilli, düşük hasarlı yakın dövüşe geçer (GDD 9.1).
##   Gece UnitManager'ın verdiği savunma noktasında durur (DEFENDING); gündüz merkez çevresinde devriye.
## Doktor: gündüz ve gece yaralıları tedavi eder (yanına gider, ilaç harcar, canı doldurur).
##   Yaralı yokken bakım noktasında (Hastane, yoksa merkez) bekler.
## Yaralı (her rol): can `injury_ratio` altına düşünce savaşmaz/çalışmaz, bakım noktasına çekilir
##   (INJURED). Canı `recover_ratio`'ya dönünce iyileşir (EventBus.unit_healed).
## Aç (KARARLAR #19): o gün iş hızı ve hasar düşer.
## Teknoloji (N, TechManager): inşa `build_speed`, onarım `repair_speed`, tedavi `heal_rate` ve
##   `medicine_per_treatment`, asker `soldier_damage`, `soldier_fire_rate`, `ammo_per_shot`; kuledeki
##   askerin menzili `Watchtower.range_mult_at`. Kesirli ilaç/mühimmat maliyeti alacak olarak birikir.
## Ölünce işini bırakır, EventBus.unit_died yayar ve kendini siler (GDD 6.6).

signal state_changed(state: State)

enum State { IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD, INJURED }

const ZOMBIE_GROUPS: Array[StringName] = [Const.GROUP_ZOMBIES]
## Ölü birliğin silinmeden önce görünür kalma süresi (sn).
const DEATH_LINGER_SEC := 0.4
## Atış izinin görünme süresi (sn).
const TRACER_SEC := 0.06

@export var stats: UnitStats
@export var role: StringName = Const.ROLE_WORKER
## Askerin hedefi varken daha yakın zombi arama aralığı (sn, T: düşük frekanslı düşünme). Hedef yokken,
## ölünce ya da menzilden çıkınca hemen aranır. 0: her fizik karesinde arar.
@export var retarget_interval := 0.1
## Yerleşim merkezi; işçiler burada bekler, askerler çevresinde devriye gezer.
var settlement_x := 0.0
## Merkezde bekleme konumunun kişisel kayması (birlikler üst üste durmasın).
var home_offset := 0.0
## Gece savunma noktası (UnitManager atar). NAN: merkezdeki bekleme konumu.
var defend_x := NAN
## Savunma hattının dış sınırı (duvarın iç tarafı). Asker bunun dışına çıkmaz. NAN: defend_x.
var front_x := NAN
## Birliği doğuran yönetici (bakım noktası ve hasta arama için). Yoksa merkez kullanılır.
var manager: Node = null
## Katılım sırası (açlık seçimi için; büyük = daha yeni). UnitManager verir.
var join_index := 0

var state: State = State.IDLE
## İşçinin elindeki iş (yoksa null).
var job: Job = null
## Askerin hedeflediği zombi (yoksa null).
var target: Node2D = null

## Yaralı mı (GDD 6.5-6.6).
var injured := false
## Bu yaralanmada ilaç harcandı mı (tedavi başına bir kez).
var medicated := false
## Bu yaralıya bakan doktor (yoksa null).
var caretaker: Unit = null
## Doktorun baktığı yaralı (yoksa null).
var patient: Unit = null
## Bugün aç mı (KARARLAR #19).
var hungry := false
## Asker şu an mühimmatsız yakın dövüşte mi.
var melee := false
## true iken can değişimi yaralanma/iyileşme sinyali yaymaz (kayıt yüklemesi).
var silent := false

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _job_poll := 0.0
var _patrol_dir := 1.0
var _patrol_wait := 0.0
var _tracer_left := 0.0
## Kesirli maliyet için peşin ödenmiş, henüz harcanmamış mühimmat/ilaç (teknoloji çarpanı < 1).
var _ammo_credit := 0.0
var _medicine_credit := 0.0
var _retarget_left := 0.0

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
	attack.attacked.connect(_on_attacked)
	health.died.connect(_die)
	health.health_changed.connect(_on_health_changed)
	EventBus.tech_modifier_changed.connect(_on_tech_modifier_changed)
	_tracer.visible = false
	_patrol_dir = 1.0 if home_offset >= 0.0 else -1.0
	_retarget_left = retarget_interval * float(get_instance_id() % 7) / 7.0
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
	elif injured:
		_think_injured(delta)
	elif role == Const.ROLE_SOLDIER:
		_think_soldier(delta)
	elif role == Const.ROLE_DOCTOR:
		_think_doctor(delta)
	else:
		_think_worker(delta)
	move_and_slide()

# --- Rol ---
func is_alive() -> bool:
	return state != State.DEAD and not is_queued_for_deletion()

## Rolü değiştirir; işçinin işi ve doktorun hastası bırakılır. EventBus.unit_role_changed yayar.
func set_role(new_role: StringName) -> void:
	if new_role == role or not is_alive():
		return
	_drop_job()
	_release_patient()
	role = new_role
	target = null
	_patrol_wait = 0.0
	_apply_role()
	_set_state(State.INJURED if injured else State.IDLE)
	EventBus.unit_role_changed.emit(self, role)

func _apply_role() -> void:
	if not is_node_ready():
		return
	var size := stats.worker_body_size
	var color := stats.worker_color
	var helmet := stats.worker_helmet_color
	match role:
		Const.ROLE_SOLDIER:
			size = stats.soldier_body_size
			color = stats.soldier_color
			helmet = stats.soldier_helmet_color
		Const.ROLE_DOCTOR:
			size = stats.doctor_body_size
			color = stats.doctor_color
			helmet = stats.doctor_helmet_color
		Const.ROLE_ENGINEER:
			size = stats.engineer_body_size
			color = stats.engineer_color
			helmet = stats.engineer_helmet_color
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y * 0.5)
	var hw := size.x * 0.5
	var h := size.y
	_body.polygon = PackedVector2Array([Vector2(-hw, -h + 6), Vector2(hw, -h + 6), Vector2(hw, 0), Vector2(-hw, 0)])
	_body.color = color
	_helmet.polygon = PackedVector2Array([Vector2(-hw, -h), Vector2(hw, -h), Vector2(hw, -h + 6), Vector2(-hw, -h + 6)])
	_helmet.color = helmet
	_visual.modulate = stats.injured_tint if injured else Color.WHITE
	_configure_attack()

## Saldırı değerleri: rol, mühimmat (menzilli / yakın dövüş) ve açlığa göre.
func _configure_attack() -> void:
	if not is_node_ready():
		return
	attack.enabled = role == Const.ROLE_SOLDIER and not injured and is_alive()
	var mult := (stats.hungry_damage_mult if hungry else 1.0) * TechManager.modifier(&"soldier_damage")
	var rate := maxf(TechManager.modifier(&"soldier_fire_rate"), 0.01)
	if melee:
		attack.configure(stats.melee_damage * mult, stats.melee_range, stats.melee_cooldown / rate)
	else:
		attack.configure(stats.damage * mult, stats.attack_range * _range_mult(), stats.attack_cooldown / rate)

func _on_tech_modifier_changed(key: StringName, _value: float) -> void:
	if key == &"soldier_damage" or key == &"soldier_fire_rate":
		_configure_attack()

## Kuledeki askerin menzil çarpanı (N; kule yoksa 1.0).
func _range_mult() -> float:
	if role != Const.ROLE_SOLDIER or not is_inside_tree():
		return 1.0
	return Watchtower.range_mult_at(get_tree(), global_position.x)

## Açlık (KARARLAR #19): o gün iş hızı ve hasar düşer.
func set_hungry(value: bool) -> void:
	if hungry == value:
		return
	hungry = value
	_configure_attack()

## Bu birliğin saniyelik iş miktarı (açlık dahil).
func work_rate() -> float:
	return stats.work_speed * (stats.hungry_work_mult if hungry else 1.0)

# --- İşçi ve mühendis ---
func _think_worker(delta: float) -> void:
	if DayNightManager.is_night() or _must_return_before_night():
		_drop_job()
		_go_home()
		return
	if job != null and not _job_valid():
		_drop_job()
	_job_poll -= delta
	if _job_poll <= 0.0:
		_job_poll = stats.job_poll_interval
		var better := _claim_job(_job_rank(job) if job != null else INF)
		if better != null:
			_drop_job()
			_take_job(better)
	if job == null:
		_go_home()
		return
	var tx := job.target.global_position.x
	if absf(tx - global_position.x) <= stats.work_reach:
		velocity.x = 0.0
		_set_state(State.WORKING)
		var amount := delta * work_rate()
		if job.type == Job.Type.REPAIR and role == Const.ROLE_ENGINEER:
			amount *= stats.engineer_repair_mult
		job.add_work(amount * _job_speed_mult(job))
	else:
		_move_to(tx, State.MOVING)

## İş türüne göre teknoloji ve rol çarpanı (N).
func _job_speed_mult(j: Job) -> float:
	match j.type:
		Job.Type.BUILD:
			return TechManager.modifier(&"build_speed")
		Job.Type.REPAIR:
			return TechManager.modifier(&"repair_speed")
		Job.Type.RESEARCH:
			return stats.engineer_research_mult if role == Const.ROLE_ENGINEER else 1.0
	return 1.0

## İşin önceliği (küçük = önce). Mühendise özel işler mühendis için en öncelikli (-1).
func _job_rank(j: Job) -> float:
	if role == Const.ROLE_ENGINEER and j.required_role == Const.ROLE_ENGINEER:
		return -1.0
	var i := stats.job_priority.find(j.type)
	return INF if i < 0 else float(i)

## `max_rank`'tan daha öncelikli bir iş alır (yoksa null). Alınan iş bu birliğe atanır.
func _claim_job(max_rank: float) -> Job:
	if role == Const.ROLE_ENGINEER and max_rank > -1.0:
		var own := _claim_role_job()
		if own != null:
			return own
	for i in stats.job_priority.size():
		if float(i) >= max_rank:
			break
		var j := JobBoard.claim_nearest(self, global_position, [stats.job_priority[i]])
		if j != null:
			return j
	return null

## Bu rolün kendine özel (`required_role`) açık işlerinden en yakınını alır.
func _claim_role_job() -> Job:
	var best: Job = null
	var best_d := INF
	for j: Job in JobBoard.open_jobs():
		if j.required_role != role or not stats.job_priority.has(j.type) or not is_instance_valid(j.target):
			continue
		var d := global_position.distance_to(j.target.global_position)
		if d < best_d:
			best = j
			best_d = d
	if best != null:
		best.worker = self
	return best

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

## Gece bastırmadan merkeze dönmek gerekiyor mu (Z: duvar dışında gece yakalanıp ölüyorlardı)?
## Birliğin kendisi ya da elindeki işin hedefi duvar dışındaysa ve kalan gündüz oradan dönüşe ancak yetiyorsa.
func _must_return_before_night() -> bool:
	if _too_late_outside(global_position.x):
		return true
	return job != null and is_instance_valid(job.target) and _too_late_outside(job.target.global_position.x)

## `x` duvar dışındaysa ve kalan gündüz (`dusk_return_margin` payıyla) oradan eve dönüşe yetmiyorsa true.
func _too_late_outside(x: float) -> bool:
	if stats.dusk_return_margin < 0.0 or absf(x - settlement_x) <= stats.outside_radius:
		return false
	var speed := maxf(stats.move_speed * stats.outside_speed_mult, 0.001)
	# Evre süresi DayNightManager.time_scale ile akar; yürüme gerçek zamanlı.
	var travel := absf(x - _home_x()) / speed * DayNightManager.time_scale
	var left := DayNightManager.current_phase_length() - DayNightManager.phase_time
	return left <= travel + stats.dusk_return_margin

func _home_x() -> float:
	return settlement_x + home_offset

func _go_home() -> void:
	if not _move_to(_home_x(), State.RETURNING):
		_set_state(State.IDLE)

# --- Doktor ---
func _think_doctor(delta: float) -> void:
	if patient != null and not _patient_valid(patient):
		_release_patient()
	if patient == null and manager != null and manager.has_method("claim_patient"):
		patient = manager.claim_patient(self)
	if patient == null:
		if not _move_to(_care_x(), State.RETURNING):
			_set_state(State.IDLE)
		return
	var px := patient.global_position.x
	if absf(px - global_position.x) <= stats.treat_reach:
		velocity.x = 0.0
		_set_state(State.WORKING)
		treat(patient, delta)
	else:
		_move_to(px, State.MOVING)

## Parametre tipsiz: silinmiş birlik tipli parametreye verilince betik hatası olur.
func _patient_valid(p: Variant) -> bool:
	return is_instance_valid(p) and p.is_alive() and p.injured and p.caretaker == self

## Yaralıyı `delta` saniye tedavi eder. İlk tedavide `medicine_per_treatment` ilaç harcar;
## ilaç yoksa daha yavaş iyileştirir (ilaç gelince harcanıp hızlanır).
func treat(p: Unit, delta: float) -> void:
	if not p.medicated and _spend_medicine():
		p.medicated = true
	var rate := stats.heal_rate_medicine if p.medicated else stats.heal_rate_no_medicine
	if hungry:
		rate *= stats.hungry_work_mult
	p.health.heal(rate * delta * TechManager.modifier(&"heal_rate"))

## Tedavi ilacını harcar (`medicine_per_treatment` × teknoloji; kesir alacak olarak birikir).
func _spend_medicine() -> bool:
	var need := stats.medicine_per_treatment * TechManager.modifier(&"medicine_per_treatment")
	var pay := maxi(ceili(need - _medicine_credit - 0.0001), 0)
	if pay > 0 and not ResourceManager.spend({Const.RES_MEDICINE: pay}):
		return false
	_medicine_credit = maxf(_medicine_credit + pay - need, 0.0)
	return true

func _release_patient() -> void:
	if is_instance_valid(patient) and patient.caretaker == self:
		patient.caretaker = null
	patient = null

## Yaralıların çekildiği ve doktorun beklediği nokta: Hastane, yoksa yerleşim merkezi.
func _care_x() -> float:
	if manager != null and manager.has_method("care_x"):
		return manager.care_x(self)
	return _home_x()

# --- Yaralanma ---
func _on_health_changed(current: float, maximum: float) -> void:
	if silent or state == State.DEAD or current <= 0.0:
		return
	if not injured and current <= maximum * stats.injury_ratio:
		set_injured(true)
	elif injured and current >= maximum * stats.recover_ratio:
		set_injured(false)

## Yaralı durumunu değiştirir. `announce`: unit_injured / unit_healed yayılsın mı.
func set_injured(value: bool, announce := true) -> void:
	if injured == value or not is_alive():
		return
	injured = value
	medicated = false
	if value:
		_drop_job()
		_release_patient()
		target = null
		_set_state(State.INJURED)
	else:
		if is_instance_valid(caretaker) and caretaker.patient == self:
			caretaker.patient = null
		caretaker = null
		_set_state(State.IDLE)
	_apply_role()
	if announce:
		if value:
			EventBus.unit_injured.emit(self)
		else:
			EventBus.unit_healed.emit(self)

func _think_injured(delta: float) -> void:
	if _move_to(_care_x(), State.INJURED):
		return
	velocity.x = 0.0
	_set_state(State.INJURED)
	if not is_instance_valid(caretaker):
		health.heal(stats.rest_heal_rate * delta * TechManager.modifier(&"heal_rate"))

# --- Asker ---
func _think_soldier(delta: float) -> void:
	_update_ammo_mode()
	if not melee:
		attack.attack_range = stats.attack_range * _range_mult()
	var night := DayNightManager.is_night()
	target = _find_zombie(stats.detect_range if night else attack.attack_range, delta)
	if target != null:
		_face(target.global_position.x)
		if attack.is_in_range(target):
			velocity.x = 0.0
			_set_state(State.FIGHTING)
			_fire(target)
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

## Menzildeki en yakın zombi (T: düşük frekanslı arama). Hedef yokken her karede arar; hedef varken
## `retarget_interval` dolunca (daha yakını için) ya da hedef ölmüş/menzilden çıkmışsa yeniden arar.
func _find_zombie(max_distance: float, delta: float) -> Node2D:
	_retarget_left -= delta
	var t: Variant = target
	if _retarget_left > 0.0 and t != null:
		if Targeting.is_alive(t) and absf((t as Node2D).global_position.x - global_position.x) <= max_distance:
			return t
	_retarget_left = retarget_interval
	return TargetIndex.nearest_in_groups(get_tree(), ZOMBIE_GROUPS, global_position, max_distance, self)

## Mühimmat varsa menzilli, yoksa yakın dövüş.
func _update_ammo_mode() -> void:
	var want_melee := ResourceManager.get_amount(Const.RES_AMMO) < ammo_cost()
	if want_melee != melee:
		melee = want_melee
		_configure_attack()

## Saldırı hazırsa vurur. Menzilli atış mühimmat harcar; harcanamazsa yakın dövüşe geçer.
func _fire(t: Node2D) -> void:
	if not attack.can_attack(t):
		return
	if not melee and not _spend_ammo():
		melee = true
		_configure_attack()
		if not attack.can_attack(t):
			return
	attack.try_attack(t)

## Sonraki atışta ödenecek mühimmat (`ammo_per_shot` × teknoloji, alacak düşülmüş; 0 olabilir).
func ammo_cost() -> int:
	var need := stats.ammo_per_shot * TechManager.modifier(&"ammo_per_shot")
	return maxi(ceili(need - _ammo_credit - 0.0001), 0)

func _spend_ammo() -> bool:
	var need := stats.ammo_per_shot * TechManager.modifier(&"ammo_per_shot")
	var pay := ammo_cost()
	if pay > 0 and not ResourceManager.spend({Const.RES_AMMO: pay}):
		return false
	_ammo_credit = maxf(_ammo_credit + pay - need, 0.0)
	return true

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
	if t2 == null or melee:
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
	var speed := stats.move_speed
	if (moving_state == State.MOVING or moving_state == State.RETURNING or moving_state == State.INJURED \
			or moving_state == State.DEFENDING) \
			and absf(global_position.x - settlement_x) > stats.outside_radius:
		speed *= stats.outside_speed_mult
	velocity.x = signf(dx) * speed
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
	_release_patient()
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
	_release_patient()
	state = State.DEAD
	remove_from_group(Const.GROUP_UNITS)
	queue_free()
