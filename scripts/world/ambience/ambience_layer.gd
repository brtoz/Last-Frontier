class_name AmbienceLayer
extends Resource
## Bölge ortamının tek katmanı: yatayda dikişsiz doku, hızı ve pusa ne kadar gömüldüğü (`RegionAmbience.layers`).

@export var texture: Texture2D
## Kameraya göre hız: 0 ekrana sabit, 1 dünyayla birlikte, 1'den büyük ön plan.
@export var speed := 0.5
## Dokunun alt kenarı (dünya y; 0 zemin). `pin_top` açıkken görünen alanın tepesinden uzaklık.
@export var bottom := 0.0
@export var pin_top := false
## Rüzgârla sürüklenme (px/sn).
@export var drift := 0.0
## Her gün bu kadar kaymış başlar (px): bulutlar her sabah başka dizilir.
@export var day_shift := 0.0
## Pus rengine karışma payı (uzak katmanda büyük) ve genel saydamlık.
@export_range(0.0, 1.0) var haze := 0.3
@export_range(0.0, 1.0) var alpha := 1.0
## Çizimdeki lambaların (açık sıcak renkli pikseller) gece ve pusta parlak kalma payı; 0: lamba da herkes gibi söner.
@export_range(0.0, 1.0) var glow := 0.0
## Ön plan: karakterlerin önünde, dünyanın ışığıyla (gece rengi, lamba) çizilir.
@export var front := false
## Bu grafik kalitesinden aşağıda çizilmez (0 düşük, 1 orta, 2 yüksek).
@export_range(0, 2) var min_quality := 0
