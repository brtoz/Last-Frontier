class_name VehiclePoint
extends Interactable
## Aracın etkileşim noktalarından biri (Aşama 6, P). Davranış ebeveyn `Vehicle`'dadır:
## WRECK (Askerî'deki hurda, onarım), SELECT (yerleşimde hedef seçimi), DRIVE (yerleşimde yola çık),
## RETURN (varış noktasında yerleşime dönüş).

enum Kind { WRECK, SELECT, DRIVE, RETURN }

@export var kind: Kind = Kind.DRIVE

func _vehicle() -> Vehicle:
	return get_parent() as Vehicle

func can_interact(_actor: Node) -> bool:
	var v := _vehicle()
	return v != null and v.point_can_interact(kind)

func get_prompt() -> String:
	var v := _vehicle()
	return v.point_prompt(kind) if v else tr(prompt)

func pay_cost(_actor: Node) -> Dictionary:
	var v := _vehicle()
	return v.point_cost(kind) if v else {}

func get_title() -> String:
	var v := _vehicle()
	return v.point_title(kind) if v else tr(prompt)

func _on_interact(_actor: Node) -> void:
	var v := _vehicle()
	if v and not v.point_interact(kind):
		deny()
