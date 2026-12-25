class_name Unit
extends CharacterBody2D
## Yerleşimin birliği (GDD 6). Rolü çalışma anında değişebilir; sahne: scenes/units/unit.tscn.
## Katman 3 (units), maske 1 (world) + 7 (obstacles): duvarların içinden geçer, bölge engelinde durur.
##
## Durumlar (GDD 6.5): IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD, INJURED,
##   RESTING (gece savaşan asker gün doğumunda / iyileşen yaralı kısa dinlenir), FOLLOWING (liderin
##   peşindeki asker ya da köylü, mevzisine yürüyen asker), REPAIRING (onarım işinde çalışma). Enfekte birlik INJURED gibi
##   bakım noktasında bekler.
## İşçi (ve mühendis):
##   Gündüz JobBoard'dan iş alır; öncelik `stats.job_priority` (BUILD > REPAIR > CLEAR > RESEARCH > gelir işleri).
##   Gelir işleri (PRODUCE ve GATHER) aynı sıradadır; stoğu en düşük kaynağın işi seçilir.
##   GATHER: yığından yük alır, işi bırakır, yükü Karargâh'a taşır (yük varken inşaat gibi öncelikli işe koşar,
##   yeni gelir işi almaz); gece yükle dönerse de önce teslim eder.
##   Daha öncelikli bir iş açılırsa elindekini bırakıp ona geçer (PRODUCE hiç bitmez).
##   Hedefe yürür (MOVING), çalışır (WORKING). İş yoksa merkeze döner (RETURNING) ve bekler (IDLE).
##   Gece işi bırakır (JobBoard.release) ve kurulu Karargâh'a girer (SHELTERED); Karargâh yoksa merkezde
##   bekler. Gündüz çıkıp yeniden iş alır.
##   "Topla" (KARARLAR 96): boştaki ya da gelir işindeki işçi kısa süre (`called_left`) liderin peşinden gelir
##   (FOLLOWING) ve bu sırada iş almaz; bedeli ödenen işe girince (`start_job`), süre dolunca, gece bastırınca ya
##   da lider yerleşimin bölgesinden çıkınca biter ve her zamanki düzene döner.
## Sığınma (SHELTERED, Aşama 1a): Karargâh'ın içindeki birlik görünmez ve zombiler onu hedef alamaz. Gece
##   işçi ve mühendis; güvenli Hastane yoksa yaralılar ve boştaki doktor da girer. Sabah olunca, tezgâha
##   çağrılınca ya da Karargâh yıkılınca çıkar.
## Mühendis: `required_role = engineer` işleri önce alır; onarımı `engineer_repair_mult` kat hızlı yapar.
## Asker:
##   Menzildeki en yakın zombiye ateş eder (FIGHTING). Mermisi bitmez, atış stok harcamaz (KARARLAR 108).
##   Gece UnitManager'ın verdiği savunma noktasında durur (DEFENDING); gündüz merkez çevresinde devriye.
##   Emir (KARARLAR 89) bunun yerine geçer: `escort` liderin peşinde (FOLLOWING), `hold_x` mevzide (DEFENDING).
##   Gece emri de sınırın dışına çıkarmaz.
##   Keşif (KARARLAR 114): gündüz duvarın dışında liderin peşindeki asker onun gittiği yönde, önünde yürür, yürürken de
##   ateş eder ve dolaşan zombilerin hedefidir (`Zombie.GROUP_ROAM_BAIT`): darbeyi lider yerine o alır.
##   Gündüz eşlik (KARARLAR 114): emirsiz, boştaki asker UnitManager'ın verdiği duvar dışı yığının (`ward`) dış yanında
##   nöbet tutar; köylüden önce (`guard_return_margin`) duvarın içine döner. Emir ve gece bunu bitirir.
## Doktor: gündüz ve gece yaralıları tedavi eder (yanına gider, ilaç harcar, canı doldurur).
##   Yaralı yokken bakım noktasında (Hastane, yoksa merkez) bekler.
## Yaralı (her rol): can `injury_ratio` altına düşünce savaşmaz/çalışmaz, bakım noktasına çekilir
##   (INJURED). Canı `recover_ratio`'ya dönünce iyileşir (EventBus.unit_healed).
## Aç (KARARLAR #19): o gün iş hızı ve hasar düşer.
## Teknoloji (N, TechManager): inşa `build_speed`, onarım `repair_speed`, tedavi `heal_rate` ve
##   `medicine_per_treatment`, asker `soldier_damage`, `soldier_fire_rate`; kuledeki
##   askerin menzili `Watchtower.range_mult_at`. Kesirli ilaç maliyeti alacak olarak birikir.
## Enfeksiyon (A1, KARARLAR 57): zombi yakın darbesiyle yaralanınca ya da Spitter isabetinde zarla bulaşır;
##   yalnız yerleşimde Hastane ayaktayken (`InfectionConfig.needs_hospital`, KARARLAR 108).
##   Enfekte birlik çalışmaz, savaşmaz, bakım noktasına çekilir; doktor + ilaçla iyileşir. Tedavisiz
##   `death_days` gün doğumu geçerse ölür; bir gün önce `EventBus.unit_infection_warning` yayılır.
## Moral (Settlement) iş ve hasar anahtarlarını TechManager üzerinden çarpar; menzil `soldier_range` ile.
## Kademeli kayıp (KARARLAR 109): canı biten birlik çoğunlukla ölmez; ne olacağını `UnitManager.loss_of` söyler.
##   Asker silahını düşürür (`DroppedWeapon`), yaralı köylü olarak içeri kaçar; birkaç saniye hedef alınmaz.
##   Köylü, mühendis ve doktor (silahını düşürmüş asker de) yerleşimden ayrılır, kampa kaçar (FLED): ertesi
##   sabahtan sonra kamptan geri çağrılır. Hikâye karakteri, final gecesi ve enfeksiyonun süresi dolunca ölür.
## Ölünce işini bırakır, EventBus.unit_died yayar ve kendini siler (GDD 6.6).

signal state_changed(state: State)

## Yeni durumlar sona eklenir (CharacterAnimator sayısal değerlere bakar).
enum State { IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD, INJURED, RESTING, FOLLOWING, REPAIRING, SHELTERED, FLED }

const ZOMBIE_GROUPS: Array[StringName] = [Const.GROUP_ZOMBIES]
## Ölü birliğin silinmeden önce görünür kalma süresi (sn).
const DEATH_LINGER_SEC := 0.4
## Atış izinin görünme süresi (sn).
const TRACER_SEC := 0.06
## Enfeksiyon verisi (UnitManager vermezse).
const INFECTION_PATH := "res://data/units/infection.tres"

@export var stats: UnitStats
@export var role: StringName = Const.ROLE_WORKER
## Askerin hedefi varken daha yakın zombi arama aralığı (sn, T: düşük frekanslı düşünme). Hedef yokken,
## ölünce ya da menzilden çıkınca hemen aranır. 0: her fizik karesinde arar.
@export var retarget_interval := 0.1
## Yerleşim merkezi; işçiler burada bekler, askerler çevresinde devriye gezer.
var settlement_x := 0.0
## Askerin üstüne yürüyeceği, duvarı aşmış zombi (UnitManager verir). Tipsiz: silinmiş olabilir.
var intercept: Variant = null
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
## true iken can değişimi yaralanma/iyileşme sinyali yaymaz (kayıt yüklemesi).
var silent := false

## Enfekte mi (A1, KARARLAR 57).
var infected := false
## Enfekte olduktan sonra geçen gün doğumu sayısı.
var infected_days := 0
## Bu enfeksiyonun tedavisi için ilaç harcandı mı.
var cure_medicated := false
## Tedavi ilerlemesi (sn; `InfectionConfig.cure_time` dolunca iyileşir).
var cure_progress := 0.0
## Enfeksiyon değerleri (UnitManager verir; yoksa veri dosyası).
var infection: InfectionConfig = null
## Kalan dinlenme süresi (evre saniyesi; RESTING).
var rest_left := 0.0
## Emir "Topla": liderin peşinde (yalnız asker, UnitManager.set_escort).
var escort := false
## Köylünün liderin peşinde kalacağı süre (sn; UnitManager.rally). 0: peşinde değil. Kayda yazılmaz.
var called_left := 0.0
## Liderin peşindekiler arasındaki sıra (aynı noktada durmasınlar): önce askerler, sonra köylüler.
var escort_slot := 0
## Kampa kaçıp geri çağrıldı: katılırken kurtarma istatistiğine ve morale sayılmaz. Kayda yazılmaz.
var returned := false
## Arka arkaya duran kişi sayısı; fazlası ilk sıranın yanına dizilir (menzilden uzağa düşmesinler).
const ESCORT_ROW := 4
## Emir "Burada tut": nöbet yeri (UnitManager.hold_here). NAN: emir yok.
var hold_x := NAN
## Bu gece savaştı mı (gün doğumunda dinlenme için).
var fought_tonight := false
## Gündüz eşlik ettiği, duvarın dışındaki iş yeri (çoğunlukla yığın; KARARLAR 114); UnitManager verir ve geri alır. Kaydedilmez.
var ward: Node2D = null

## Rol tezgâhına çağrı: birlik `pending_x`'e yürür, varınca `pending_role` rolüne geçer (boşsa çağrı yok).
var pending_role: StringName = &""
var pending_x := 0.0
var _pending_left := 0.0
## Tezgâha varılamazsa (yol kapalı vb.) bu süre sonunda rol yine de verilir; bedel boşa gitmez.
const PENDING_TIMEOUT := 30.0
## İşçi, başka bir gelir işinin seçim puanı (`JobBoard.value_of`) bu kadar yüksekse elindekini bırakıp ona geçer.
const INCOME_SWITCH_MARGIN := 0.3
## Bitmeyen gelir işleri: üretim ve toplama. Aynı öncelikte sayılır.
const INCOME_JOBS: Array[int] = [Job.Type.PRODUCE, Job.Type.GATHER]

## Sırtındaki yük (GATHER); yoksa 0.
var cargo_amount := 0
var cargo_type: StringName = &""
## Yükün alındığı yığın: depoya sığmayan kısım geri konur. Tipsiz: bölgeyle birlikte silinmiş olabilir.
var _cargo_source: Variant = null
var _cargo_sprite: Sprite2D = null
var _gather_progress := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _job_poll := 0.0
## Elindeki işi oyuncu verdi (peşindeyken bedeli ödendi): bitene kadar daha öncelikli iş için bırakılmaz.
var _job_ordered := false
var _patrol_dir := 1.0
var _patrol_wait := 0.0
var _tracer_left := 0.0
## Kesirli maliyet için peşin ödenmiş, henüz harcanmamış ilaç (teknoloji çarpanı < 1).
var _medicine_credit := 0.0
var _retarget_left := 0.0
## Silahını düşüren askerin hedef alınmadan kaçtığı süre (sn). Kayda yazılmaz.
var _safe_left := 0.0
## Tedavi edilmeyen enfeksiyonun süresi doldu: kaçış yok, ölür.
var _perishing := false
## Kampa kaçarken koşulan yön.
var _flee_dir := 0.0
## Dolaşan zombilerin hedef grubunda mı (`_refresh_bait`).
var _bait := false
## Liderin önünde yürürken (gündüz, duvarın dışında) liderin gidiş yönü ve yönün son doğrulandığı x.
var _lead_dir := 0.0
var _lead_ref := 0.0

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
	health.on_fatal = _on_fatal
	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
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
	if state == State.FLED:
		velocity.x = _flee_dir * stats.move_speed * stats.outside_speed_mult
		move_and_slide()
		return
	if _safe_left > 0.0:
		_safe_left -= delta
		_refresh_targetable()
	if GameState.is_game_over:
		velocity.x = 0.0
		if not is_sheltered():
			_set_state(State.IDLE)
	elif injured or infected:
		_think_injured(delta)
	elif pending_role != &"":
		_think_pending(delta)
	elif rest_left > 0.0:
		_think_resting(delta)
	elif role == Const.ROLE_SOLDIER:
		_think_soldier(delta)
	elif role == Const.ROLE_DOCTOR:
		_think_doctor(delta)
	else:
		_think_worker(delta)
	_refresh_bait()
	move_and_slide()

## Gündüz duvarın dışında liderin peşindeki ya da eşlikteki sağlam asker, dolaşan zombilerin hedefidir (KARARLAR 114):
## önde yürür, darbeyi o alır. Yaralanınca emri düşer, hedef olmaktan çıkar ve eve çekilir.
func _refresh_bait() -> void:
	var bait := role == Const.ROLE_SOLDIER and not injured and not infected and not DayNightManager.is_night() \
			and (escort or is_guarding()) and _is_outside(global_position.x)
	if bait != _bait:
		_bait = bait
		if bait:
			add_to_group(Zombie.GROUP_ROAM_BAIT)
		else:
			remove_from_group(Zombie.GROUP_ROAM_BAIT)

# --- Rol ---
## Rol tezgâhına çağırır: iş bırakılır, birlik `x`'e yürür ve varınca `new_role` olur.
func summon_for_role(new_role: StringName, x: float) -> void:
	if new_role == role or not is_alive():
		return
	end_call()
	_drop_job()
	_release_patient()
	target = null
	pending_role = new_role
	pending_x = x
	_pending_left = PENDING_TIMEOUT

func has_pending_role() -> bool:
	return pending_role != &""

func _think_pending(delta: float) -> void:
	_pending_left -= delta
	if _pending_left > 0.0 and _move_to(pending_x, State.MOVING):
		return
	velocity.x = 0.0
	var r := pending_role
	pending_role = &""
	set_role(r)

func is_alive() -> bool:
	return state != State.DEAD and state != State.FLED and not is_queued_for_deletion()

## Rolü değiştirir; işçinin işi ve doktorun hastası bırakılır. EventBus.unit_role_changed yayar.
func set_role(new_role: StringName) -> void:
	if new_role == role or not is_alive():
		return
	end_call()
	_drop_job()
	_deliver_cargo()
	_release_patient()
	role = new_role
	target = null
	_patrol_wait = 0.0
	if role != Const.ROLE_SOLDIER:
		clear_orders()
	_apply_role()
	_set_state(State.INJURED if needs_care() else State.IDLE)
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
	if infected:
		_visual.modulate = _infection_cfg().infected_tint
	else:
		_visual.modulate = stats.injured_tint if injured else Color.WHITE
	_configure_attack()

## Saldırı değerleri: rol, teknoloji ve açlığa göre.
func _configure_attack() -> void:
	if not is_node_ready():
		return
	attack.enabled = role == Const.ROLE_SOLDIER and not injured and not infected and is_alive()
	var mult := (stats.hungry_damage_mult if hungry else 1.0) * TechManager.modifier(&"soldier_damage")
	var rate := maxf(TechManager.modifier(&"soldier_fire_rate"), 0.01)
	attack.configure(stats.damage * mult, ranged_range(), stats.attack_cooldown / rate)

func _on_tech_modifier_changed(key: StringName, _value: float) -> void:
	if key == &"soldier_damage" or key == &"soldier_fire_rate" or key == &"soldier_range":
		_configure_attack()

## Menzilli atış menzili: temel × kule × `soldier_range` (sis, Dürbün; A1).
func ranged_range() -> float:
	return stats.attack_range * _range_mult() * TechManager.modifier(&"soldier_range")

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
		end_call()
		_drop_job()
		if not _carry_to_hq() and not _seek_shelter():
			_go_home()
		return
	if is_called():
		_think_called(delta)
		return
	if job != null and not _job_valid():
		_drop_job()
	_job_poll -= delta
	if _job_poll <= 0.0:
		_job_poll = stats.job_poll_interval
		# Gelir işi boşa çalışmaysa (depo dolu, girdi yok, yığın bitti) bırak; çok daha acil bir gelir işi varsa ona geç.
		if job != null and INCOME_JOBS.has(job.type):
			if job.score() < 0.0:
				_drop_job()
			else:
				var other := JobBoard.peek_best(self, global_position, INCOME_JOBS)
				if other != null and JobBoard.value_of(other, self, global_position) > JobBoard.value_of(job, self, global_position) + INCOME_SWITCH_MARGIN:
					_drop_job()
		var better: Job = null if job != null and (_job_ordered or job.keep_worker) else _claim_job(_job_rank(job) if job != null else INF)
		if better != null:
			_drop_job()
			_take_job(better)
	if job == null:
		if not _carry_to_hq():
			_go_home()
		return
	var tx := job.target.global_position.x + job.slot_offset(self)
	if absf(tx - global_position.x) <= stats.work_reach:
		velocity.x = 0.0
		if job.type == Job.Type.GATHER:
			_gather(delta)
			return
		_set_state(State.REPAIRING if job.type == Job.Type.REPAIR else State.WORKING)
		var amount := delta * work_rate()
		if job.type == Job.Type.REPAIR and role == Const.ROLE_ENGINEER:
			amount *= stats.engineer_repair_mult
		job.add_work(amount * _job_speed_mult(job))
	else:
		_move_to(tx, State.MOVING)

# --- Liderin peşindeki köylü (KARARLAR 96) ---
func is_called() -> bool:
	return called_left > 0.0

## Köylüyü `sec` saniye liderin peşine takar; elindeki işi bırakır (yükü sırtında kalır).
func call_to_leader(sec: float) -> void:
	_drop_job()
	rest_left = 0.0
	called_left = sec
	EventBus.unit_orders_changed.emit()

## Takibi bitirir; köylü hemen kendi işine bakar.
func end_call() -> void:
	if not is_called():
		return
	called_left = 0.0
	_job_poll = 0.0
	EventBus.unit_orders_changed.emit()

func _think_called(delta: float) -> void:
	called_left -= delta
	var goal := _leader_goal()
	if called_left <= 0.0 or is_nan(goal) or not _leader_in_reach():
		called_left = maxf(called_left, 0.001)  # end_call sinyali yaysın
		end_call()
		return
	if absf(goal - global_position.x) <= stats.escort_slack or not _move_to(goal, State.FOLLOWING):
		velocity.x = 0.0
		_set_state(State.FOLLOWING)

## Köylü yalnız yerleşimin bölgesinde izler; lider başka bölgeye geçince ya da dönüş vakti gelince bırakır.
func _leader_in_reach() -> bool:
	var px := (get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D).global_position.x
	return RegionManager.region_at(px) == RegionManager.region_at(SettlementBounds.CENTER_X) and not _too_late_outside(px)

## Verilen işe girer (JobBoard.assign), elindekini bırakır. `ordered`: oyuncunun verdiği iş, bitene kadar bırakılmaz.
func start_job(j: Job, ordered := false) -> bool:
	if not JobBoard.assign(j, self):
		return false
	_drop_job()
	_take_job(j)
	_job_ordered = ordered
	end_call()
	return true

## Bedeli ödenen işe gönderilebilir mi: sağlam işçi ya da mühendis, tezgâha gitmiyor, dinlenmiyor ve gece
## bastırmadan `x`'ten dönebilir.
func can_be_sent(x: float) -> bool:
	return is_alive() and (role == Const.ROLE_WORKER or role == Const.ROLE_ENGINEER) and not needs_care() \
			and not has_pending_role() and rest_left <= 0.0 and not DayNightManager.is_night() \
			and not _too_late_outside(x) and not _too_late_outside(global_position.x)

# --- Toplama ve taşıma (Aşama 1a) ---
## Yığının başında çalışır; yük hazır olunca sırtlar ve işi bırakır (yer başka köylüye açılır).
func _gather(delta: float) -> void:
	_set_state(State.WORKING)
	_gather_progress += delta * work_rate() * _job_speed_mult(job)
	if _gather_progress < ResourcePickup.CONFIG.gather_time:
		return
	var pile := job.target as ResourcePickup
	_drop_job()
	if pile == null:
		return
	var got := pile.take(ResourcePickup.CONFIG.carry_amount)
	if got > 0:
		pile.play_gather_sound()
		set_cargo(StringName(pile.resource_type), got, pile)

## Yük varsa Karargâh'a taşır, varınca teslim eder. Taşıyorsa true.
func _carry_to_hq() -> bool:
	if cargo_amount <= 0:
		return false
	var x := SettlementBounds.hq_x(get_tree())
	if absf(x - global_position.x) > stats.work_reach and _move_to(x, State.RETURNING):
		return true
	_deliver_cargo()
	_job_poll = 0.0
	return false

## Yükü stoğa ekler; depoya sığmayan kısım yığınına döner.
func _deliver_cargo() -> void:
	if cargo_amount <= 0:
		return
	var before := ResourceManager.get_amount(cargo_type)
	ResourceManager.add(cargo_type, cargo_amount)
	var rest := cargo_amount - (ResourceManager.get_amount(cargo_type) - before)
	if rest > 0 and is_instance_valid(_cargo_source):
		(_cargo_source as ResourcePickup).put_back(rest)
	set_cargo(&"", 0)

func set_cargo(type: StringName, amount: int, source: ResourcePickup = null) -> void:
	cargo_type = type
	cargo_amount = maxi(amount, 0)
	_cargo_source = source
	if cargo_amount > 0 and _cargo_sprite == null:
		_cargo_sprite = Sprite2D.new()
		_cargo_sprite.name = "Cargo"
		_cargo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_cargo_sprite)
	if _cargo_sprite != null:
		_cargo_sprite.visible = cargo_amount > 0
		_cargo_sprite.texture = UiIcons.resource_icon(type)
		_place_cargo()

## Yük sırtta, yürüme yönünün arkasında durur.
func _place_cargo() -> void:
	_cargo_sprite.position = Vector2(-8.0 * signf(_visual.scale.x), -28.0)

## İş türüne göre teknoloji ve rol çarpanı (N).
func _job_speed_mult(j: Job) -> float:
	match j.type:
		Job.Type.BUILD:
			return TechManager.modifier(&"build_speed")
		Job.Type.REPAIR:
			return TechManager.modifier(&"repair_speed")
		Job.Type.GATHER:  # moral, yağmur ve üretim araştırmaları toplamayı da etkiler
			return TechManager.modifier(&"production_speed")
		Job.Type.RESEARCH:
			return stats.engineer_research_mult if role == Const.ROLE_ENGINEER else 1.0
	return 1.0

## İşin önceliği (küçük = önce). Mühendise özel işler mühendis için en öncelikli (-1).
func _job_rank(j: Job) -> float:
	if role == Const.ROLE_ENGINEER and j.required_role == Const.ROLE_ENGINEER:
		return -1.0
	return _type_rank(j.type)

## Gelir işleri, listede önce gelenin sırasını paylaşır.
func _type_rank(type: int) -> float:
	var i := stats.job_priority.find(type)
	if i >= 0 and INCOME_JOBS.has(type):
		for t in INCOME_JOBS:
			var k := stats.job_priority.find(t)
			if k >= 0:
				i = mini(i, k)
	return INF if i < 0 else float(i)

## Listedeki gelir işi türleri.
func _income_types() -> Array:
	return INCOME_JOBS.filter(func(t: int) -> bool: return stats.job_priority.has(t))

## `max_rank`'tan daha öncelikli bir iş alır (yoksa null). Alınan iş bu birliğe atanır.
func _claim_job(max_rank: float) -> Job:
	if role == Const.ROLE_ENGINEER and max_rank > -1.0:
		var own := _claim_role_job()
		if own != null:
			return own
	for i in stats.job_priority.size():
		if float(i) >= max_rank:
			break
		var types: Array = [stats.job_priority[i]]
		if INCOME_JOBS.has(stats.job_priority[i]):
			# Sırtında yük varken önce teslim eder.
			if cargo_amount > 0 or _type_rank(stats.job_priority[i]) < float(i):
				continue
			types = _income_types()
		var j := JobBoard.claim_nearest(self, global_position, types)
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
		best.add_worker(self)
	return best

func _job_valid() -> bool:
	return job != null and not job.is_done and job.has_worker(self) and is_instance_valid(job.target)

func _take_job(j: Job) -> void:
	if j == null:
		return
	job = j
	_gather_progress = 0.0
	job.completed.connect(_on_job_ended)
	job.cancelled.connect(_on_job_ended)

## İşi bırakır; iş bitmediyse panoda yeniden alınabilir olur.
func _drop_job() -> void:
	if job == null:
		return
	var j := job
	job = null
	_job_ordered = false
	if j.completed.is_connected(_on_job_ended):
		j.completed.disconnect(_on_job_ended)
		j.cancelled.disconnect(_on_job_ended)
	if not j.is_done and j.has_worker(self):
		JobBoard.release(j, self)

func _on_job_ended(_j: Job) -> void:
	_drop_job()
	_job_poll = 0.0

## Gece bastırmadan merkeze dönmek gerekiyor mu (Z: duvar dışında gece yakalanıp ölüyorlardı)?
## Birliğin kendisi ya da elindeki işin hedefi duvar dışındaysa ve kalan gündüz oradan dönüşe ancak yetiyorsa.
func _must_return_before_night() -> bool:
	if _too_late_outside(global_position.x):
		return true
	return job != null and is_instance_valid(job.target) and _too_late_outside(job.target.global_position.x)

## `x` duvar dışındaysa ve kalan gündüz (`margin`, verilmediyse `dusk_return_margin` payıyla) oradan eve dönüşe yetmiyorsa true.
func _too_late_outside(x: float, margin := NAN) -> bool:
	if is_nan(margin):
		margin = stats.dusk_return_margin
	if stats.dusk_return_margin < 0.0 or not _is_outside(x):
		return false
	var speed := maxf(stats.move_speed * stats.outside_speed_mult, 0.001)
	# Evre süresi DayNightManager.time_scale ile akar; yürüme gerçek zamanlı.
	var travel := absf(x - _home_x()) / speed * DayNightManager.time_scale
	var left := DayNightManager.current_phase_length() - DayNightManager.phase_time
	return left <= travel + margin

## x duvarların dışında mı (ortak sınır + `outside_margin`).
func _is_outside(x: float) -> bool:
	return is_inside_tree() and not SettlementBounds.contains(get_tree(), x, stats.outside_margin)

func _home_x() -> float:
	return settlement_x + home_offset

func _go_home() -> void:
	if not _move_to(_home_x(), State.RETURNING):
		_set_state(State.IDLE)

# --- Gece sığınma (Aşama 1a) ---
## Gece kurulu Karargâh'a yürür ve içine girer. Gündüzse ya da Karargâh yoksa false.
func _seek_shelter() -> bool:
	if not DayNightManager.is_night():
		return false
	var hq := SettlementBounds.headquarters(get_tree())
	if hq == null:
		return false
	if not _move_to(hq.global_position.x, State.RETURNING):
		_set_state(State.SHELTERED)
	return true

func is_sheltered() -> bool:
	return state == State.SHELTERED

## Bakım için gidilebilecek güvenli bir Hastane var mı (yoksa yaralı ve doktor gece Karargâh'a sığınır).
func _has_safe_hospital() -> bool:
	return manager != null and manager.has_method("has_safe_hospital") and manager.has_safe_hospital(self)

# --- Doktor ---
func _think_doctor(delta: float) -> void:
	if patient != null and not _patient_valid(patient):
		_release_patient()
	if patient == null and manager != null and manager.has_method("claim_patient"):
		patient = manager.claim_patient(self)
	if patient == null:
		if not _has_safe_hospital() and _seek_shelter():
			return
		if not _move_to(_care_x(), State.RETURNING):
			_set_state(State.IDLE)
		return
	var px := patient.global_position.x
	if absf(px - global_position.x) <= stats.treat_reach:
		# İçerideki hastaya içeride bakar.
		if not patient.is_sheltered() or not _seek_shelter():
			velocity.x = 0.0
			_set_state(State.WORKING)
		treat(patient, delta)
	else:
		_move_to(px, State.MOVING)

## Parametre tipsiz: silinmiş birlik tipli parametreye verilince betik hatası olur.
func _patient_valid(p: Variant) -> bool:
	return is_instance_valid(p) and p.is_alive() and p.needs_care() and p.caretaker == self

## Bakıma muhtaç mı (yaralı ya da enfekte).
func needs_care() -> bool:
	return injured or infected

## Hasta şimdi hızlı iyileştirilebilir mi: yaralı, ilacı verilmiş ya da ilacı var. Ötekiler (ilaçsız enfekte) sona kalır.
func cures_quickly(p: Unit) -> bool:
	return p.injured or p.cure_medicated or (_has_spare_medicine(_infection_cfg().medicine_per_cure) \
			and ResourceManager.get_amount(Const.RES_MEDICINE) >= medicine_cost(_infection_cfg().medicine_per_cure))

## Hastayı `delta` saniye tedavi eder. Enfeksiyon: ilaç harcanır (`medicine_per_cure`), tedavi `cure_time`
## sürer (Hastane varsa hızlanır); ilaçsız `cure_time_no_medicine` sürer, ilaç gelince hızlanır. Yara: ilk tedavide `medicine_per_treatment` ilaç harcar; ilaç yoksa
## daha yavaş iyileştirir (ilaç gelince harcanıp hızlanır). Görevin istediği ilaç ikisine de harcanmaz.
func treat(p: Unit, delta: float) -> void:
	if p.infected:
		_treat_infection(p, delta)
		if not p.injured:
			return
	if not p.medicated and _has_spare_medicine(stats.medicine_per_treatment) and _spend_medicine(stats.medicine_per_treatment):
		p.medicated = true
	var rate := stats.heal_rate_medicine if p.medicated else stats.heal_rate_no_medicine
	if hungry:
		rate *= stats.hungry_work_mult
	if _has_hospital():
		rate *= stats.hospital_heal_mult
	p.health.heal(rate * delta * TechManager.modifier(&"heal_rate"))

func _has_hospital() -> bool:
	return manager != null and manager.has_method("has_hospital") and manager.has_hospital()

func _treat_infection(p: Unit, delta: float) -> void:
	var cfg := _infection_cfg()
	if not p.cure_medicated and _has_spare_medicine(cfg.medicine_per_cure) and _spend_medicine(cfg.medicine_per_cure):
		p.cure_medicated = true
	var rate := TechManager.modifier(&"heal_rate")
	if not p.cure_medicated:
		rate *= cfg.cure_time / maxf(cfg.cure_time_no_medicine, cfg.cure_time)
	if hungry:
		rate *= stats.hungry_work_mult
	if _has_hospital():
		rate *= cfg.hospital_cure_mult
	p.cure_progress += delta * rate
	if p.cure_progress >= cfg.cure_time:
		p.set_infected(false)

## `base` ilaç için şimdi ödenecek miktar (× `medicine_per_treatment` teknolojisi, alacak düşülmüş).
func medicine_cost(base: float) -> int:
	var need := base * TechManager.modifier(&"medicine_per_treatment")
	return maxi(ceili(need - _medicine_credit - 0.0001), 0)

## Tedaviye (`base` ilaç) harcanınca görevin kampa götüreceği ilaç (`QuestManager.reserved_goods`) eksilmiyor mu.
func _has_spare_medicine(base: float) -> bool:
	var qm := QuestManager.find(get_tree())
	var kept := qm.reserved_goods(Const.RES_MEDICINE) if qm != null else 0
	return kept == 0 or ResourceManager.get_amount(Const.RES_MEDICINE) - medicine_cost(base) >= kept

## Tedavi ilacını harcar (`base` × teknoloji; kesir alacak olarak birikir).
func _spend_medicine(base: float) -> bool:
	var need := base * TechManager.modifier(&"medicine_per_treatment")
	var pay := medicine_cost(base)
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
		clear_orders()
		_drop_job()
		_release_patient()
		target = null
		rest_left = 0.0
		_set_state(State.INJURED)
	elif infected:
		_set_state(State.INJURED)
	else:
		_release_caretaker()
		_set_state(State.IDLE)
		if announce:
			# GDD 6.5 Resting: iyileşen yaralı kısa süre dinlenir.
			rest(stats.rest_after_heal)
	_apply_role()
	if announce:
		if value:
			EventBus.unit_injured.emit(self)
		else:
			EventBus.unit_healed.emit(self)

func _release_caretaker() -> void:
	if is_instance_valid(caretaker) and caretaker.patient == self:
		caretaker.patient = null
	caretaker = null

# --- Enfeksiyon (A1, KARARLAR 57) ---
func _infection_cfg() -> InfectionConfig:
	if infection == null:
		infection = load(INFECTION_PATH) as InfectionConfig if ResourceLoader.exists(INFECTION_PATH) else null
		if infection == null:
			infection = InfectionConfig.new()
	return infection

## Zombi darbesinde enfeksiyon zarı: Spitter (menzilli) her isabette, yakın saldırı yaralayan darbede.
func _on_damaged(_amount: float, source: Node) -> void:
	if silent or infected or not is_alive() or health.health <= 0.0:
		return
	var z := source as Zombie
	if z == null or z.stats == null:
		return
	var cfg := _infection_cfg()
	if cfg.needs_hospital and not _has_hospital():
		return
	var chance := 0.0
	if z.stats.ranged:
		chance = cfg.spitter_chance * TechManager.modifier(&"spitter_infection")
	else:
		if cfg.melee_roll_on_injury_only and (injured or health.health > health.max_health * stats.injury_ratio):
			return
		chance = cfg.melee_chance
	if _roll_infection(chance):
		set_infected(true)

func _roll_infection(chance: float) -> bool:
	if chance <= 0.0:
		return false
	if manager != null and manager.has_method("roll_infection"):
		return manager.roll_infection(chance)
	return randf() < chance

## Enfekte durumunu değiştirir. `announce`: unit_infected / unit_cured yayılsın mı.
func set_infected(value: bool, announce := true) -> void:
	if infected == value or not is_alive():
		return
	infected = value
	infected_days = 0
	cure_medicated = false
	cure_progress = 0.0
	if value:
		clear_orders()
		_drop_job()
		_release_patient()
		target = null
		rest_left = 0.0
		_set_state(State.INJURED)
	elif not injured:
		_release_caretaker()
		_set_state(State.IDLE)
	_apply_role()
	if announce:
		if value:
			EventBus.unit_infected.emit(self)
		else:
			EventBus.unit_cured.emit(self)

## Gün doğumunda UnitManager çağırır: enfeksiyon bir gün ilerler; süre dolunca birlik ölür (true döner),
## bir gün önce uyarı yayılır. `can_die` false ise ölüm ertesi sabaha kalır.
func advance_infection_day(can_die := true) -> bool:
	if not infected or not is_alive():
		return false
	var cfg := _infection_cfg()
	infected_days += 1 if can_die or infected_days + 1 < cfg.death_days else 0
	if infected_days >= cfg.death_days:
		_perishing = true
		health.take_damage(health.health + 1.0)
		return true
	if infected_days == cfg.death_days - cfg.warning_days_before:
		EventBus.unit_infection_warning.emit(self, cfg.death_days - infected_days)
	return false

## Enfeksiyondan ölüme kalan gün doğumu (enfekte değilse -1).
func infection_days_left() -> int:
	return _infection_cfg().death_days - infected_days if infected else -1

# --- Dinlenme (GDD 6.5 Resting) ---
## Gün doğumunda UnitManager çağırır: gece savaşan asker kısa süre dinlenir.
func on_day_started() -> void:
	if fought_tonight and role == Const.ROLE_SOLDIER and not needs_care() and is_alive():
		rest(stats.rest_after_night)
	fought_tonight = false

## `sec` evre saniyesi dinlenir (iş almaz, devriye yapmaz; asker menzildeki zombiye yine ateş eder).
## Emirli asker dinlenmez.
func rest(sec: float) -> void:
	if sec <= 0.0 or not is_alive() or has_order():
		return
	_drop_job()
	rest_left = sec
	_set_state(State.RESTING)

func _think_resting(delta: float) -> void:
	if DayNightManager.is_night():
		rest_left = 0.0
		return
	rest_left -= delta * maxf(DayNightManager.time_scale, 0.0)
	if role == Const.ROLE_SOLDIER:
		attack.attack_range = ranged_range()
		target = _find_zombie(attack.attack_range, delta)
		if target != null and attack.is_in_range(target):
			velocity.x = 0.0
			_face(target.global_position.x)
			_set_state(State.FIGHTING)
			attack.try_attack(target)
			return
	if not _move_to(_home_x(), State.RESTING):
		_set_state(State.RESTING)

func _think_injured(delta: float) -> void:
	if not _has_safe_hospital() and _seek_shelter():
		if not is_sheltered():
			return
	elif _move_to(_care_x(), State.INJURED):
		return
	else:
		velocity.x = 0.0
		_set_state(State.INJURED)
	if not is_instance_valid(caretaker):
		health.heal(stats.rest_heal_rate * delta * TechManager.modifier(&"heal_rate"))

# --- Asker ---
func _think_soldier(delta: float) -> void:
	attack.attack_range = ranged_range()
	var night := DayNightManager.is_night()
	var goal := order_x()
	var ordered := not is_nan(goal)
	# Keşif (KARARLAR 114): gündüz duvarın dışında liderin önündeki asker yerini bırakmaz, yürürken de menzilindekine
	# ateş eder; durmadan yürüyen liderle zombinin arasında kalır.
	if escort and ordered and _lead_dir != 0.0:
		target = _find_zombie(attack.attack_range, delta)
		if target != null and attack.is_in_range(target):
			attack.try_attack(target)
		if absf(goal - global_position.x) <= stats.escort_slack or not _move_to(goal, State.FOLLOWING):
			velocity.x = 0.0
			if target != null:
				_face(target.global_position.x)
			_set_state(State.FIGHTING if target != null else State.FOLLOWING)
		return
	# Lider uzaklaştıysa dövüş bırakılır: "Topla" askeri zombinin başından da çeker.
	if escort and ordered and absf(goal - global_position.x) > stats.escort_break:
		target = null
		_move_to(goal, State.FOLLOWING)
		return
	# Eşlik nöbetinden dönüş (KARARLAR 117): dönüş vakti gelmiş, duvarın dışındaki emirsiz asker menzilindeki zombiyle
	# oyalanmaz; içeri yürür, yürürken ateş eder. Yoksa geceyi dışarıda karşılardı.
	if not night and not ordered and _too_late_outside(global_position.x, stats.guard_return_margin):
		target = _find_zombie(attack.attack_range, delta)
		if target != null and attack.is_in_range(target):
			attack.try_attack(target)
		if not _move_to(_home_x(), State.MOVING):
			velocity.x = 0.0
		return
	# Emirli asker yerinden ateş eder, zombinin üstüne yürümez.
	var seeks := night and not ordered
	target = _find_zombie(maxf(stats.detect_range, attack.attack_range) if seeks else attack.attack_range, delta)
	if target != null:
		_face(target.global_position.x)
		if attack.is_in_range(target):
			velocity.x = 0.0
			_set_state(State.FIGHTING)
			if night:
				fought_tonight = true
			attack.try_attack(target)
			return
	if night and Targeting.is_alive(intercept):
		_move_to((intercept as Node2D).global_position.x, State.DEFENDING)
		return
	if target != null:
		# Gece: menzile girmek için savunma hattı içinde ilerle.
		var lim := _defense_limits()
		_set_state(State.FIGHTING)
		if not _move_to(clampf(target.global_position.x, lim.x, lim.y), State.FIGHTING):
			velocity.x = 0.0
		return
	if ordered:
		var slack := stats.escort_slack if escort else 0.0
		if absf(goal - global_position.x) <= slack or not _move_to(goal, State.FOLLOWING):
			velocity.x = 0.0
			_set_state(State.FOLLOWING if escort else State.DEFENDING)
		return
	if night:
		if not _move_to(_defend_anchor(), State.DEFENDING):
			_set_state(State.DEFENDING)
		return
	var post := guard_goal()
	if not is_nan(post):
		if not _move_to(post, State.FOLLOWING):
			_set_state(State.DEFENDING)
		return
	_patrol(delta)

## Gündüz eşlik nöbetinin yeri: yığının dış yanında `guard_offset` ötesi. Yığın verilmediyse, gece ya da duvara dönüş
## vakti geldiyse NAN (asker içeride devriyeye döner).
func guard_goal() -> float:
	if ward == null or not is_instance_valid(ward) or role != Const.ROLE_SOLDIER or DayNightManager.is_night():
		return NAN
	var x := ward.global_position.x
	var post := x + signf(x - settlement_x) * stats.guard_offset
	return NAN if _too_late_outside(post, stats.guard_return_margin) or _too_late_outside(global_position.x, stats.guard_return_margin) else post

## Şu an duvarın dışında eşlik nöbetinde mi (yürürken ya da yerinde).
func is_guarding() -> bool:
	return not has_order() and not is_nan(guard_goal())

## Emirle gidilecek x: liderin peşindeyse arkasındaki yeri, mevzideyse nöbet yeri; emir yoksa NAN.
func order_x() -> float:
	return escort_goal() if escort else hold_goal()

## Emir var mı (liderin peşinde ya da mevzide; köylüde kısa takip). Emirli asker UnitManager'ın yan dağılımına girmez.
func has_order() -> bool:
	return escort or is_holding() or is_called()

func is_holding() -> bool:
	return not is_nan(hold_x)

func clear_orders() -> void:
	if not has_order():
		return
	escort = false
	hold_x = NAN
	called_left = 0.0
	EventBus.unit_orders_changed.emit()

## Liderin peşindeki askerin duracağı x: liderin yerleşim tarafında, `escort_distance` geride; gündüz duvarın dışında
## liderin önünde, `escort_lead` ileride. Gece ve dönüş vakti gelince sınırın dışına çıkmaz, duvarın içinde bekler.
## Emir ya da lider yoksa NAN.
func escort_goal() -> float:
	return _leader_goal() if escort and role == Const.ROLE_SOLDIER else NAN

func _leader_goal() -> float:
	if not is_inside_tree():
		return NAN
	var p := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if p == null:
		return NAN
	var px := p.global_position.x
	@warning_ignore("integer_division")
	var back := stats.escort_distance + (escort_slot % ESCORT_ROW) * stats.escort_spacing + escort_slot / ESCORT_ROW * 6.0
	var x := px - signf(px - settlement_x) * back
	if DayNightManager.is_night() or _too_late_outside(px) or _too_late_outside(global_position.x):
		_lead_dir = 0.0
		return _inside_x(x)
	# Gündüz duvarın dışında asker liderin gittiği yönde, önünde yürür (KARARLAR 114): zombiyle önce o karşılaşır.
	if role == Const.ROLE_SOLDIER and _is_outside(px):
		return px + _lead_side(px) * (stats.escort_lead + back - stats.escort_distance)
	_lead_dir = 0.0
	return x

## Liderin gidiş yönü (-1, +1): başta yerleşimden dışarı; lider ters yöne `escort_turn` kadar yürüyünce döner.
func _lead_side(px: float) -> float:
	if _lead_dir == 0.0:
		_lead_dir = 1.0 if px >= settlement_x else -1.0
		_lead_ref = px
	if (px - _lead_ref) * _lead_dir >= 0.0:
		_lead_ref = px
	elif absf(px - _lead_ref) > stats.escort_turn:
		_lead_dir = -_lead_dir
		_lead_ref = px
	return _lead_dir

## Mevzi: gündüz duvar dışı da olabilir; gece ve dönüş vakti gelince sınırın içine çekilir. Emir yoksa NAN.
func hold_goal() -> float:
	if is_holding() and (DayNightManager.is_night() or _too_late_outside(hold_x)):
		return _inside_x(hold_x)
	return hold_x

func _inside_x(x: float) -> float:
	return manager.clamp_inside(x) if manager != null and manager.has_method("clamp_inside") else x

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

func _defend_anchor() -> float:
	return _home_x() if is_nan(defend_x) else defend_x

## Askerin gece hareket edebileceği x aralığı: dış sınır (duvarın içi) ile savunma noktasının
## yerleşime doğru `leash` kadar ötesi arası. Emirliyse yerinin iki yanına `leash`, yine sınırın içinde.
func _defense_limits() -> Vector2:
	var order := order_x()
	if not is_nan(order):
		return Vector2(_inside_x(order - stats.leash), _inside_x(order + stats.leash))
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
	# İz, sıkışık dururken yana açılmış çizimden çıkar (`CrowdSpread`).
	var drawn := VisualComponent.of(self)
	var from := Vector2(0, -stats.soldier_body_size.y * 0.6) + (drawn.position if drawn != null else Vector2.ZERO)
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
			or moving_state == State.DEFENDING or moving_state == State.FOLLOWING or moving_state == State.RESTING) \
			and _is_outside(global_position.x):
		speed *= stats.outside_speed_mult
	elif moving_state == State.FOLLOWING:
		speed *= stats.follow_speed_mult
	if _safe_left > 0.0:
		speed = maxf(speed, stats.move_speed * stats.disarmed_speed_mult)
	velocity.x = signf(dx) * speed
	_face(x)
	_set_state(moving_state)
	return true

func _face(x: float) -> void:
	var dx := x - global_position.x
	if dx != 0.0:
		_visual.scale.x = signf(dx)
		if _cargo_sprite != null:
			_place_cargo()

func _set_state(s: State) -> void:
	if state == s:
		return
	state = s
	# Karargâh'ın içindeyken görünmez ve hedef alınmaz.
	visible = s != State.SHELTERED
	_refresh_targetable()
	state_changed.emit(s)

func _refresh_targetable() -> void:
	health.untargetable = state == State.SHELTERED or state == State.FLED or _safe_left > 0.0

# --- Kademeli kayıp (KARARLAR 109) ---
## Can sıfırlandı (`HealthComponent.on_fatal`): true dönerse birlik ölmedi, yerine bir basamak düştü.
func _on_fatal(_source: Node) -> bool:
	if not is_alive():
		return true
	if _perishing or manager == null or not manager.has_method("loss_of"):
		return false
	match manager.loss_of(self):
		&"disarm":
			_be_disarmed()
		&"flee":
			_flee_to_camp()
		_:
			return false
	return true

## Asker silahını olduğu yerde (duvarın içinde) düşürür, yaralı köylü olur ve bakım noktasına ya da Karargâh'a koşar.
func _be_disarmed() -> void:
	manager.drop_weapon(global_position.x)
	silent = true
	health.set_health(health.max_health * stats.disarmed_health_ratio)
	silent = false
	pending_role = &""
	set_injured(true, false)
	set_role(Const.ROLE_WORKER)
	_safe_left = stats.disarmed_safe_sec
	_refresh_targetable()
	EventBus.unit_disarmed.emit(self)

## Yerleşimden ayrılır: o an kampın sırasına yazılır, kendisi kısa süre koşup kaybolur (yolda takılacak bir yeri
## yoktur). Silahı ödenmiş ama askıya varmamış köylünün silahı yere düşer. Sırtındaki yük kaybolur.
func _flee_to_camp() -> void:
	var back_as := pending_role if has_pending_role() else role
	if back_as == Const.ROLE_SOLDIER:
		manager.drop_weapon(global_position.x)
		back_as = Const.ROLE_WORKER
	var camp_x: float = manager.send_to_camp(self, back_as)
	end_call()
	_drop_job()
	_release_patient()
	_release_caretaker()
	set_cargo(&"", 0)
	pending_role = &""
	target = null
	attack.enabled = false
	remove_from_group(Const.GROUP_UNITS)
	_flee_dir = signf(camp_x - global_position.x)
	_face(camp_x)
	_set_state(State.FLED)
	EventBus.unit_fled.emit(self)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, stats.flee_show_sec).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(queue_free)

# --- Ölüm ---
func _die() -> void:
	if state == State.DEAD:
		return
	_set_state(State.DEAD)
	_drop_job()
	_release_patient()
	set_cargo(&"", 0)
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
