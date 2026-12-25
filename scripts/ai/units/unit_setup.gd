class_name UnitSetup
extends Resource
## UnitManager ayarları: başlangıç birlikleri ve savunma dağılımı. Veri: data/units/unit_setup.tres.
## Değerler tahmindir (GDD 21).

@export_group("Başlangıç")
@export var start_workers := 2
@export var start_soldiers := 1
## Başlangıç birlikleri arasındaki yatay aralık (piksel).
@export var start_spacing := 20.0

@export_group("Yerleşim")
## Yerleşim merkezi (MIMARI: x = 0).
@export var settlement_x := 0.0
## Birliklerin merkezde bekleme konumları bu kadar yayılır (± piksel).
@export var home_spread := 30.0

@export_group("Savunma")
## Askerler yerleşim sınırının (`SettlementBounds`) bu kadar içinde (merkez tarafında) durur.
@export var wall_inset := 24.0
## Bir kulede en çok kaç asker durur; fazlası duvara gider.
@export var tower_capacity := 2
## Aynı noktadaki askerler arasındaki aralık (piksel).
@export var defend_spacing := 8.0

@export_group("Kademeli kayıp (KARARLAR 109)")
## Düşen silah, başka bir nesneye (silah, bina noktası, askı) en az bu kadar uzağa konur (px): dokununca o seçilsin.
@export var weapon_gap := 22.0

@export_group("Hastane (I)")
## Hastane binalarının grubu (I). Bulunamazsa `hospital_id` kimlikli binalar aranır.
@export var hospital_group := &"hospitals"
## Hastane sayılan bina kimliği (BuildingData.id).
@export var hospital_id := &"hospital"
## Hastane yatağının bu yatay uzaklığında canlı zombi varsa (ör. yanındaki duvar düştü) yaralılar ve
## doktorlar yatak yerine yerleşim merkezine çekilir (Z: duvara dayanan ya da gedikten giren zombiler yatakta bekleyen
## yaralıları öldürüyordu). 0: kapalı.
@export var care_danger_radius := 160.0

@export_group("Emir (Topla / Burada tut)")
## Aynı anda en çok kaç asker liderin peşine takılır.
@export var max_escorts := 12
## "Topla" bu yatay uzaklıktaki askerleri ve köylüleri çağırır (yakın duvardaki lider Karargâh'takini duyurabilsin).
@export var rally_radius := 480.0
## "Burada tut" bu kadar yakındaki kuleyi ya da savunma hattını (duvarın içi) tercih eder.
@export var hold_snap := 90.0
## Mevzideki asker, kendi yanından Karargâh'ın bu kadar ötesine kadar içeri giren zombiye gider.
@export var hold_hq_margin := 80.0
## "Topla" ile gelen köylü en çok bu kadar (sn) liderin peşinde kalır, sonra kendi işine döner.
@export var villager_follow_sec := 20.0
## Tek dokunuşla dağıtılan yerdeki silahlar (`UnitManager.take_weapons`) köylü sayısını bunun altına indirmez; ilk silah
## hariç (o, son işçi kalmadıkça verilir). `SoldierPrep.FEW_WORKERS` ile aynı tutulur.
@export var weapon_batch_workers := 2

@export_group("Gündüz eşlik (KARARLAR 114)")
## Emirsiz, sağlam askerlerin en çok bu kadarı (yukarı yuvarlanır) gündüz duvarın dışındaki yığınlara eşlik eder; her
## yığına bir asker. 0: eşlik kapalı.
@export_range(0.0, 1.0) var day_guard_share := 0.5
## Yığından son köylü ayrıldıktan sonra asker bu kadar (sn) daha bekler: yükünü taşıyan köylü geri gelir.
@export var day_guard_linger := 14.0
