class_name SettlementConfig
extends Resource
## Moral ve nüfus sınırı denge değerleri (Aşama 9, KARARLAR 56, 63). Dosya: `data/settlement/settlement.tres`.
## Moral olaylarının miktarları (birlik ölümü −8 vb.) olayı bağlayan bölümün (A1) verisindedir.

@export var start_morale := 60.0
@export var low_threshold := 30.0
@export var high_threshold := 75.0
## Moral kademesine göre iş hızı çarpanı (`work_keys` anahtarlarına uygulanır).
@export var work_mult_low := 0.85
@export var work_mult_high := 1.10
## Moral kademesine göre hasar çarpanı (`damage_keys` anahtarlarına uygulanır).
@export var damage_mult_low := 0.9
@export var damage_mult_high := 1.05
@export var work_keys: Array[StringName] = [&"build_speed", &"repair_speed", &"production_speed"]
@export var damage_keys: Array[StringName] = [&"soldier_damage"]
## Karargâh yokken nüfus sınırı.
@export var no_hq_cap := 10
## Karargâh seviyesine göre nüfus sınırı (indeks 0 = seviye 1).
@export var hq_caps: Array[int] = [10, 16, 24]
## Yerleşim sınırı (`SettlementBounds`): açılmış duvar noktası yokken Karargâh'ın iki yanına bu uzaklık (px).
@export var bounds_fallback := 350.0
## Yönetim ekranında gösterilecek son moral olayı sayısı.
@export var recent_events_max := 8
