class_name MenuLayout
extends RefCounted
## W. Menü: ekran yerleşimi yardımcıları. Güvenli alan boşluklarını (çentik, kenar çubukları) ve kenar
## boşluğunu düşerek içeriğin kullanılabileceği dikdörtgeni verir; 19.5:9 ve 4:3 gibi oranlarda taşmayı önler.

const DEFAULT_MARGIN := 12.0

## `vp`: görüntü boyutu, `ins`: güvenli alan boşlukları (sol, üst, sağ, alt), `margin`: ek kenar boşluğu.
## Sonuç her zaman en az 1x1 boyutludur ve görüntünün içinde kalır.
static func content_rect(vp: Vector2, ins: Vector4, margin := DEFAULT_MARGIN) -> Rect2:
	var left := clampf(ins.x + margin, 0.0, maxf(vp.x - 1.0, 0.0))
	var top := clampf(ins.y + margin, 0.0, maxf(vp.y - 1.0, 0.0))
	var right := clampf(vp.x - ins.z - margin, left + 1.0, maxf(vp.x, left + 1.0))
	var bottom := clampf(vp.y - ins.w - margin, top + 1.0, maxf(vp.y, top + 1.0))
	return Rect2(left, top, right - left, bottom - top)

## `size` boyutlu bir paneli içerik alanında ortalar; alana sığmıyorsa küçültür.
static func centered(area: Rect2, size: Vector2) -> Rect2:
	var s := Vector2(minf(size.x, area.size.x), minf(size.y, area.size.y))
	return Rect2(area.position + (area.size - s) * 0.5, s)
