class_name AttackComponent
extends Node
## Yeniden kullanılabilir yakın/uzak saldırı bileşeni (zombiler, askerler, savunma yapıları).
##
## Kullanım:
##   1. Saldıran düğümün (Node2D türevi) altına "AttackComponent" adlı bir alt düğüm olarak ekle.
##   2. `damage`, `attack_range`, `cooldown` değerlerini @export ile veya `configure()` ile ver.
##   3. Her karede hedefin varsa `try_attack(hedef)` çağır. Bileşen menzili, bekleme süresini ve
##      hedefin canlı olup olmadığını kendisi denetler; uygunsa hasarı
##      `HealthComponent.of(hedef).take_damage(damage, saldıran)` ile verir ve true döner.
##
## Menzil, sahibin (üst düğüm) `global_position`'ından ölçülür. Yandan görünümlü oyun olduğu için
## varsayılan ölçüm yataydır (`horizontal_only`). Hasarın kaynağı (`source`) sahibin kendisidir.
## Mühimmat tüketimi gibi ek koşullar bu bileşenin dışında, çağıran tarafından denetlenir.

## Her başarılı saldırıda yayılır (animasyon, ses, mühimmat düşürme için).
signal attacked(target: Node, damage: float)
## `deferred_damage` açıkken hasar doğrudan verilmez; mermiyi/saldırıyı sahibi gerçekleştirir.
signal fired(target: Node, damage: float)

## Vuruş başına hasar.
@export var damage := 10.0
## Saldırı menzili (piksel). Sahibin merkezinden hedefin merkezine.
@export var attack_range := 16.0
## İki saldırı arasındaki bekleme süresi (saniye). Düşük saldırı hızı = yüksek bekleme.
@export var cooldown := 1.0
## true: yalnızca yatay uzaklık ölçülür. false: düz (öklid) uzaklık.
@export var horizontal_only := true
## false iken hiç saldırmaz (ör. ölü, geri çekiliyor, mühimmatsız).
@export var enabled := true
## `buildings` grubundaki hedeflere hasar çarpanı (Brute: binalara ağır hasar).
@export var building_multiplier := 1.0
## true: try_attack hasarı vermez, yalnızca bekleme başlatır ve `fired` yayar (menzilli mermi, O bölümü).
@export var deferred_damage := false

var _cooldown_left := 0.0

func _physics_process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)

## Değerleri tek seferde ayarlar (veri dosyasından yükleyen sahipler için).
func configure(p_damage: float, p_range: float, p_cooldown: float) -> void:
	damage = p_damage
	attack_range = p_range
	cooldown = p_cooldown

## Saldıran düğüm (hasarın kaynağı ve menzilin merkezi).
func get_attacker() -> Node2D:
	return get_parent() as Node2D

## Bekleme süresi bitti mi?
func is_ready() -> bool:
	return enabled and _cooldown_left <= 0.0

## Bir sonraki saldırıya kalan süre.
func cooldown_left() -> float:
	return _cooldown_left

## Bekleme süresini sıfırlar (bir sonraki try_attack hemen vurabilir).
func reset_cooldown() -> void:
	_cooldown_left = 0.0

## Sahipten hedefe uzaklık (horizontal_only'ye göre). Hedef Node2D değilse INF.
func distance_to(target: Variant) -> float:
	var me := get_attacker()
	if me == null or not is_instance_valid(target) or not target is Node2D:
		return INF
	var t := target as Node2D
	if horizontal_only:
		return absf(t.global_position.x - me.global_position.x)
	return me.global_position.distance_to(t.global_position)

## Hedef menzilde mi? `extra`: hedefin yarı genişliği gibi ek pay.
func is_in_range(target: Variant, extra := 0.0) -> bool:
	return distance_to(target) <= attack_range + extra

## Hedef saldırılabilir mi (canlı, HealthComponent'i var, menzilde, bekleme bitti)?
## `ignore_range`: hedefe zaten temas ediliyorsa (ör. zombi duvara dayanmış) menzil atlanır.
func can_attack(target: Variant, ignore_range := false) -> bool:
	if not is_ready() or not Targeting.is_alive(target):
		return false
	return ignore_range or is_in_range(target)

## Uygunsa saldırır ve true döner; değilse hiçbir şey yapmaz ve false döner.
## Hedef parametreleri tipsiz: silinmiş hedef güvenle false döner.
func try_attack(target: Variant, ignore_range := false) -> bool:
	if not can_attack(target, ignore_range):
		return false
	_cooldown_left = cooldown
	var dmg := damage_against(target)
	if deferred_damage:
		fired.emit(target, dmg)
	else:
		HealthComponent.of(target).take_damage(dmg, get_attacker())
	attacked.emit(target, dmg)
	return true

## Hedefe verilecek hasar (binalara `building_multiplier` uygulanır).
func damage_against(target: Variant) -> float:
	if building_multiplier != 1.0 and target is Node and (target as Node).is_in_group(Const.GROUP_BUILDINGS):
		return damage * building_multiplier
	return damage
