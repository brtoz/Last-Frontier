class_name CutscenePanel
extends Resource
## Ara sahnenin bir panosu (B2, GDD 11.4): görsel, alt bantta yazılan Türkçe metin ve yavaş kaydırma.
## Metin `.tres`'te Türkçe kalır, ekrana basılırken `tr()` ile çevrilir (MIMARI: Yerelleştirme).

## Pano görselinin yolu (`assets/story/cutscenes/<sahne>_<n>.png`, tools/art/ortam/panolar.py çizer). Görüntüden
## büyükse kaydırma payı olur. Doğrudan doku değil yol tutulur: kütüphane oyun boyunca bellekte kalır, panolar
## (tanesi 1,1 MB) yalnız gösterilirken yüklenir.
@export_file("*.png") var texture_path := ""
## Yolun dokusu; tutulmaz, isteyen (oynatıcı) bıraktığında bellekten düşer.
var texture: Texture2D:
	get:
		return load(texture_path) as Texture2D if ResourceLoader.exists(texture_path) else null
## Alt bantta yazılan metin (kısa, gerilimli; en çok iki satır).
@export_multiline var text := ""
## Pano ekranda en az bu kadar kalır (sn); metin uzunsa okuma süresi kadar uzar. Dokunuş beklemeden ilerletir.
@export var duration := 7.0
## Kaydırma başı ve sonu: -1..1 (x: sol..sağ, y: üst..alt). Görselin kaydırma payı içinde konum.
@export var pan_from := Vector2(-1.0, 0.0)
@export var pan_to := Vector2(1.0, 0.0)
## Yakınlaşma başı ve sonu (1 = piksel piksel; piksel sanatı bozulmasın diye varsayılan 1).
@export var zoom_from := 1.0
@export var zoom_to := 1.0
