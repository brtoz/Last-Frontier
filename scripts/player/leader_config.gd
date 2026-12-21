class_name LeaderConfig
extends Resource
## Liderin silahı ve Karargâh yanında toparlanması (Aşama 1a, KARARLAR 80). Dosya: data/player/leader.tres.
## Değerler tahmindir.

@export_group("Silah")
## Atış başına hasar (askerinki 12).
@export var damage := 8.0
## Menzil (px, yatay).
@export var attack_range := 110.0
## İki atış arası (sn).
@export var cooldown := 0.8
## Yatay hız (px/sn) bunun altındaysa lider "duruyor" sayılır; yürürken ateş edilmez.
@export var stand_speed := 5.0
## Durduktan sonra ilk atışa kadar nişan süresi (sn): dokunup bırakarak yürürken ateş edilemesin.
@export var aim_time := 0.2
## Hedef varken en çok bu aralıkla (sn) daha yakını aranır; bu kadar (px) daha yakınsa hedef değişir.
@export var retarget_interval := 0.15
@export var retarget_margin := 20.0

@export_group("Mermi")
## Üstünde taşıdığı toplam mermi (şarjördekiler dahil).
@export var ammo_max := 18
@export var magazine_size := 6
## Şarjör doldurma süresi (sn); yürürken de sürer.
@export var reload_time := 1.5

@export_group("Karargâh yanında dolum")
## Karargâh'ın bu kadar yakınında (px) mermi ve can bedava dolar.
@export var refill_radius := 80.0
@export var ammo_per_sec := 4.0
@export var heal_per_sec := 10.0
## Son atıştan ya da yaradan sonra dolumun (ve yarım şarjörü tamamlamanın) beklediği süre (sn).
@export var calm_delay := 3.0
