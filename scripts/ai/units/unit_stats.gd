class_name UnitStats
extends Resource
## Birlik (işçi/asker) denge değerleri. Veri: data/units/unit_stats.tres.
## Değerler tahmindir (GDD 21).

@export_group("Genel")
@export var max_health := 50.0
## Yürüme hızı (piksel/sn).
@export var move_speed := 55.0
## Hedef x'e bu kadar yaklaşınca varılmış sayılır.
@export var arrive_tolerance := 4.0

@export_group("İşçi")
## Saniyedeki iş miktarı (Job.add_work).
@export var work_speed := 1.0
## İş hedefine bu yatay uzaklıkta çalışmaya başlar.
@export var work_reach := 10.0
## İş panosunu yoklama aralığı (sn).
@export var job_poll_interval := 0.3
@export var worker_body_size := Vector2(14, 30)
## Art Bible 3.3: işçi toprak tonu + lamp sarısı baret.
@export var worker_color := Color("#9a7448")
@export var worker_helmet_color := Color("#f5c542")

@export_group("Asker")
@export var damage := 12.0
## Menzilli saldırı (piksel, yatay).
@export var attack_range := 140.0
@export var attack_cooldown := 1.0
## Gece bu uzaklıktaki zombiyi fark edip menzile girmek için yer değiştirir.
@export var detect_range := 260.0
## Gece savunma noktasından yerleşime doğru en çok bu kadar ilerler.
@export var leash := 160.0
## Gündüz devriyesi: merkezin iki yanına bu kadar gider.
@export var patrol_radius := 120.0
## Devriye uçlarında bekleme (sn).
@export var patrol_pause := 1.5
@export var soldier_body_size := Vector2(16, 32)
## Art Bible 3.3: asker mavi + metal kask.
@export var soldier_color := Color("#4f86b8")
@export var soldier_helmet_color := Color("#7f93a0")
## Atış izi rengi.
@export var tracer_color := Color("#ffe9a0")
