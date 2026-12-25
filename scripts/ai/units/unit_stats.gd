class_name UnitStats
extends Resource
## Birlik (işçi, asker, doktor, mühendis) denge değerleri. Veri: data/units/unit_stats.tres.
## Değerler tahmindir (GDD 21).

@export_group("Genel")
@export var max_health := 50.0
## Yürüme hızı (piksel/sn).
@export var move_speed := 55.0
## Yerleşim sınırının (`SettlementBounds`) bu kadar dışına çıkınca "duvar dışı" sayılır; orada işe gidip dönerken hız çarpanı
## (KARARLAR 36: uzak engellere bir gündüzde ulaşılabilsin). Dövüşte uygulanmaz; savunma noktası duvarın
## içinde olduğundan savunmada yalnız uzaktan dönen askeri hızlandırır (Z).
@export var outside_margin := 30.0
@export var outside_speed_mult := 2.5
## Duvar dışındaki işçi/mühendis, gece bastırmadan merkeze varacak kadar erken döner: kalan gündüz
## (sn) eve dönüş süresi + bu pay kadar olunca işi bırakır (Z: gece duvar dışında yakalanıp ölüyorlardı).
## Yaralı birlik duvar dışında çekilirken de `outside_speed_mult` uygulanır. Negatif: kapalı.
@export var dusk_return_margin := 6.0
## Hedef x'e bu kadar yaklaşınca varılmış sayılır.
@export var arrive_tolerance := 4.0

@export_group("İşçi")
## Saniyedeki iş miktarı (Job.add_work).
@export var work_speed := 1.0
## İş hedefine bu yatay uzaklıkta çalışmaya başlar.
@export var work_reach := 10.0
## İş panosunu yoklama aralığı (sn).
@export var job_poll_interval := 0.3
## İş alma önceliği (Job.Type sırası; baştaki önce). Gece hiçbir iş yapılmaz.
## RESEARCH (Araştırma Masası, N) üretimden önce gelir. PRODUCE ve GATHER gelir işleridir: listedeki yerleri
## ne olursa olsun aynı sırada sayılır, aralarında kaynağın ihtiyacı (`Job.urgency`) seçer.
@export var job_priority: Array[int] = [Job.Type.BUILD, Job.Type.REPAIR, Job.Type.CLEAR, Job.Type.RESEARCH, Job.Type.PRODUCE, Job.Type.GATHER]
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

@export_group("Doktor")
## Tedavi için hastaya bu yatay uzaklıkta olmalı.
@export var treat_reach := 14.0
## Tedavi başına harcanan ilaç (Const.RES_MEDICINE).
@export var medicine_per_treatment := 1
## İlaçlı tedavide saniyede geri gelen can.
@export var heal_rate_medicine := 8.0
## İlaç yokken saniyede geri gelen can.
@export var heal_rate_no_medicine := 2.0
## Yerleşimde Hastane varken doktorun yara iyileştirme hızı çarpanı.
@export var hospital_heal_mult := 1.5
@export var doctor_body_size := Vector2(14, 30)
## Art Bible 3.3: doktor paper beyazı + kırmızı haç.
@export var doctor_color := Color("#f2ead8")
@export var doctor_helmet_color := Color("#d6453d")

@export_group("Mühendis")
## Mühendisin onarım işindeki hız çarpanı (işçiye göre).
@export var engineer_repair_mult := 2.0
## Mühendisin araştırma işindeki hız çarpanı (işçiye göre; N).
@export var engineer_research_mult := 2.0
@export var engineer_body_size := Vector2(16, 30)
## Art Bible 3.3: mühendis turuncu + lamp gözlük.
@export var engineer_color := Color("#c4622d")
@export var engineer_helmet_color := Color("#f5c542")

@export_group("Yaralanma (GDD 6.5-6.6)")
## Can, azami canın bu oranına ya da altına düşünce birlik yaralanır.
@export_range(0.0, 1.0) var injury_ratio := 0.35
## Yaralı, canı bu orana dönünce iyileşmiş sayılır.
@export_range(0.0, 1.0) var recover_ratio := 1.0
## Doktor bakmıyorken yaralının dinlenerek saniyede kazandığı can (GDD 6.5 Resting).
@export var rest_heal_rate := 0.2
## Yaralının rengi (görünüm koyulaşır).
@export var injured_tint := Color(0.75, 0.6, 0.6)

@export_group("Kademeli kayıp (KARARLAR 109)")
## Canı biten asker, azami canının bu oranıyla yaralı köylü olur.
@export_range(0.01, 1.0) var disarmed_health_ratio := 0.2
## Silahını düşüren asker bu kadar saniye hedef alınmaz ve hızlı koşar: içeri kaçabilsin.
@export var disarmed_safe_sec := 4.0
@export var disarmed_speed_mult := 2.0
## Kampa kaçan köylünün ekranda koşup kaybolma süresi (sn).
@export var flee_show_sec := 1.6

@export_group("Açlık (KARARLAR #19)")
## Aç birliğin iş hızı çarpanı (inşa, onarım, üretim, tedavi).
@export var hungry_work_mult := 0.5
## Aç birliğin hasar çarpanı.
@export var hungry_damage_mult := 0.5

@export_group("Dinlenme ve eşlik (GDD 6.5, A1)")
## Gece savaşan asker gün doğumunda bu kadar evre saniyesi dinlenir (RESTING).
@export var rest_after_night := 15.0
## İyileşen yaralı bu kadar evre saniyesi dinlenir (RESTING).
@export var rest_after_heal := 10.0
## Liderin peşindeki asker onun bu kadar gerisinde (yerleşim tarafında) durur (FOLLOWING).
@export var escort_distance := 40.0
## Sıradaki asker bir öncekinden bu kadar daha geride durur.
@export var escort_spacing := 18.0
## Eşlikçi hedef noktaya bu kadar yakınsa yürümez (oyuncu kıpırdadıkça titremesin).
@export var escort_slack := 16.0
## Liderin peşindeki asker yerinden bu kadar geride kalırsa ateşi bırakıp yetişir.
@export var escort_break := 100.0
## Liderin peşinde ya da mevzisine giderken yerleşim içindeki hız çarpanı (lider 110 px/sn yürür).
@export var follow_speed_mult := 1.8
## Keşif (KARARLAR 114): gündüz duvarın dışında liderin peşindeki ilk asker onun bu kadar (px) önünde yürür; sıradakiler
## `escort_spacing` daha ileride.
@export var escort_lead := 34.0
## Lider ters yöne bu kadar (px) yürüyünce öndeki askerler öbür yana geçer (küçük geri adımlarda yer değiştirmezler).
@export var escort_turn := 48.0
## Gündüz eşlik (KARARLAR 114): boştaki asker, duvarın dışındaki yığının bu kadar (px) dış yanında durur.
@export var guard_offset := 26.0
## Eşlikteki asker, kalan gündüz dönüş süresi + bu pay (evre sn) kadar olunca duvarın içine döner. Köylünün payından
## (`dusk_return_margin`) büyük tutulur: asker gece başlamadan içeride olsun.
@export var guard_return_margin := 16.0
