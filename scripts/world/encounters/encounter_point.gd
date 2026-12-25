class_name EncounterPoint
extends Node2D
## Gündüz karşılaşma noktası (GDD 3.4). Bölgenin `Encounters` kapsayıcısına konur.
## Grup boyutu ve Runner oranı bölgenin `RegionData.danger_level` değerine göre artar
## (EncounterConfig). Zombiler noktanın altında doğar, dolaşma kipindedir (Zombie.enable_roam)
## ve gece dalgasına (WaveManager) karışmaz. Bölge devre dışı kalınca noktayla birlikte donarlar.
## Noktada grubun koruduğu küçük bir ödül (bölgenin öne çıkan kaynağı) durur: oyuncu grubu
## atlatıp ödülü kapabilir ya da durup sınırlı mermisiyle savaşabilir (KARARLAR 80; ölçüm: tests/test_lider.gd). Ödül alınınca `respawn_days` gün sonra yenisi çıkar.
## Grup temizlenirse `respawn_days` gün sonra yeniden dolar.
## Dolaşan zombiler oyuncuyu ve duvarın dışında onun peşindeki askeri hedefler (KARARLAR 114); öteki birlikleri değil. Kayıt: `encounter:<id>`; canlı zombiler kaydedilmez.

signal cleared(point: EncounterPoint)
signal respawned(point: EncounterPoint)

const GROUP_ENCOUNTER_ZOMBIES := &"encounter_zombies"
const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WALKER := preload("res://data/zombies/walker.tres")
const RUNNER := preload("res://data/zombies/runner.tres")
const BRUTE := preload("res://data/zombies/brute.tres")
const SPITTER := preload("res://data/zombies/spitter.tres")
const PICKUP_DIR := "res://scenes/world/pickups/"
const REWARD_OFFSET := 28.0

## Kayıt kimliği; boşsa düğüm adı. Haritada benzersiz olmalı.
## Grup bu günden önce ortaya çıkmaz (1: hemen). Oyun haritası ilk gün yerleşim çevresi sakin kalsın
## diye bunu 2 yapar (test_map.gd `encounter_first_day`).
@export var first_spawn_day := 1
@export var encounter_id := ""
@export var config: EncounterConfig
## >= 0 ise bölge verisi yerine bu tehlike seviyesi kullanılır (test için).
@export var danger_override := -1
## Boş değilse ödül türü; boşsa bölgenin öne çıkan kaynaklarından sıra ile seçilir.
@export var reward_type: StringName = &""
## Uzak görevlerin (Kasaba, Kemal, Dr. Leyla, Sanayi barikatı, Selim, Şehir, Sığınak) yolundaki nokta: ilk kez temizlenene kadar grup `EncounterConfig.gentle_first_size`
## boyundadır (KARARLAR 101, 103, 104, 105, 107, 111). Yenilenen grup bölgenin olağan boyundadır.
@export var gentle_first := false

var cleared_state := false
## Nokta en az bir kez temizlendi mi (`gentle_first` artık geçmez).
var ever_cleared := false
var days_left := 0
## Ödül alındıktan sonra yenisinin çıkmasına kalan gün.
var reward_cooldown := 0
var zombies: Array[Zombie] = []
var reward: ResourcePickup = null
var _reward_type: StringName = &""
var _reward_amount := 0
var _rng := RandomNumberGenerator.new()
var _pending_load := false

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	if config == null:
		config = load("res://data/encounters/encounters.tres")
	_rng.randomize()
	EventBus.day_started.connect(_on_day_started)
	EventBus.zombie_died.connect(_on_zombie_died)
	# Kayıt yüklemesi gelirse (aynı kare) zombiler ona göre kurulur; gelmezse taze grup doğar.
	_pending_load = true
	_deferred_initial_spawn.call_deferred()

func _deferred_initial_spawn() -> void:
	if not _pending_load:
		return
	_pending_load = false
	# İlk gün(ler) grup yok: nokta "temizlenmiş" gibi bekler ve `first_spawn_day` sabahı dolar.
	var wait := first_spawn_day - DayNightManager.day
	if wait > 0:
		cleared_state = true
		days_left = wait
		return
	spawn_group()

# --- Veri ---
func danger_level() -> int:
	if danger_override >= 0:
		return danger_override
	var data := _region_data()
	return data.danger_level if data else 0

func group_size() -> int:
	var size := config.size_for_danger(danger_level())
	return mini(size, config.gentle_first_size) if gentle_first and not ever_cleared else size

func runner_count() -> int:
	return config.runner_count_for_danger(danger_level())

func brute_count() -> int:
	return config.brute_count_for_danger(danger_level())

func spitter_count() -> int:
	return config.spitter_count_for_danger(danger_level())

func _region_data() -> RegionData:
	var n: Node = get_parent()
	while n:
		if n is Region:
			return RegionData.for_id((n as Region).id)
		n = n.get_parent()
	if is_inside_tree():
		var r := RegionManager.region_at(global_position.x)
		if r:
			return RegionData.for_id(r.id)
	return null

# --- Grup ---
## Grubu doğurur (zaten canlı üye varsa önce temizler). Tehlike 0 ise hiçbir şey doğmaz.
func spawn_group() -> void:
	_clear_zombies()
	var count := group_size()
	var runners := runner_count()
	var brutes := brute_count()
	var spitters := spitter_count()
	for i in count:
		var z := ZOMBIE_SCENE.instantiate() as Zombie
		if i < runners:
			z.stats = RUNNER
		elif i < runners + brutes:
			z.stats = BRUTE
		elif i < runners + brutes + spitters:
			z.stats = SPITTER
		else:
			z.stats = WALKER
		var spread := config.wander_radius * 0.5
		z.position = Vector2(_rng.randf_range(-spread, spread), 0.0)
		z.settlement_x = global_position.x
		add_child(z)
		z.add_to_group(GROUP_ENCOUNTER_ZOMBIES)
		z.enable_roam(global_position.x, config.wander_radius, config.aggro_range,
			config.leash_range, config.return_delay)
		zombies.append(z)
	_ensure_reward()

func alive_count() -> int:
	return zombies.size()

func _clear_zombies() -> void:
	for z in zombies:
		if is_instance_valid(z):
			z.queue_free()
	zombies.clear()

func _on_zombie_died(z: Node) -> void:
	var zz := z as Zombie
	if zz == null or not zombies.has(zz):
		return
	zombies.erase(zz)
	if zombies.is_empty() and not cleared_state:
		_on_cleared()

func _on_cleared() -> void:
	cleared_state = true
	ever_cleared = true
	days_left = config.respawn_days
	_ensure_reward()
	cleared.emit(self)

# --- Ödül ---
func _pick_reward_type() -> StringName:
	if reward_type != &"":
		return reward_type
	var data := _region_data()
	if data and not data.featured_resources.is_empty():
		var idx := absi(hash(get_save_id())) % data.featured_resources.size()
		return data.featured_resources[idx]
	return Const.RES_WOOD

func _reward_multiplier() -> float:
	var data := _region_data()
	return data.resource_multiplier if data else 1.0

## Bekleme süresi yoksa ve ödül yoksa yeni ödül çıkarır.
func _ensure_reward() -> void:
	if reward_cooldown <= 0 and not reward_pending():
		_make_reward()

func _make_reward() -> void:
	_reward_type = _pick_reward_type()
	_reward_amount = config.reward_amount(danger_level(), _reward_multiplier())
	_spawn_reward()

func _spawn_reward() -> void:
	_free_reward()
	var path := PICKUP_DIR + String(_reward_type) + "_pickup.tscn"
	if not ResourceLoader.exists(path):
		path = PICKUP_DIR + "wood_pickup.tscn"
	var p := (load(path) as PackedScene).instantiate() as ResourcePickup
	p.resource_type = String(_reward_type)
	p.amount = _reward_amount
	p.uses = 1
	p.renews = false  # ödülü yalnız oyuncu alır; yenilenmesini bu nokta yönetir
	p.position = Vector2(REWARD_OFFSET, 0.0)
	add_child(p)
	# Kaydı bu nokta tutar; ödül düğümü kendi kimliğiyle kaydedilmesin.
	p.remove_from_group(Const.GROUP_SAVEABLE)
	p.interacted.connect(_on_reward_interacted)
	reward = p
	p.dress(_reward_source(), absi(hash(get_save_id())) % 2 == 1)

## Ödül yerde yığın durmasın: bölgenin ortamı varsa o türün çevre nesnesi olur (`RegionAmbience.border_sources`; yalnız görünüş).
func _reward_source() -> HarvestSource:
	var n: Node = get_parent()
	while n != null and not n is Region:
		n = n.get_parent()
	if n != null:
		for c in n.get_children():
			if c is RegionBackground and (c as RegionBackground).ambience != null:
				return (c as RegionBackground).ambience.border_sources.get(String(_reward_type)) as HarvestSource
	return null

func _on_reward_interacted(_actor: Node) -> void:
	if is_instance_valid(reward) and reward.is_depleted():
		reward_cooldown = config.respawn_days

func _free_reward() -> void:
	if is_instance_valid(reward):
		reward.queue_free()
	reward = null

func reward_pending() -> bool:
	return is_instance_valid(reward) and not reward.is_depleted()

# --- Yenilenme ---
func _on_day_started(_day: int) -> void:
	if reward_cooldown > 0:
		reward_cooldown -= 1
		if reward_cooldown <= 0:
			_ensure_reward()
	if not cleared_state:
		return
	days_left = maxi(0, days_left - 1)
	if days_left <= 0:
		respawn()

## Noktayı yeniden doldurur; alınmamış ödül yerinde kalır.
func respawn() -> void:
	cleared_state = false
	days_left = 0
	spawn_group()
	respawned.emit(self)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "encounter:" + (encounter_id if encounter_id != "" else String(name))

func get_save_data() -> Dictionary:
	var d := {"cleared": cleared_state, "days_left": days_left, "reward_cooldown": reward_cooldown,
			"ever_cleared": ever_cleared}
	if reward_pending():
		d["reward"] = {"type": String(_reward_type), "amount": _reward_amount}
	return d

func load_save_data(data: Dictionary) -> void:
	_pending_load = false
	cleared_state = bool(data.get("cleared", false))
	days_left = int(data.get("days_left", 0))
	reward_cooldown = int(data.get("reward_cooldown", 0))
	# Eski kayıtta alan yok: `gentle_first` noktası orada da ilk temizliğe kadar küçük kalır.
	ever_cleared = bool(data.get("ever_cleared", false))
	_free_reward()
	_clear_zombies()
	var r: Variant = data.get("reward")
	if r is Dictionary:
		_reward_type = StringName(String(r.get("type", "wood")))
		_reward_amount = int(r.get("amount", 1))
		_spawn_reward()
	if not cleared_state:
		spawn_group()
