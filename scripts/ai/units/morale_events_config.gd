class_name MoraleEventsConfig
extends Resource
## Moral olaylarının miktarları ve gerekçe metinleri (A1, KARARLAR 56). Veri: data/units/morale_events.tres.
## Gerekçe metinleri Türkçe kaynak metindir; arayüz `tr()` ile basar. Moral etkileri (çarpanlar)
## `data/settlement/settlement.tres` içindedir (koordinatör).

@export_group("Geri plan (KARARLAR 108)")
## Moral bu günden önce düşmez (kayıp, açlık, yağmur sayılmaz); yükselten olaylar sayılır.
@export var loss_from_day := 1

@export_group("Miktarlar")
## Bir birlik öldü (`unit_died`).
@export var unit_died := -8.0
## Vurulan köylü kampa kaçtı (`unit_fled`).
@export var unit_fled := -3.0
## Gün doğumunda yiyecek yetmedi (`food_distributed` ile `hungry > 0`). Gün başına bir kez.
@export var hungry_day := -5.0
## Gece hiç birlik ölmeden ve kaçmadan bitti (gün doğumunda).
@export var lossless_night := 4.0
## Bir hayatta kalan kurtarıldı (`survivor_rescued`).
@export var survivor_rescued := 3.0
## Bir görev tamamlandı (`quest_completed`).
@export var quest_completed := 2.0
## Bugün yağmurlu (`weather_changed` ile `rain`). Gün başına bir kez.
@export var rainy_day := -1.0

@export_group("Gerekçeler")
@export var reason_unit_died := "Bir hayatta kalan öldü"
@export var reason_unit_fled := "Bir hayatta kalan kampa kaçtı"
@export var reason_hungry_day := "Yiyecek yetmedi"
@export var reason_lossless_night := "Kayıpsız bir gece"
@export var reason_survivor_rescued := "Bir hayatta kalan kurtarıldı"
@export var reason_quest_completed := "Bir görev tamamlandı"
@export var reason_rainy_day := "Yağmurlu gün"
