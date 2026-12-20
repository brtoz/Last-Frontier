class_name ZombieStats
extends Resource
## Bir zombi türünün denge değerleri. Örnekler: data/zombies/walker.tres, runner.tres.
## GDD 21: değerler tahmindir, oynanış testinde ayarlanacak.

@export var id := &"walker"
@export var display_name := "Walker"
@export var max_health := 60.0
## Yürüme hızı (piksel/sn).
@export var move_speed := 35.0
@export var damage := 8.0
## Birlik/oyuncuya saldırı menzili (yatay piksel). Binalara temasla saldırılır.
@export var attack_range := 14.0
## Saldırılar arası bekleme (sn). Yüksek = düşük saldırı hızı.
@export var attack_cooldown := 1.6
## Oyuncu/birliği fark edip ona yöneldiği yatay mesafe.
@export var detect_range := 80.0
## Ölünce sahneden silinmeden önce bekleme (sn).
@export var death_linger_sec := 0.4
## Yer tutucu görsel.
@export var body_size := Vector2(12, 24)
@export var color := Color(0.35, 0.55, 0.3)

## Binalara verilen hasarın çarpanı (Brute: ağır). 1 = aynı hasar.
@export var building_damage_mult := 1.0
## GDD 4.2: > 0 ise bu tür, bir Savunma Duvarı'na bu kadar saniye dayandıktan sonra üstünden aşar.
## 0: duvarı aşamaz (yalnızca yıkar).
@export var climb_delay := 0.0
## >= 0 ise birlik/oyuncuyu yalnızca bu yatay mesafede fark eder (Brute: birliklere düşük öncelik).
## -1: `detect_range` kullanılır.
@export var unit_detect_range := -1.0
## Menzilli tür (Spitter): hasar mermiyle gelir (yer tutucu asit topu), duvarın üstünden aşar.
@export var ranged := false
## Menzilli tür binaya bu mesafeden daha fazla yaklaşmaz (duvara dayanmaz).
@export var hold_distance := 100.0
## Mermi hızı (px/sn).
@export var projectile_speed := 260.0
## Kükreme (Denek 0): 0 ise yok. Her `roar_interval` sn'de `roar_radius` içindeki zombileri
## `roar_duration` sn boyunca `roar_speed_mult` kat hızlandırır.
@export var roar_interval := 0.0
@export var roar_radius := 350.0
@export var roar_speed_mult := 1.6
@export var roar_duration := 6.0
## Boş değilse ölünce bu hikâye bayrağı konur (Denek 0: denek0_olduruldu).
@export var death_flag: StringName = &""
