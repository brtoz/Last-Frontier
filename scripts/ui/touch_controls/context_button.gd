class_name ContextButton
extends TouchButton
## Bağlama duyarlı etkileşim düğmesi. Yakındaki nesnenin get_prompt() metni düğmenin üstünde,
## koyu bir şerit içinde gösterilir (uzun metinler daireye sığmadığı için); dairede kısa "Kullan" yazar.
## Nesne yoksa düğme soluk ve etkisizdir.

const BUTTON_TEXT := "Kullan"  # i18n
## Y1: `Interactable.prompt` varsayılanı (çekirdek dosya, çıkarma betiği oradan okumaz). Temel sınıfın istemi
## (sahnede verilen "Topla", "Kurtar"…) burada, ekrana basılırken çevrilir; alt sınıfların hazır çevrilmiş
## istemlerinde ikinci `tr()` etkisizdir.
const DEFAULT_PROMPT := "Etkileşim"  # i18n
const PROMPT_WIDTH := 240.0

## Ekrana dokununca etkileşim (TouchControls dokunuşu yakalar): daire çizilmez ve düğmenin kendisi
## dokunuş almaz; yalnızca istem şeridi görünür. false: eski görünür düğme.
@export var tap_anywhere := true

var target: Node = null
var _prompt: Label

func _ready() -> void:
	action = &"interact"
	super._ready()
	_prompt = Label.new()
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt.add_theme_font_size_override("font_size", 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.04, 0.08, 0.75)
	bg.set_content_margin_all(3)
	_prompt.add_theme_stylebox_override("normal", bg)
	# Düğmenin sağ kenarına hizalı, üstünde.
	_prompt.anchor_left = 1.0
	_prompt.anchor_right = 1.0
	_prompt.offset_left = -PROMPT_WIDTH
	_prompt.offset_right = 0.0
	_prompt.offset_top = -24.0
	_prompt.offset_bottom = -6.0
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_prompt)
	if tap_anywhere:
		# Daire yok: istem şeridi düğmenin alt kenarına iner.
		_prompt.offset_top = -18.0
		_prompt.offset_bottom = 0.0
		_prompt.anchor_top = 1.0
		_prompt.anchor_bottom = 1.0
		if _label != null:
			_label.visible = false
	EventBus.interaction_target_changed.connect(set_target)
	set_target(null)

func _hit(pos: Vector2) -> bool:
	return false if tap_anywhere else super._hit(pos)

func _draw() -> void:
	if not tap_anywhere:
		super._draw()

## Ekrana dokunuşla etkileşim: hedef varsa `interact` eylemini bir kez yollar. true: yollandı.
func tap() -> bool:
	if not enabled or not is_visible_in_tree():
		return false
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		ev.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
	return true

func set_target(t: Node) -> void:
	target = t
	_refresh()

func _process(_delta: float) -> void:
	if target != null:
		_refresh()

func get_prompt_text() -> String:
	return _prompt.text if _prompt != null else ""

func _refresh() -> void:
	if target != null and not is_instance_valid(target):
		target = null
	var has_target := target != null and target.has_method("get_prompt")
	enabled = has_target
	set_label_text(tr(BUTTON_TEXT) if has_target else "")
	if _prompt != null:
		_prompt.text = tr(target.get_prompt()) if has_target else ""
		_prompt.visible = has_target
