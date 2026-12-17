class_name Hospital
extends Building
## Hastane (GDD 6.3, 8.2). Gelişmiş bina: Mühendislik Atölyesi gerektirir, mühendis kurar.
## Doktorlar (J) "DoctorPoint"te çalışır; yaralılar "BedPoint"te tedavi edilir.
## Liste: Hospital.all(get_tree()). Grup: "hospitals".

const GROUP := &"hospitals"

@onready var doctor_point: Marker2D = $DoctorPoint
@onready var bed_point: Marker2D = $BedPoint

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)

## Doktorun çalışacağı konum (y = 0 zemin).
func get_doctor_position() -> Vector2:
	return doctor_point.global_position

## Yaralının tedavi edileceği konum (y = 0 zemin).
func get_bed_position() -> Vector2:
	return bed_point.global_position

## Hastanenin aynı anda çalıştırabileceği doktor sayısı (data.worker_slots).
func doctor_slots() -> int:
	return data.worker_slots if data else 1

## Sahnedeki tüm (yıkılmamış) hastaneler.
static func all(tree: SceneTree) -> Array[Hospital]:
	var out: Array[Hospital] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is Hospital and not n.is_queued_for_deletion():
			out.append(n)
	return out
