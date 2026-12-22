extends Node
## A. Oyuncu testleri: etkileşim seçimi, ölüm/can sinyalleri, sınırlar, joystick, güvenli alan.

var failures := 0

class BlockedInteractable extends Interactable:
	func can_interact(_actor: Node) -> bool:
		return false

## Bir kez kullanılan nesne (başlayan inşaat, biten yığın gibi).
class OnceInteractable extends Interactable:
	var used := false
	func can_interact(_actor: Node) -> bool:
		return not used
	func _on_interact(_actor: Node) -> void:
		used = true

class CountingInteractable extends Interactable:
	var count := 0
	func _on_interact(_actor: Node) -> void:
		count += 1

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _make(cls: GDScript, x: float) -> Interactable:
	var it: Interactable = cls.new()
	it.position = Vector2(x, 0)
	add_child(it)
	return it

func run() -> int:
	var scene: PackedScene = load("res://scenes/player/player.tscn")
	var player: Player = scene.instantiate()
	add_child(player)
	player.global_position = Vector2.ZERO
	check(player.is_in_group(Const.GROUP_PLAYER), "oyuncu 'player' grubunda")
	check(player.collision_layer == 2 and player.collision_mask == Const.layer_bit(Const.LAYER_WORLD) | Const.layer_bit(Const.LAYER_OBSTACLES), "oyuncu katman 2, maske world + obstacles")
	check(is_equal_approx(player.health.max_health, Balance.PLAYER_MAX_HEALTH), "can = Balance.PLAYER_MAX_HEALTH")

	# Etkileşim seçimi
	var far := _make(CountingInteractable, 40.0) as CountingInteractable
	var near := _make(CountingInteractable, 10.0) as CountingInteractable
	var blocked := _make(BlockedInteractable, 2.0)
	var changes: Array = []
	var on_change := func(t: Node) -> void: changes.append(t)
	EventBus.interaction_target_changed.connect(on_change)
	player.update_target([far, near, blocked])
	check(player.current_target == near, "en yakın etkileşilebilir seçilir (engelli atlanır)")
	check(changes.size() == 1 and changes[0] == near, "hedef değişince sinyal yayılır")
	player.update_target([far, near, blocked])
	check(changes.size() == 1, "hedef aynıysa sinyal tekrarlanmaz")
	player.update_target([far])
	check(player.current_target == far and changes.size() == 2, "hedef değişimi")
	player.update_target([blocked])
	check(player.current_target == null and changes.size() == 3 and changes[2] == null, "uygun nesne yoksa null yayılır")
	player.update_target([near])
	check(player.try_interact(), "try_interact true")
	check(near.count == 1 and far.count == 0, "interact() seçili nesneyi çağırır")
	# Eylem olayı ile etkileşim
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	player._unhandled_input(ev)
	check(near.count == 2, "interact eylemi etkileşimi tetikler")
	# Tek kullanımlık nesneden hemen sonraki dokunuş komşu nesneyi etkilemez; kısa süre sonra etkiler.
	var once := _make(OnceInteractable, 1.0) as OnceInteractable
	player.update_target([once, near])
	player._unhandled_input(ev)
	player.update_target([once, near])
	player._unhandled_input(ev)
	check(once.used and player.current_target == near and near.count == 2, "art arda dokunuş komşu nesneye geçmez")
	player._tap_lock = 0.0
	player._unhandled_input(ev)
	check(near.count == 3, "bekleme bitince komşu nesne kullanılır")
	once.free()
	near.free()
	player.update_target([])
	EventBus.interaction_target_changed.disconnect(on_change)
	far.free()
	blocked.free()

	# Sınırlar
	player.bounds_left = -100.0
	player.bounds_right = 100.0
	player.position.x = 500.0
	player.apply_bounds()
	check(is_equal_approx(player.position.x, 100.0 - player.half_width), "sağ sınır")
	player.position.x = -500.0
	player.apply_bounds()
	check(is_equal_approx(player.position.x, -100.0 + player.half_width), "sol sınır")

	# Can ve ölüm
	var hp_events: Array = []
	var on_hp := func(c: float, m: float) -> void: hp_events.append([c, m])
	var deaths := [0]
	var on_death := func() -> void: deaths[0] += 1
	EventBus.player_health_changed.connect(on_hp)
	EventBus.player_died.connect(on_death)
	HealthComponent.of(player).take_damage(30.0)
	check(hp_events.size() == 1 and is_equal_approx(hp_events[0][0], 70.0), "player_health_changed yayılır")
	check(deaths[0] == 0 and not player.is_dead, "henüz ölmedi")
	HealthComponent.of(player).take_damage(1000.0)
	check(deaths[0] == 1 and player.is_dead, "player_died bir kez yayılır")
	HealthComponent.of(player).take_damage(10.0)
	check(deaths[0] == 1, "ölüden sonra tekrar yayılmaz")
	check(not player.try_interact(), "ölü oyuncu etkileşemez")
	EventBus.player_health_changed.disconnect(on_hp)
	EventBus.player_died.disconnect(on_death)
	GameState.reset()
	player.queue_free()

	# Joystick
	var joy := VirtualJoystick.new()
	joy.size = Vector2(130, 110)
	add_child(joy)
	joy.set_value(0.6)
	check(is_equal_approx(Input.get_action_strength("move_right"), 0.6), "joystick sağ eylemi")
	joy.set_value(-1.0)
	check(Input.get_action_strength("move_right") == 0.0 and Input.get_action_strength("move_left") > 0.9, "joystick sol eylemi")
	joy.set_value(0.0)
	check(Input.get_action_strength("move_left") == 0.0, "joystick bırakılınca eylem biter")
	joy.queue_free()

	# Güvenli alan
	var ins := TouchControls.compute_insets(Rect2i(50, 0, 2300, 1080), Vector2i.ZERO, Vector2i(2400, 1080), Vector2(800, 360), Vector2i(2400, 1080))
	check(is_equal_approx(ins.x, 50.0 / 3.0) and is_equal_approx(ins.z, 50.0 / 3.0) and ins.y == 0.0 and ins.w == 0.0, "güvenli alan boşlukları")
	check(TouchControls.compute_insets(Rect2i(), Vector2i.ZERO, Vector2i.ZERO, Vector2(640, 360), Vector2i.ZERO) == Vector4.ZERO, "güvenli alan yoksa sıfır")
	return failures
