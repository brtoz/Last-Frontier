class_name PropVisual
extends Node
## Tek görselli nesneler (S): toplanabilir kaynaklar, depolar, engeller, araç, belge, hikâye
## noktası. Kare dosyası yüklüyse `root` altındaki yer tutucu çocukları (`keep` dışındakiler)
## gizler; `state_property` doluysa o (bool) özellik true iken `state_anim`, değilse `idle` oynar
## (ör. depo açılınca `open`). Toplanınca/temizlenince gizleme sahibin mevcut davranışıdır.
## Sahnede VisualComponent'ten SONRA eklenir (adı "PropVisual").

## Yer tutucuların bulunduğu düğüm (varsayılan: üst düğüm).
@export var root: NodePath = ^".."
@export var keep: PackedStringArray = PackedStringArray()
## Sahibin bool özelliği (boş: yok).
@export var state_property: StringName = &""
@export var state_anim: StringName = &"open"
## Durumu okunacak düğüm (varsayılan: root).
@export var state_owner: NodePath = ^""

var visual: VisualComponent
var _root: Node
var _owner_node: Node

func _ready() -> void:
	_root = get_node_or_null(root)
	visual = VisualComponent.of(_root) if _root else null
	if visual == null:
		visual = VisualComponent.of(get_parent())
	_owner_node = get_node_or_null(state_owner) if not state_owner.is_empty() else _root
	if visual and visual.has_frames():
		VisualKit.set_placeholders_visible(_root, false, keep)
		VisualKit.fit_feet(visual)
	set_process(visual != null and state_property != &"")
	refresh()

func _process(_delta: float) -> void:
	refresh()

func refresh() -> void:
	if visual == null:
		return
	var on := false
	if state_property != &"" and _owner_node:
		on = bool(_owner_node.get(state_property))
	visual.play(VisualKit.pick(visual.frames, [state_anim, &"idle"]) if on else &"idle")
