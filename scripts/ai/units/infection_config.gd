class_name InfectionConfig
extends Resource
## Enfeksiyon denge değerleri (A1, KARARLAR 57, GDD 6.3). Veri: data/units/infection.tres.

@export_group("Bulaşma")
## Yalnız yerleşimde Hastane ayaktayken bulaşır: Hastane kurulana kadar enfeksiyon başlamaz (KARARLAR 108).
@export var needs_hospital := true
## Zombi yakın saldırısıyla yaralanan birliğin enfekte olma olasılığı.
@export_range(0.0, 1.0) var melee_chance := 0.25
## true: yakın saldırıda zar yalnız birliği yaralı eşiğinin altına indiren darbede atılır.
## false: her yakın darbede atılır.
@export var melee_roll_on_injury_only := true
## Spitter asit isabetinin enfekte etme olasılığı (her isabet; `TechManager.modifier("spitter_infection")` ile çarpılır).
@export_range(0.0, 1.0) var spitter_chance := 0.35

@export_group("Seyir")
## Tedavi edilmeden bu kadar gün doğumu geçerse birlik ölür.
@export var death_days := 3
## Ölümden bu kadar gün doğumu önce uyarı verilir (`EventBus.unit_infection_warning`).
@export var warning_days_before := 1
## Bir sabahta enfeksiyondan en çok bu kadar birlik ölür; süresi dolan ötekiler ertesi sabaha kalır ve yeniden uyarılır.
@export var max_deaths_per_dawn := 1

@export_group("Tedavi")
## Tedavi başına ilaç (`TechManager.modifier("medicine_per_treatment")` ile çarpılır).
@export var medicine_per_cure := 1.0
## Doktorun tedaviyi bitirmesi için gereken süre (sn, çarpanlar 1 iken).
@export var cure_time := 8.0
## İlaç yokken ya da görevin götüreceği ilaca dokunulmadan aynı tedavinin süresi (sn): yavaş, ama enfekteyi ölüme bırakmaz.
@export var cure_time_no_medicine := 60.0
## Yerleşimde Hastane varken tedavi hız çarpanı.
@export var hospital_cure_mult := 2.0
## Enfekte birliğin rengi.
@export var infected_tint := Color(0.62, 0.8, 0.55)
