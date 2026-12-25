class_name SupplyConfig
extends Resource
## Telsiz ikmalinin sayıları (KARARLAR 115). Dosya: data/economy/supply.tres. Süreler gündüz saniyesidir:
## gece sayaçlar durur.

## İkmalin açıldığı gün (ilk üç gün sade kalır). Karargâh da kurulu olmalıdır.
@export var unlock_day := 4
## Halkanın dolma süresi ve açıldığı an dolu gelen payı (ilk ikmal 4. günün ortasında gelsin).
@export var interval_sec := 150.0
@export_range(0.0, 1.0) var first_progress := 0.4
## İkmal ödenmezse bu kadar bekleyip gider.
@export var wait_sec := 60.0
## Geldikten sonra bu süre içinde ödenirse sonraki halka `quick_interval_mult` katı sürede dolar.
@export var quick_sec := 20.0
@export_range(0.1, 1.0) var quick_interval_mult := 0.7
## Olağan ikmal: bedel ve bıraktığı kaynak.
@export var cost: Dictionary = {&"food": 6}
@export var reward: Dictionary = {&"metal": 8}
## Bir günde ikmalle gelebilecek en çok kişi. Kişi yalnız nüfus sınırının altında gelir; ertesi sabah kampa yeni
## kimse gelmez (`SurvivorCamp`).
@export var people_per_day := 1
## Büyük ikmal: bu günden başlayarak, geldiği an stok bedelin `big_stock_mult` katını karşılıyorsa ve o gece için
## alınmadıysa gelir. Kaynak ve kişi bırakmaz; o gecenin sonuna kadar `support_effects` çarpanlarını verir (TechManager
## anahtarları).
@export var big_from_day := 10
@export var big_cost: Dictionary = {&"wood": 80, &"metal": 40, &"food": 25}
## Büyük ikmal ancak ödendikten sonra da elde bolca kalacaksa gelir (KARARLAR 116): deposu küçük yerleşim (Depo kurmamış,
## 140 odun ve 75 metal tavanlı) gece öncesi stoğunun yarısından çoğunu buna vermesin; ona olağan ikmal gelmeye devam eder.
@export var big_stock_mult := 2.0
@export var support_effects: Dictionary = {&"soldier_damage": 1.05}
