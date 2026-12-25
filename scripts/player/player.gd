class_name Player
extends CharacterBody2D
## Oyuncu karakteri, lider (GDD 5). Yalnızca sağa/sola yürür; dururken `Gun` çocuğu (PlayerGun) yakındaki
## zombiye kendiliğinden ateş eder, yürürken edemez (KARARLAR 80).
## Girdi eylemleri: move_left, move_right, interact (dokunmatik kontroller de bu eylemleri tetikler).
## Koşu (A3, GDD 5.3): çubuğu sonuna itmek yürütür; parmak çubuğun dış halkasında `LeaderConfig.run_hold_sec`
## durunca (VirtualJoystick) hız ×`run_multiplier`. Dayanıklılık `Stamina` çocuğunda (PlayerStamina). Masaüstünde
## Shift yalnızca test içindir. Çanta `Bag` çocuğunda (PlayerBag).
## Bedelli nesnede `interact` basılı tutulur, yuvalar dolunca ödenir (`payment`, HoldPayment); bedelsizde kısa
## dokunuş yeter. Ödeme yalnız dururken ilerler.
## Canı bitince düşer (`is_dead`): çantası boşalır, `LeaderConfig.down_sec` sonra Karargâh'ta ayağa kalkar
## (KARARLAR 82). Karargâh henüz kurulmadıysa gece hemen biter ve lider sabah iskelenin yanında kalkar.

const ZOMBIES: Array[StringName] = [Const.GROUP_ZOMBIES]

@export var speed := 110.0
## Koşu hız çarpanı.
@export var run_multiplier := 1.6
@export var gravity := 900.0
## Doğuşta PlayerSpawn işaretçisinin konumuna yerleş.
@export var use_spawn_marker := true
## Karakter yarı genişliği (harita sınırında durma payı).
@export var half_width := 8.0
## Kameranın karakterin yukarısına kayması. -90: zemin (y = 0) 640x360 ekranda ~%75 yüksekliğe gelir (ART-BIBLE).
## Offset değil konum kullanılır: Camera2D offset'i limitlerden sonra uygulandığı için zemini ekran dışına itiyordu.
@export var camera_offset_y := -90.0
@export var camera_smoothing := 6.0

## Biten bir etkileşimden sonra dokunuşların yok sayıldığı süre (sn).
@export var tap_lock_sec := 0.5

var _tap_lock := 0.0
var current_target: Interactable = null
## Basılı tutarak ödeme.
var payment: HoldPayment
## Düştü, henüz ayağa kalkmadı.
var is_dead := false
var _down_left := 0.0
var _bag_lost := false
## Silahın şu anki hedefi (yoksa null); Animator lideri ona döndürür.
var target: Node2D = null
var bounds_left := -2000.0
var bounds_right := 2000.0
## Bu karede koşuyor mu.
var is_running := false
## Testler için: >= 0 ise joystick yerine bu koşu isteği kullanılır (0/1).
var run_input_override := -1

@onready var health: HealthComponent = $HealthComponent
@onready var interact_area: Area2D = $InteractArea
@onready var camera: Camera2D = $Camera2D
@onready var stamina: PlayerStamina = $Stamina
@onready var bag: PlayerBag = $Bag
@onready var gun: PlayerGun = $Gun

func _ready() -> void:
	payment = HoldPayment.new(gun.config)
	add_to_group(Const.GROUP_PLAYER)
	add_to_group(Const.GROUP_SAVEABLE)
	_find_world_nodes()
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	health.max_health = Balance.PLAYER_MAX_HEALTH
	health.set_health(Balance.PLAYER_MAX_HEALTH)
	set_view_offset(NAN)
	camera.position_smoothing_enabled = camera_smoothing > 0.0
	camera.position_smoothing_speed = camera_smoothing
	camera.limit_left = int(bounds_left)
	camera.limit_right = int(bounds_right)

func _find_world_nodes() -> void:
	var root: Node = owner if owner != null else get_tree().current_scene
	if root == null:
		return
	var left := root.get_node_or_null("WorldBounds/Left") as Node2D
	var right := root.get_node_or_null("WorldBounds/Right") as Node2D
	if left != null:
		bounds_left = left.global_position.x
	if right != null:
		bounds_right = right.global_position.x
	var spawn := root.get_node_or_null("PlayerSpawn") as Node2D
	if use_spawn_marker and spawn != null:
		global_position = spawn.global_position

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	var axis := 0.0 if is_dead else Input.get_axis("move_left", "move_right")
	step_movement(axis, wants_run(), delta)
	move_and_slide()
	apply_bounds()
	_tap_lock = maxf(_tap_lock - delta, 0.0)
	_tick_down(delta)
	bag.tick(delta, global_position.x)
	target = gun.tick(delta, not is_dead and not GameState.is_game_over, velocity.x)
	_refresh_target()
	if payment.tick(delta, self, current_target, absf(velocity.x) < gun.config.stand_speed):
		_tap_lock = tap_lock_sec

## Oyun duraklarken parmağın kalktığı duyulmaz: yarım ödeme geri alınır.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and payment != null:
		payment.cancel()

## Yatay hızı ve dayanıklılığı bir adım ilerletir (koşu yalnız hareket ederken).
func step_movement(axis: float, run_request: bool, delta: float) -> void:
	var moving := absf(axis) > 0.01
	is_running = stamina.tick(delta, run_request and moving and not is_dead)
	velocity.x = axis * speed * (run_multiplier if is_running else 1.0)

## Koşma isteği: joystick'in dış halkası yeterince tutuldu ya da (masaüstü testi) Shift basılı.
func wants_run() -> bool:
	if run_input_override >= 0:
		return run_input_override > 0
	if VirtualJoystick.run_requested:
		return true
	return Input.is_key_pressed(KEY_SHIFT)

## Karakteri harita sınırları içinde tutar.
func apply_bounds() -> void:
	var lo := bounds_left + half_width
	var hi := bounds_right - half_width
	if position.x < lo or position.x > hi:
		position.x = clampf(position.x, lo, hi)
		velocity.x = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("interact"):
		payment.release()
		return
	if not event.is_action_pressed("interact"):
		return
	if not is_dead and payment.begin(current_target, self):
		return
	if _tap_lock > 0.0:
		return
	var t := current_target
	# İnşaat başlayınca ya da yığın bitince seçim komşu nesneye atlar: art arda dokunuş onu etkilemesin.
	if try_interact() and (not is_instance_valid(t) or not t.can_interact(self)):
		_tap_lock = tap_lock_sec

## Seçili nesneyle hemen etkileşir (bedelliyse basılı tutmadan öder: botlar ve testler). Etkileşim olduysa true.
func try_interact() -> bool:
	if is_dead or current_target == null or not is_instance_valid(current_target):
		return false
	current_target.interact(self)
	return true

func _refresh_target() -> void:
	# Silinmiş nesne null'a eşit sayılır, `_set_target(null)` onu temizlemez.
	if not is_instance_valid(current_target):
		current_target = null
	var candidates: Array = []
	if not is_dead:
		candidates.assign(interact_area.get_overlapping_areas())
		# Ödeme sürerken yakında yeni bir nesne belirse de (dolan yığın) hedef değişmez.
		if payment.is_pressed() and is_instance_valid(payment.target) and candidates.has(payment.target) and payment.target.can_interact(self):
			_set_target(payment.target)
			return
	update_target(candidates)

## Adaylar arasından en yakın ve etkileşilebilir olanı seçer; değiştiyse sinyal yayar.
func update_target(candidates: Array) -> void:
	_set_target(pick_target(candidates))

func pick_target(candidates: Array) -> Interactable:
	var usable: Array[Interactable] = []
	for c in candidates:
		if is_instance_valid(c) and c is Interactable and (c as Interactable).can_interact(self) and not _hidden_now(c):
			usable.append(c)
	# Görevin istediği nesne, bitişiğindeki başka bir nesne yüzünden kaçırılmasın.
	var wanted: Array = []
	if usable.size() > 1:
		var qm := QuestManager.find(get_tree())
		if qm != null:
			wanted = qm.main_targets()
	var has_work := usable.size() > 1 and usable.any(_is_payable_work)
	var best: Interactable = null
	var best_dist := INF
	for it in usable:
		var d := global_position.distance_to(it.global_position)
		# Boş nokta bir kez kurulur, yerdeki silah ve belge bir kez alınır. Duvar, kişi gibi hedefler ise yalnız önlerinde dururken önceliklidir:
		# günlerce hedef kalabilirler, yanlarındaki nesne de seçilebilsin.
		var site := it as BuildSite
		# İkmal sandığı ve bonus panosu da geçicidir: satır onları isterken etkileşim alanının tamamında önceliklidir.
		# Belge bedelsiz ve tek dokunuştur; kampın dibindeki belge bekleyenlerin isteminin altında kalmasın (KARARLAR 117).
		var is_once := it is DroppedWeapon or it is DocumentPickup or it is SupplyDrop or it is MilestonePoint or (site != null and site.state == BuildSite.State.EMPTY)
		# Sandık ve yığın, dibindeki duvarın ödenebilir işini örtmesin.
		if has_work and (it is SupplyCache or it is ResourcePickup):
			d += gun.config.quest_target_bonus * 0.5
		# Bekleyen ikmal sandığı Karargâh ile askının arasındadır ve 60 sn sonra gider: satır istemese de bir şey bırakacaksa
		# iki yanındaki kalıcı istemlerin önüne geçer (KARARLAR 117). Satır da istiyorsa öncelik bir kez verilir.
		var drop := it as SupplyDrop
		if drop != null and drop.is_worth_paying() and not wanted.has(it):
			d -= gun.config.quest_target_bonus
		if wanted.has(it) and (is_once or d <= gun.config.quest_target_bonus * 0.5):
			d -= gun.config.quest_target_bonus
		if d < best_dist:
			best_dist = d
			best = it
	return best

## Onarımı ya da kazığı şimdi ödenebilen duvar mı. İkisi de kısa sürede biter: yanındaki sandık uzun süre örtülü kalmaz.
func _is_payable_work(it: Interactable) -> bool:
	var site := it as BuildSite
	if site == null or (site.repair_wall() == null and site.stake_wall() == null):
		return false
	var cost := it.pay_cost(self)
	return not cost.is_empty() and ResourceManager.can_afford(cost)

## Gece dövüşünde istemler ekranı kapatmasın: yakında zombi varken inşa noktası (boş ya da kurulu), kaynak yığını ve
## sandık seçilmez. Kilitli yükseltme gece hiç çıkmaz; araştırma balonu yerleşimin hiçbir yerinde zombi kalmayınca açılır.
func _hidden_now(it: Interactable) -> bool:
	var site := it as BuildSite
	if (site == null and not it is ResourcePickup and not it is SupplyCache) or not DayNightManager.is_night():
		return false
	if site != null and site.desk_research() != null and _is_zombie_within(gun.config.trip_home_px * 2.0):
		return true
	return (site != null and site.state == BuildSite.State.BUILT and site.pay_cost(self).is_empty()) or is_in_night_fight()

## Gece ve yakında (`LeaderConfig.fight_radius`) zombi var.
func is_in_night_fight() -> bool:
	return DayNightManager.is_night() and not is_dead and _is_zombie_within(gun.config.fight_radius)

func _is_zombie_within(px: float) -> bool:
	return TargetIndex.nearest_in_groups(get_tree(), ZOMBIES, global_position, px) != null

## Kameranın lidere göre yüksekliği (bölge ortamı belirler, `RegionAmbience.camera_offset_y`); NAN: harita geneli.
func set_view_offset(y: float) -> void:
	var o := camera_offset_y if is_nan(y) else y
	camera.position = Vector2(0, o)
	camera.limit_bottom = int(-o + 180.0)

func _set_target(t: Interactable) -> void:
	if t == current_target:
		return
	current_target = t
	EventBus.interaction_target_changed.emit(t)

func _on_health_changed(current: float, maximum: float) -> void:
	EventBus.player_health_changed.emit(current, maximum)

func _on_died() -> void:
	if is_dead:
		return
	is_dead = true
	velocity.x = 0.0
	_set_target(null)
	_bag_lost = not bag.is_empty()
	bag.clear()
	_down_left = gun.config.down_sec
	# Karargâhsız gecenin savunulacak yeri yok: lider de düşünce gün doğar, zombiler çekilir.
	if SettlementBounds.headquarters(get_tree()) == null:
		DayNightManager.end_night_early(_down_left)
	EventBus.player_died.emit()

func _tick_down(delta: float) -> void:
	if not is_dead or GameState.is_game_over:
		return
	_down_left -= delta
	if _down_left > 0.0 or (DayNightManager.is_early_dawn() and SettlementBounds.headquarters(get_tree()) == null):
		return
	stand_up()

## Düşen lideri Karargâh'ta (kurulmadıysa iskelesinin yanında) ayağa kaldırır.
func stand_up() -> void:
	is_dead = false
	_down_left = 0.0
	global_position.x = SettlementBounds.hq_x(get_tree())
	velocity = Vector2.ZERO
	health.set_health(health.max_health * gun.config.revive_health_ratio)
	camera.reset_smoothing()
	EventBus.player_revived.emit(_bag_lost)
	_bag_lost = false

# --- Kayıt sözleşmesi (F) ---
func get_save_id() -> String:
	return "player"

func get_save_data() -> Dictionary:
	return {"x": global_position.x, "y": global_position.y, "health": health.health, "bag": bag.to_save(), "gun": gun.to_save()}

func load_save_data(data: Dictionary) -> void:
	global_position = Vector2(float(data.get("x", global_position.x)), float(data.get("y", global_position.y)))
	velocity = Vector2.ZERO
	var hp := float(data.get("health", health.max_health))
	is_dead = false
	if hp > 0.0:
		health.set_health(hp)
	# A3: 1.1.0 öncesi kayıtta "bag" yok: çanta boş başlar.
	bag.from_save(data.get("bag", {}))
	# Aşama 1a öncesi kayıtta "gun" yok: mermi dolu başlar.
	gun.from_save(data.get("gun"))
	# Yerdeyken alınmış kayıt: Karargâh'ta ayakta başlar.
	if hp <= 0.0:
		stand_up()
	camera.reset_smoothing()
