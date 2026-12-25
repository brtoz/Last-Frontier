class_name CharacterAnimator
extends Node
## Oyuncu, birlik ve zombi durumlarını VisualComponent animasyonlarına bağlar (S, GDD 13.3).
## Varlığın betiğine dokunmaz: üst düğümün durumunu okur, sinyallerini dinler. Sahnede
## VisualComponent'ten SONRA eklenir (adı "Animator").
##
## Eşleme:
##   hareket → walk; hız `run_speed` üstündeyse run (yoksa walk)
##   birlik WORKING → work · FIGHTING/DEFENDING dururken → defend · INJURED dururken → injured
##   saldırı (AttackComponent.attacked/fired) → attack, animasyon süresince; oyuncuda `attack` karesi yok,
##          kolunu uzattığı `interact` oynar (yanında namlu ışığı)
##   hasar (HealthComponent.damaged) → zombi `hit`, oyuncu `injured` (kısa); hepsinde kısa kırmızı parlama
##   ölüm → zombi/birlik: düğüm silinse de oynayan bağımsız ceset (Fx.remains), sonra solar;
##          oyuncu silinmez, death son karede kalır; ayağa kalkınca (`player_revived`) normale döner.
## Yön: hareket yönü, hedef varsa hedefe doğru (`face()`).
## Kare dosyası: birlik rolüne (units/<rol>), zombi türüne (zombies/<stats.id>) göre çalışma anında
## seçilir; rol değişince yeni dosyaya geçer. Dosya yoksa yer tutucu görünür kalır.
## Ekran dışındayken sprite durur (Art Bible 9).

enum Kind { PLAYER, UNIT, ZOMBIE }

@export var kind: Kind = Kind.ZOMBIE
## Bu yatay hızın üstünde run oynar (oyuncu: joystick tam itilince).
@export var run_speed := 55.0
## Kare dosyasını rol/türe göre kendisi seçer. false: VisualComponent'teki dosya kalır (test).
@export var auto_frames := true
## Ölümden sonra cesedin son karede bekleme süresi (sn).
@export var corpse_hold := 1.2
## Hasar parlamasının süresi (sn).
@export var flash_time := 0.08
## Oyuncunun hasar aldıktan sonra injured oynama süresi (sn).
@export var hurt_time := 0.35

## Oyuncunun atışta kolunu uzatma süresi (sn).
const SHOOT_POSE_SEC := 0.3
## Lider asker ve köylülerin önünde çizilir: kalabalıkta kaybolmaz.
const LEADER_Z := 2
## Kalabalığın arka sırasındakinin tonu: öndekinden ayrılır.
const BACK_TINT := Color(0.78, 0.8, 0.84)
const FLASH_COLOR := Color(1.0, 0.55, 0.55)
## Zombi/birlik durum sabitleri (Zombie.State, Unit.State ile aynı sıra).
const Z_ATTACK := 2
const Z_DEAD := 4
const U_WORKING := 2
const U_DEFENDING := 4
const U_FIGHTING := 5
const U_DEAD := 6
const U_INJURED := 7

var body: Node2D
var visual: VisualComponent
var _frames_key := ""
var _frames_token: Variant = -1
var _transient: StringName = &""
var _transient_left := 0.0
var _flash_left := 0.0
var _dead := false
var _on_screen := true
## Kalabalığın arka sırasında olma payı (0..1; yumuşak geçer).
var _back := 0.0

func _ready() -> void:
	body = get_parent() as Node2D
	visual = VisualComponent.of(body)
	if body == null or visual == null:
		set_process(false)
		return
	var hc := HealthComponent.of(body)
	if hc:
		hc.damaged.connect(_on_damaged)
		hc.died.connect(_on_died)
	var atk := body.get_node_or_null("AttackComponent")
	if atk:
		if atk.has_signal("attacked"):
			atk.attacked.connect(_on_attacked)
		if atk.has_signal("fired"):
			atk.fired.connect(_on_fired)
	if body.has_signal("roared"):
		body.roared.connect(_on_roared)
	if kind == Kind.PLAYER:
		EventBus.interaction_target_changed.connect(_on_target_changed)
		EventBus.player_revived.connect(_on_player_revived)
	var notifier := VisibleOnScreenNotifier2D.new()
	notifier.rect = Rect2(-32, -64, 64, 64)
	visual.add_child(notifier)
	notifier.screen_entered.connect(_set_on_screen.bind(true))
	notifier.screen_exited.connect(_set_on_screen.bind(false))
	sync_frames()
	VisualKit.fit_feet(visual)
	if kind == Kind.PLAYER:
		visual.z_index = LEADER_Z
	_light_rim()
	update_animation()

func _process(delta: float) -> void:
	if _transient_left > 0.0:
		_transient_left -= delta
		if _transient_left <= 0.0:
			_transient = &""
	if _flash_left > 0.0:
		_flash_left -= delta
		if visual.sprite:
			visual.sprite.modulate = FLASH_COLOR if _flash_left > 0.0 else Color.WHITE
	if not _on_screen:
		return
	sync_frames()
	update_animation()
	var tint := DayNightVisual.figure_tint
	if kind == Kind.UNIT:
		_spread(delta)
		_back = move_toward(_back, float(CrowdSpread.is_back(body)), delta * 4.0)
		if _back > 0.0:
			tint *= Color.WHITE.lerp(BACK_TINT, _back)
	if visual.sprite != null and visual.sprite.self_modulate != tint:
		visual.sprite.self_modulate = tint

## Türün ortak gece kenar ışığı.
func _light_rim() -> void:
	if visual.sprite != null and visual.sprite.material == null:
		visual.sprite.material = RimLight.shared([RimLight.LEADER, RimLight.UNIT, RimLight.ZOMBIE][kind])

## Sıkışan birliğin çizimini yana ve derinliğe açar (`CrowdSpread`); gövdesi yerinde kalır.
func _spread(delta: float) -> void:
	var goal := CrowdSpread.offset_of(body)
	if visual.position != goal:
		visual.position = visual.position.move_toward(goal, CrowdSpread.SPEED * delta)
		visual.z_index = int(goal.y > 0.0)

## Rol/türe uygun kare dosyasını yükler (değiştiyse).
func sync_frames() -> void:
	if not auto_frames:
		return
	var token: Variant = _token()
	if is_same(token, _frames_token):
		return
	_frames_token = token
	var path := expected_frames_path()
	if path == _frames_key:
		return
	_frames_key = path
	if path == visual.frames_path and visual.has_frames():
		return
	VisualKit.apply_frames(visual, VisualKit.load_frames(path))
	_light_rim()

## Kare dosyasını belirleyen değer (rol ya da zombi verisi); değişmedikçe yol yeniden kurulmaz.
func _token() -> Variant:
	match kind:
		Kind.UNIT:
			return body.get("role")
		Kind.ZOMBIE:
			return body.get("stats")
	return 0

## Bu karakterin şu anki rol/türüne göre beklenen kare dosyası.
func expected_frames_path() -> String:
	match kind:
		Kind.PLAYER:
			return VisualKit.frames_path("characters", "player")
		Kind.UNIT:
			var role: Variant = body.get("role")
			return VisualKit.frames_path("units", String(role) if role != null else "worker")
	var st: Variant = body.get("stats")
	var id := "walker"
	if st is Resource and st.get("id") != null:
		id = String(st.get("id"))
	return VisualKit.frames_path("zombies", id)

## Durumdan animasyonu seçer ve oynatır.
func update_animation() -> void:
	if _dead or visual == null:
		return
	_update_facing()
	var anim := desired_animation()
	if anim != &"":
		visual.play(anim)

## Şu anki durum için animasyon adı (kare dosyasında olmayanlar yedeğe düşer).
func desired_animation() -> StringName:
	var f := visual.frames
	var vx := _horizontal_speed()
	var moving := vx > 2.0
	# Etkileşim animasyonu yürümeyi örtmez: karakter hareket ediyorsa kısa animasyon bırakılır
	# (yoksa yerde kayıyor gibi görünür).
	if _transient == &"interact" and moving:
		_transient = &""
		_transient_left = 0.0
	if _transient != &"":
		var t := VisualKit.pick(f, [_transient])
		if t != &"":
			return t
	var state: int = int(body.get("state")) if body.get("state") != null else -1
	match kind:
		Kind.PLAYER:
			if bool(body.get("is_dead")):
				return VisualKit.pick(f, [&"death", &"idle"])
		Kind.UNIT:
			if not moving:
				match state:
					U_WORKING:
						return VisualKit.pick(f, [&"work", &"idle"])
					U_DEFENDING, U_FIGHTING:
						return VisualKit.pick(f, [&"defend", &"idle"])
					U_INJURED:
						return VisualKit.pick(f, [&"injured", &"idle"])
			elif state == U_WORKING:
				return VisualKit.pick(f, [&"work", &"walk", &"idle"])
	if moving:
		if vx >= run_speed:
			return VisualKit.pick(f, [&"run", &"walk", &"idle"])
		return VisualKit.pick(f, [&"walk", &"idle"])
	return VisualKit.pick(f, [&"idle"])

func _horizontal_speed() -> float:
	if body is CharacterBody2D:
		var cb := body as CharacterBody2D
		# Duvara dayanan zombi: hız var ama yer değiştirmiyor → yürümüyor.
		if cb.is_on_wall() and absf(cb.get_real_velocity().x) < 1.0:
			return 0.0
		return absf(cb.velocity.x)
	return 0.0

func _update_facing() -> void:
	var t: Variant = body.get("target")
	if is_instance_valid(t) and t is Node2D:
		var dx := (t as Node2D).global_position.x - body.global_position.x
		if absf(dx) > 1.0:
			visual.face(dx)
			return
	if body is CharacterBody2D:
		var vx := (body as CharacterBody2D).velocity.x
		if absf(vx) > 1.0:
			visual.face(vx)

## Kısa süreli animasyon (saldırı, vurulma). Süre verilmezse animasyon uzunluğu.
func play_transient(anim: StringName, duration := -1.0) -> void:
	if _dead:
		return
	var a := VisualKit.pick(visual.frames, [anim])
	if a == &"":
		return
	_transient = a
	_transient_left = duration if duration > 0.0 else maxf(VisualKit.anim_length(visual.frames, a), 0.1)
	if visual.sprite and visual.sprite.animation == a:
		visual.sprite.stop()
	visual.play(a)

func _set_on_screen(value: bool) -> void:
	_on_screen = value
	if visual.sprite:
		visual.sprite.speed_scale = 1.0 if value else 0.0

func is_on_screen() -> bool:
	return _on_screen

# --- Olaylar ---
func _on_damaged(_amount: float, _source: Node) -> void:
	if _dead:
		return
	var hc := HealthComponent.of(body)
	if hc and hc.health <= 0.0:
		return
	_flash_left = flash_time
	match kind:
		Kind.ZOMBIE:
			play_transient(&"hit")
			Fx.effect(body, &"blood", body.global_position + Vector2(0, -16), -visual.facing())
		Kind.PLAYER:
			play_transient(&"injured", hurt_time)
			Fx.effect(body, &"blood_human", body.global_position + Vector2(0, -18), -visual.facing())
		Kind.UNIT:
			play_transient(&"hit")
			Fx.effect(body, &"blood_human", body.global_position + Vector2(0, -16), -visual.facing())

func _on_attacked(target: Node, _damage: float) -> void:
	if kind == Kind.PLAYER:
		visual.face((target as Node2D).global_position.x - body.global_position.x)
		play_transient(&"interact", SHOOT_POSE_SEC)
		Fx.muzzle_flash(body, body.global_position + Vector2(PlayerGun.MUZZLE.x * visual.facing(), PlayerGun.MUZZLE.y), visual.facing())
		return
	play_transient(&"attack")
	if kind == Kind.UNIT and String(body.get("role")) == String(Const.ROLE_SOLDIER):
		Fx.muzzle_flash(body, visual.global_position + Vector2(10.0 * visual.facing(), -19.0), visual.facing())
	elif kind == Kind.ZOMBIE and target is Node and (target as Node).is_in_group(Const.GROUP_BUILDINGS):
		var t2 := target as Node2D
		var x := (body.global_position.x + t2.global_position.x) * 0.5 if t2 else body.global_position.x
		Fx.effect(body, &"spark", Vector2(x, body.global_position.y - 14.0), visual.facing())

func _on_fired(_target: Node, _damage: float) -> void:
	play_transient(&"attack")
	Fx.effect(body, &"spit", body.global_position + Vector2(8.0 * visual.facing(), -22.0), visual.facing())

func _on_roared(_affected: int) -> void:
	play_transient(&"attack")
	Fx.roar(body, body.global_position)

func _on_died() -> void:
	if _dead:
		return
	if kind == Kind.PLAYER:
		_dead = true
		_transient = &""
		var a := VisualKit.pick(visual.frames, [&"death"])
		if a != &"":
			visual.play(a)
		return
	_dead = true
	var blood := &"blood" if kind == Kind.ZOMBIE else &"blood_human"
	Fx.effect(body, blood, body.global_position + Vector2(0, -12), -visual.facing())
	if not visual.has_frames():
		return
	var off := visual.sprite.offset + visual.position
	var corpse := Fx.remains(body, visual.frames, &"death", visual.sprite.flip_h, off, corpse_hold)
	if corpse:
		visual.visible = false

## Düşen lider ayağa kalktı.
func _on_player_revived(_bag_lost: bool) -> void:
	_dead = false
	update_animation()

func is_dead() -> bool:
	return _dead

# --- Oyuncu etkileşimi ---
var _watched: Node = null

func _on_target_changed(t: Node) -> void:
	if is_instance_valid(_watched) and _watched.has_signal("interacted") \
			and _watched.interacted.is_connected(_on_interacted):
		_watched.interacted.disconnect(_on_interacted)
	_watched = t
	if t != null and t.has_signal("interacted"):
		t.interacted.connect(_on_interacted)

func _on_interacted(actor: Node) -> void:
	if actor == body:
		play_transient(&"interact")
