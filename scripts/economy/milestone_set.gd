class_name MilestoneSet
extends Resource
## Kilometre taşı bonuslarının listesi (KARARLAR 115). Dosya: data/milestones/bonuses.tres.

## Seçilebilen bonuslar; öneri sırası bu sıradır.
@export var bonuses: Array[MilestoneBonus] = []
## Bir seçimde önerilen bonus sayısı.
@export var offer_count := 3
## Seçim hakları bu günden önce doğmaz (ilk üç gün sade kalır); daha erken ulaşılan taş o sabah sayılır.
@export var from_day := 4
## Seçim hakkı veren Karargâh seviyeleri.
@export var hq_levels: Array[int] = [2, 3]
## Dış duvar halkası (iki yanda en uzaktaki duvar) tamamlanınca da seçim hakkı gelir.
@export var outer_ring := true

func find(id: StringName) -> MilestoneBonus:
	for b in bonuses:
		if b != null and b.id == id:
			return b
	return null
