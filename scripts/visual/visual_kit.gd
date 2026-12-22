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
	v.set_frames(f, hide_placeholder)
	fit_feet(v)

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

## Çizimi bulunamayan nesnenin varsayılan tepesi (px).
const DEFAULT_TOP := -44.0
static var _top_cache := {}

## Düğümün çizim tepesi (yerel y): kendi VisualComponent'i ya da Sprite2D'si, yoksa bir alttaki çocuğunki.
## Karenin üstündeki saydam boşluk sayılmaz; animasyonun ilk karesine bakılır (oynarken zıplamaz).
static func top_y(node: Node2D) -> float:
	for root: Node in [node] + node.get_children():
		var tex: Texture2D = null
		var base := 0.0
		var v := VisualComponent.of(root)
		if v != null and v.has_frames() and v.frames.get_frame_count(v.sprite.animation) > 0:
			tex = v.frames.get_frame_texture(v.sprite.animation, 0)
			base = v.sprite.offset.y
		else:
			for c in root.get_children():
				if c is Sprite2D and (c as Sprite2D).texture != null and (c as Sprite2D).visible:
					tex = (c as Sprite2D).texture
					base = (c as Sprite2D).position.y + (c as Sprite2D).offset.y
					if not (c as Sprite2D).centered:
						base += tex.get_height() * 0.5
					break
		if tex != null:
			return base - tex.get_height() * 0.5 + blank_top(tex)
	return DEFAULT_TOP

## Karenin üstündeki saydam boşluk (px).
static func blank_top(tex: Texture2D) -> float:
	var id := tex.get_instance_id()  # dokunun kendisi tutulmaz: önbellek onu bellekte alıkoymasın
	if not _top_cache.has(id):
		var img := tex.get_image()
		_top_cache[id] = float(img.get_used_rect().position.y) if img != null and not img.is_compressed() else 0.0
	return _top_cache[id]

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
## (`keep` adları, VisualComponent/sürücü ve etkileşim noktaları hariç).
static func set_placeholders_visible(root: Node, visible: bool, keep: PackedStringArray = PackedStringArray()) -> void:
	if root == null:
		return
	for c in root.get_children():
		if c is VisualComponent or c is BuildingVisual or not c is CanvasItem or keep.has(String(c.name)):
			continue
		if c is Light2D or c is Interactable:  # etkileşim noktaları (rol tezgâhı) yer tutucu değildir
			continue
		(c as CanvasItem).visible = visible

# --- Kalite (Settings.quality) ---
static func quality() -> int:
	return Settings.quality

## Parçacık sayısı çarpanı: ortak kalite tablosundan (`PerfQuality`, T).
static func particle_scale(q: int = -1) -> float:
	return float(PerfQuality.value(&"particle_scale", q))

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

## Gerçek zamanlı ışık açık mı (ortak kalite tablosu, `PerfQuality`).
static func lights_enabled(q: int = -1) -> bool:
	return PerfQuality.lights_enabled(q)

## Işık gölgesi (ortak kalite tablosu, `PerfQuality`).
static func light_shadows(q: int = -1) -> bool:
	return PerfQuality.shadows_enabled(q)
