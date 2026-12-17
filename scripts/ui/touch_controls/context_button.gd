class_name ContextButton
extends TouchButton
## Bağlama duyarlı etkileşim düğmesi: yakındaki nesnenin get_prompt() metnini gösterir,
## nesne yoksa soluk ve etkisizdir.

var target: Node = null

func _ready() -> void:
	action = &"interact"
	super._ready()
	EventBus.interaction_target_changed.connect(set_target)
	set_target(null)

func set_target(t: Node) -> void:
	target = t
	_refresh()

func _process(_delta: float) -> void:
	if target != null:
		_refresh()

func _refresh() -> void:
	if target != null and not is_instance_valid(target):
		target = null
	if target != null and target.has_method("get_prompt"):
		set_label_text(target.get_prompt())
		enabled = true
	else:
		set_label_text("")
		enabled = false
