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
## Doluysa kare dosyası sahibin bu özelliğine göre seçilir: assets/<frames_category>/<değer>/...
## (ör. hayatta kalan: kategori "units", özellik "role"). Dosya yoksa yer tutucu kalır.
@export var frames_category := ""
@export var frames_id_property: StringName = &""

var visual: VisualComponent
var _root: Node
var _owner_node: Node

func _ready() -> void:
	_root = get_node_or_null(root)
	visual = VisualComponent.of(_root) if _root else null
	if visual == null:
		visual = VisualComponent.of(get_parent())
	_owner_node = get_node_or_null(state_owner) if not state_owner.is_empty() else _root
	if visual and frames_category != "" and frames_id_property != &"" and _owner_node:
		var path := expected_frames_path()
		if path != visual.frames_path or not visual.has_frames():
			VisualKit.apply_frames(visual, VisualKit.load_frames(path))
	if visual and visual.has_frames():
		VisualKit.set_placeholders_visible(_root, false, keep)
		VisualKit.fit_feet(visual)
	if frames_category == "units" and visual and visual.sprite:  # bekleyen kişi de gece birlikler gibi seçilir
		visual.sprite.material = RimLight.shared(RimLight.UNIT)
		visual.sprite.self_modulate = DayNightVisual.figure_tint
		visual.sprite.add_to_group(DayNightVisual.GROUP_FIGURE)
	set_process(visual != null and state_property != &"")
	refresh()

## `frames_category` doluyken sahibin özelliğine göre beklenen kare dosyası (yoksa "").
func expected_frames_path() -> String:
	if frames_category == "" or frames_id_property == &"" or _owner_node == null:
		return visual.frames_path if visual else ""
	return VisualKit.frames_path(frames_category, String(_owner_node.get(frames_id_property)))

func _process(_delta: float) -> void:
	refresh()

func refresh() -> void:
	if visual == null:
		return
	var on := false
	if state_property != &"" and _owner_node:
		on = bool(_owner_node.get(state_property))
	visual.play(VisualKit.pick(visual.frames, [state_anim, &"idle"]) if on else &"idle")
