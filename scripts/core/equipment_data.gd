class_name EquipmentData
extends Resource
## Nadir ekipman (Aşama 9, KARARLAR 60). Dosyalar: `data/equipment/<id>.tres` (A4 yazar).

@export var id: StringName
## Türkçe kaynak metin (tr() ile çizilir).
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
## TechManager çarpanları (ör. {&"soldier_range": 1.1}); `Equipment.source_modifier` bunları çarpar.
@export var modifiers: Dictionary = {}
## Çarpan olmayan etkiler için sayısal ek değerler (ör. {&"bag_capacity": 10, &"stamina_max": 40}).
## Okuyan sistem `Equipment.bonus(key)` ile toplamı alır.
@export var bonuses: Dictionary = {}
