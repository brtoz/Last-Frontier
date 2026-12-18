class_name ResearchDesk
extends Building
## Araştırma Masası (GDD 10, KARARLAR #26). Ön şart Mühendislik Atölyesi; işçi kurar.
## ResearchManager aktif araştırmanın `Job.Type.RESEARCH` işini "WorkPoint"te açar.
## Liste: ResearchDesk.all(get_tree()). Grup: "research_desks".

const GROUP := &"research_desks"

@onready var work_point: Marker2D = $WorkPoint

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)

## Araştırma işinin hedefi (işçi buraya yürür).
func work_target() -> Node2D:
	return work_point if work_point else self

## Sahnedeki tüm (yıkılmamış) masalar.
static func all(tree: SceneTree) -> Array[ResearchDesk]:
	var out: Array[ResearchDesk] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is ResearchDesk and not n.is_queued_for_deletion() and not n.health.is_dead:
			out.append(n)
	return out
