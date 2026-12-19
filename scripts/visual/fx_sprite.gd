class_name FxSprite
extends AnimatedSprite2D
## Tek seferlik efekt sprite'ı (X2): V3'ün `assets/effects/<id>/<id>_frames.tres` karelerini bir kez
## oynatır, bitince havuzuna (`NodePool`) döner. `Fx.sprite()` oluşturur; elle kullanılmaz.

const GROUP := &"fx_sprites"

## Efekt kimliği (havuz anahtarı).
var effect_id: StringName = &""
## Güvenlik süresi: animation_finished gelmezse (döngülü kare dosyası, durmuş işlem) bu kadar sn sonra döner.
var _life := 0.0

func _init() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animation_finished.connect(_finish)

## NodePool her acquire'da çağırır.
func pool_reset() -> void:
	add_to_group(GROUP)
	modulate = Color.WHITE
	flip_h = false
	frame = 0
	frame_progress = 0.0

func start(frames: SpriteFrames, anim: StringName, life: float) -> void:
	if sprite_frames != frames:
		sprite_frames = frames
	_life = life + 0.25
	set_process(true)
	play(anim)

func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		_finish()

func _finish() -> void:
	set_process(false)
	stop()
	if is_in_group(GROUP):
		remove_from_group(GROUP)
	NodePool.release_or_free(self)

func is_active() -> bool:
	return is_in_group(GROUP)
