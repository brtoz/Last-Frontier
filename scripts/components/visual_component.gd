class_name VisualComponent
extends Node2D
## Görsel sözleşmesi (Aşama 7, MIMARI → Görsel sözleşmesi).
## Varlık sahnesine çocuk olarak eklenir. `frames` (SpriteFrames) atanırsa ve yüklenebilirse bir
## AnimatedSprite2D oluşturur, `placeholder` düğümünü gizler. Kare dosyası yoksa hiçbir şey değişmez:
## yer tutucu görünüm kalır, oyun hiçbir aşamada bozulmaz.
## Animasyon adları GDD 13.3: idle, walk, run, interact, work, attack, defend, hit, injured, death.

signal animation_finished(anim: StringName)

## Kare dosyası (assets/<kat>/<id>/<id>_frames.tres). Boşsa `frames_path` denenir.
@export var frames: SpriteFrames
@export_file("*.tres") var frames_path := ""
## Kare dosyası yüklenince gizlenecek yer tutucu (ör. "../Visual").
@export var placeholder: NodePath = ^"../Visual"
@export var default_anim: StringName = &"idle"
## Sprite'ın ayak hizası: AnimatedSprite2D bu kadar yukarı kaydırılır (kare tabanı = zemin).
@export var offset := Vector2.ZERO
## Kaynak çizim sağa bakıyorsa false; sola bakıyorsa true.
@export var art_faces_left := false

var sprite: AnimatedSprite2D
var current_anim: StringName = &""
var _facing := 1.0

func _ready() -> void:
	if frames == null and frames_path != "" and ResourceLoader.exists(frames_path):
		frames = load(frames_path) as SpriteFrames
	if frames == null:
		return
	sprite = AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	sprite.centered = true
	sprite.offset = offset
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.animation_finished.connect(func() -> void: animation_finished.emit(current_anim))
	var ph := get_node_or_null(placeholder) as CanvasItem
	if ph:
		ph.visible = false
	play(default_anim)

## Kare dosyası yüklü mü?
func has_frames() -> bool:
	return sprite != null

## Animasyonu oynatır (zaten oynuyorsa baştan başlatmaz). Yoksa default_anim'e düşer.
func play(anim: StringName) -> void:
	if sprite == null:
		current_anim = anim
		return
	var a := anim
	if not frames.has_animation(a):
		a = default_anim if frames.has_animation(default_anim) else &""
	if a == &"":
		return
	current_anim = anim
	if sprite.animation != a or not sprite.is_playing():
		sprite.play(a)

## dir < 0: sola, > 0: sağa bakar.
func face(dir: float) -> void:
	if dir == 0.0:
		return
	_facing = signf(dir)
	if sprite:
		sprite.flip_h = (_facing < 0.0) != art_faces_left

func facing() -> float:
	return _facing

## Düğümün çocukları arasındaki ilk VisualComponent.
static func of(node: Node) -> VisualComponent:
	if node == null:
		return null
	for c in node.get_children():
		if c is VisualComponent:
			return c
	return null
