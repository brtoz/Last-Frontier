class_name VisualKit
## Görsel entegrasyon yardımcıları (S, Aşama 7). Kare dosyası yolları, VisualComponent'e çalışma
## anında kare atama (rol değişimi, zombi türü), ayak hizası, animasyon süresi ve kaliteye bağlı
## sayılar. Durumsuzdur; yalnızca statik fonksiyonlar.

## Kare dosyası yolu (MIMARI → Görsel sözleşmesi): assets/<kat>/<id>/<id>_frames.tres
static func frames_path(category: String, id: String) -> String:
	return "res://assets/%s/%s/%s_frames.tres" % [category, id, id]

## Yol → SpriteFrames: dosya yerine kullanılacak kareler (test ve hata ayıklama; varlıklar gelmeden
## kodla üretilen sprite sheet denemesi). Boşken etkisizdir.
static var frames_override := {}

## Yol boşsa ya da dosya yoksa null.
static func load_frames(path: String) -> SpriteFrames:
	if frames_override.has(path):
		return frames_override[path] as SpriteFrames
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as SpriteFrames

## VisualComponent'e çalışma anında kare dosyası atar (null: sprite kaldırılır, yer tutucu geri gelir).
## `hide_placeholder` false ise yer tutucuya dokunulmaz (inşa noktası gibi kendi yönetenler).
static func apply_frames(v: VisualComponent, f: SpriteFrames, hide_placeholder := true) -> void:
	if v == null:
		return
	var ph := v.get_node_or_null(v.placeholder) as CanvasItem if not v.placeholder.is_empty() else null
	if f == null:
		v.frames = null
		if v.sprite:
			v.sprite.queue_free()
			v.sprite = null
		if ph and hide_placeholder:
			ph.visible = true
		return
	var anim := v.current_anim
	v.frames = f
	if v.sprite:
		v.sprite.sprite_frames = f
	else:
		v.sprite = AnimatedSprite2D.new()
		v.sprite.name = "Sprite"
		v.sprite.centered = true
		v.sprite.offset = v.offset
		v.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		v.sprite.sprite_frames = f
		v.add_child(v.sprite)
		v.sprite.animation_finished.connect(func() -> void: v.animation_finished.emit(v.current_anim))
	v.sprite.flip_h = (v.facing() < 0.0) != v.art_faces_left
	if ph:
		ph.visible = not hide_placeholder
	fit_feet(v)
	v.current_anim = &""
	v.play(anim if anim != &"" else v.default_anim)

## Ayak hizası (Art Bible 6): `offset` verilmemişse karenin alt kenarı düğüm konumuna (zemin) gelir.
static func fit_feet(v: VisualComponent) -> void:
	if v == null or v.sprite == null or v.offset != Vector2.ZERO:
		return
	var size := frame_size(v.frames)
	if size.y > 0.0:
		v.sprite.offset = Vector2(0.0, -roundf(size.y * 0.5))

## İlk animasyonun ilk karesinin boyutu (yoksa sıfır).
static func frame_size(f: SpriteFrames) -> Vector2:
	if f == null:
		return Vector2.ZERO
	for a in f.get_animation_names():
		if f.get_frame_count(a) > 0:
			var tex := f.get_frame_texture(a, 0)
			if tex:
				return tex.get_size()
	return Vector2.ZERO

## Adaylardan kare dosyasında bulunan ilki; hiçbiri yoksa &"".
static func pick(f: SpriteFrames, names: Array) -> StringName:
	if f == null:
		return &""
	for n in names:
		if f.has_animation(StringName(n)):
			return StringName(n)
	return &""

## Animasyonun saniye cinsinden süresi (yoksa 0).
static func anim_length(f: SpriteFrames, anim: StringName) -> float:
	if f == null or not f.has_animation(anim):
		return 0.0
	var fps := f.get_animation_speed(anim)
	if fps <= 0.0:
		return 0.0
	var total := 0.0
	for i in f.get_frame_count(anim):
		total += f.get_frame_duration(anim, i)
	return total / fps

## Animasyonu belirli bir karede durdurur (inşaat ilerlemesi gibi).
static func show_frame(v: VisualComponent, anim: StringName, ratio: float) -> void:
	if v == null or v.sprite == null or not v.frames.has_animation(anim):
		return
	var n := v.frames.get_frame_count(anim)
	var i := clampi(int(floor(clampf(ratio, 0.0, 1.0) * n)), 0, n - 1)
	v.current_anim = anim
	if v.sprite.animation != anim:
		v.sprite.animation = anim
	v.sprite.pause()
	v.sprite.frame = i

## Kare dosyası yokken gizlenecek yer tutucular: `root`un altındaki CanvasItem çocukları
## (`keep` adları ve VisualComponent/sürücü hariç).
static func set_placeholders_visible(root: Node, visible: bool, keep: PackedStringArray = PackedStringArray()) -> void:
	if root == null:
		return
	for c in root.get_children():
		if c is VisualComponent or c is BuildingVisual or not c is CanvasItem or keep.has(String(c.name)):
			continue
		if c is Light2D:
			continue
		(c as CanvasItem).visible = visible

# --- Kalite (Settings.quality) ---
static func quality() -> int:
	return Settings.quality

## Parçacık sayısı çarpanı: yüksek 1, orta 0,6, düşük 0,3.
static func particle_scale(q: int = -1) -> float:
	if q < 0:
		q = quality()
	match q:
		Settings.Quality.LOW:
			return 0.3
		Settings.Quality.MEDIUM:
			return 0.6
	return 1.0

## Görünen parallax katman sayısı: düşük 1, orta 2, yüksek hepsi (`total`).
static func parallax_layers(total: int, q: int = -1) -> int:
	if q < 0:
		q = quality()
	match q:
		Settings.Quality.LOW:
			return mini(1, total)
		Settings.Quality.MEDIUM:
			return mini(2, total)
	return total

## Gerçek zamanlı ışık açık mı (düşük kalitede kapalı).
static func lights_enabled(q: int = -1) -> bool:
	if q < 0:
		q = quality()
	return q != Settings.Quality.LOW

## Işık gölgesi (yalnızca yüksek kalitede).
static func light_shadows(q: int = -1) -> bool:
	if q < 0:
		q = quality()
	return q == Settings.Quality.HIGH
