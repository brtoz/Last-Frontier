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
