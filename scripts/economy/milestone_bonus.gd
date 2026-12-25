class_name MilestoneBonus
extends Resource
## Kilometre taşında seçilebilen bir bonus (KARARLAR 115). Liste: data/milestones/bonuses.tres.
## Bonuslar bilerek savunma dışıdır (ekonomi, inşa, bakım): ölçümde %5 duvar canı bile final gecesinde duvarın
## yıkılıp yıkılmamasını değiştirdi.

## Sabit kimlik (kayıt), ör. &"hizli_toplama".
@export var id: StringName = &""
@export var title := ""
## Karttaki kısa etki, ör. "Toplama ve üretim +%10".
@export var short_effect := ""
## Etkiler: {TechManager anahtarı: çarpan}, ör. {&"production_speed": 1.1}. Anahtarlar: docs/MIMARI.md.
@export var effects: Dictionary = {}
