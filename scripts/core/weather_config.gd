class_name WeatherConfig
extends Resource
## Hava denge değerleri (Aşama 9, KARARLAR 58). Dosya: `data/weather/weather.tres`.

## Bu günden önce hava hep açık.
@export var start_day := 4
@export var rain_chance := 0.20
@export var fog_chance := 0.12
## Yağmurda (gündüz ve gece) uygulanan çarpanlar.
@export var rain_modifiers: Dictionary = {&"build_speed": 0.85, &"repair_speed": 0.85, &"production_speed": 0.85}
## Sisli günün yalnızca gecesinde uygulanan çarpanlar. `zombie_range`: menzilli zombinin (Spitter) menzili;
## askerinkinden az kısalırsa zombi askerlerin erişemeyeceği yerden tükürür ve gece bitmez.
@export var fog_night_modifiers: Dictionary = {&"soldier_range": 0.75, &"tower_range": 0.75, &"zombie_range": 0.75}
