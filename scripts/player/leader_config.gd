class_name LeaderConfig
extends Resource
## Liderin silahı ve Karargâh yanında toparlanması (Aşama 1a, KARARLAR 80). Dosya: data/player/leader.tres.
## Değerler tahmindir.

@export_group("Nesne seçimi")
## Etkin ana görevin istediği boş inşa noktası ve yerdeki silah, yanındaki başka nesneden en çok bu kadar (px) uzaktayken de
## seçilir; öbür görev hedefleri (duvar, kişi, askı, belge) yalnız bunun yarısı kadar yakınken önceliklidir.
@export var quest_target_bonus := 30.0
## Bu kadar yakında (px) zombi varken gece inşa noktasının bedeli ve yükseltme istemi çıkmaz.
@export var fight_radius := 300.0

@export_group("Uzak görev hedefi (`DayTrip`)")
## Karargâh'tan bu kadar (px) uzağa kadar yerleşimin çevresi sayılır.
@export var trip_home_px := 1200.0
## Yerleşimdeyken gidiş dönüş süresine eklenen pay (sn): yolda dövüş ve oyalanma.
@export var trip_margin_sec := 30.0
## Hedef o gün ilk kez gösterilirken aranan ek pay (sn): gösterilip hemen geri çekilmesin.
@export var trip_first_sec := 10.0
## Günün bu saatine (sn) kadar gösterilen hedef yarına bırakılmaz: bir güne sığmayan uzak hedefe de sabah çıkılır.
@export var trip_open_sec := 45.0
## Hedefe bu kadar (px) ya da yerleşime kalan yolun bu oranı kadar yaklaşan lider geri çağrılmaz.
@export var trip_near_px := 330.0
@export_range(0.0, 1.0) var trip_near_ratio := 0.25
## Yerleşimdeki liderin canı bu oranın altındaysa uzak hedeften önce iyileşmesi istenir; bir gidiş dönüş canın yarısından
## çoğunu götürebiliyor, iyileşme birkaç saniye sürüyor.
@export_range(0.0, 1.0) var trip_health_ratio := 0.9
## Yoldaki liderin canı bu oranın altındaysa iyileşmeye çağrılır; hedefe bu kadar (px) yakındaysa önce onu bitirir.
@export_range(0.0, 1.0) var trip_health_out_ratio := 0.35
@export var trip_heal_near_px := 150.0
## Can bu orana çıkınca hedef geri gelir.
@export_range(0.0, 1.0) var trip_healed_ratio := 0.99
## Hedef yarına kalmışken ya da yolu açılırken yerleşimdeki liderin canı bu oranın altındaysa geceye hazırlıktan önce
## iyileşmesi istenir; bu günden başlayarak (ilk günlerin akışı değişmez).
@export_range(0.0, 1.0) var prep_health_ratio := 0.5
@export var prep_health_from_day := 10
## Bu günden başlayarak yıkık duvar kurulmadan ve yerdeki silahlar verilmeden yerleşimdeki lider uzağa yollanmaz.
@export var prep_first_from_day := 10
## Aynı günden başlayarak savaşabilecek asker (yaralı ve enfekte sayılmaz) bu sayının altındaysa satır, ödenebilen silah
## askısını duvar onarımından ve yükseltmeden önce gösterir.
@export var prep_min_soldiers := 6
## Yıkılanı gidermek yüzünden lider bu kadar gün üst üste uzağa çıkamadıysa, sonraki gün giderdikten sonra hedef günün
## saatine bakılmadan açılır.
@export var prep_hold_max_days := 3
## Ayakta olmayan yerleşimde (`NightPrep.is_stable` yanlış) aynı valf ancak bu kadar günden sonra açılır.
@export var prep_hold_hard_days := 6
## Sabahı dışarıda karşılayan lider hasarlı yerleşime en çok bu kadar günde bir çağrılır (`DayTrip.holds_for_repairs`).
@export var recall_gap_days := 3
## Hazırlık satırı boş bina noktasını ancak bedelinin her kaynağından bu kadar fazlası varken önerir; önerdikten sonra
## bedel ödenebildikçe öneri kalır (eşik payı).
@export var prep_build_margin := 4
## Eve dönen lider gece olmadan duvara bu kadar saniye payla yetişemeyecekse yolundaki ilk yardım noktasında geceler.
@export var shelter_margin_sec := 5.0
## Duvara gece olduktan en çok bu kadar saniye sonra varacak lider, yolunun gerisinde kalan noktaya çevrilmez, eve yürür.
@export var shelter_late_sec := 5.0

@export_group("Koşu")
## Koşmak için parmağın çubuğun dış halkasında (`VirtualJoystick.run_ring`) kesintisiz durması gereken süre (sn).
@export var run_hold_sec := 0.35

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

@export_group("Düşme (KARARLAR 82)")
## Canı biten lider bu kadar sn yerde kalır, sonra Karargâh'ta ayağa kalkar.
@export var down_sec := 6.0
## Ayağa kalkınca canı, azami canın bu oranıdır.
@export_range(0.05, 1.0) var revive_health_ratio := 0.5

@export_group("Ödeme (basılı tutma)")
## Bir birimlik bedelin dolma süresi (sn). Toplam süre `pay_min_sec` ile `pay_max_sec` arasında tutulur:
## kısa dokunuş hiçbir bedeli ödemez, pahalı bedel de uzun sürmez.
@export var pay_unit_sec := 0.12
@export var pay_min_sec := 0.5
@export var pay_max_sec := 2.0
## Erken bırakınca dolu yuvaların geri boşalma süresi (sn; bütün yuvalar doluyken).
@export var pay_return_sec := 0.4
