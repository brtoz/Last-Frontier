#!/usr/bin/env python3
"""V3 önizlemeleri (art/onizleme/). Yalnızca inceleme içindir; oyun dosyası üretmez.

Kullanım:
  onizleme.py katman <png> <çıktı.png>              8x büyütme, koyu gri zemin
  onizleme.py bilesik <bölge_klasörü> <çıktı.png>   gökyüzü + 3 katman, 640x360 kesit, 2x;
                                                   gündüz/akşam/gece (CanvasModulate benzetimi) alt alta
  onizleme.py serit <png> <kare_g> <kare_y> <çıktı.png>   efekt şeridi, 8x, koyu gri zemin
  onizleme.py gif <png> <kare_g> <kare_y> <fps> <çıktı.gif> efekt animasyonu, 8x, koyu gri zemin
Pillow gerekir (pip install pillow).
"""
import sys
from PIL import Image

BG = (40, 40, 44, 255)
# DayNightVisual (S raporu) gökyüzü ve modulate renkleri: gün, akşam, gece.
PHASES = [((0x6F, 0xA8, 0xC8), (255, 255, 255)), ((0xD9, 0x74, 0x4A), (255, 0xC9, 0xA0)), ((0x2E, 0x3F, 0x7A), (0x5F, 0x73, 0xB5))]
SPEEDS = [0.10, 0.30, 0.60]


def on_bg(im: Image.Image, scale: int) -> Image.Image:
	im = im.convert("RGBA")
	out = Image.new("RGBA", im.size, BG)
	out.alpha_composite(im)
	return out.resize((im.width * scale, im.height * scale), Image.NEAREST)


def modulate(im: Image.Image, m) -> Image.Image:
	r, g, b, a = im.split()
	r = r.point(lambda v: v * m[0] // 255)
	g = g.point(lambda v: v * m[1] // 255)
	b = b.point(lambda v: v * m[2] // 255)
	return Image.merge("RGBA", (r, g, b, a))


def composite(folder: str, cam_x: int = 300) -> Image.Image:
	layers = [Image.open(f"{folder}/layer_{n}.png").convert("RGBA") for n in (1, 2, 3)]
	ground = 300  # zemin çizgisi ekranda (oyundaki gibi alt kısımda oyun alanı kalır)
	rows = []
	for sky, mod in PHASES:
		frame = Image.new("RGBA", (640, 360), sky + (255,))
		for L, sp in zip(layers, SPEEDS):
			off = int(cam_x * sp) % L.width
			x = -off
			while x < 640:
				frame.alpha_composite(L, (x, ground - L.height + 1)) if x >= 0 else frame.alpha_composite(L.crop((-x, 0, L.width, L.height)), (0, ground - L.height + 1))
				x += L.width
		# oyun alanı zemini (yer tutucu)
		frame.paste((74, 53, 38, 255), (0, ground + 1, 640, 360))
		rows.append(modulate(frame, mod))
	out = Image.new("RGBA", (640, 360 * len(rows)))
	for i, r in enumerate(rows):
		out.paste(r, (0, 360 * i))
	return out.resize((out.width * 2, out.height * 2), Image.NEAREST)


def strip(path: str, fw: int, fh: int) -> Image.Image:
	im = Image.open(path).convert("RGBA")
	n = im.width // fw
	gap = 2
	out = Image.new("RGBA", (n * fw + (n + 1) * gap, fh + 2 * gap), BG)
	for i in range(n):
		out.alpha_composite(im.crop((i * fw, 0, (i + 1) * fw, fh)), (gap + i * (fw + gap), gap))
	return out.resize((out.width * 8, out.height * 8), Image.NEAREST)


def gif(path: str, fw: int, fh: int, fps: int, out: str) -> None:
	im = Image.open(path).convert("RGBA")
	frames = []
	for i in range(im.width // fw):
		f = Image.new("RGBA", (fw, fh), BG)
		f.alpha_composite(im.crop((i * fw, 0, (i + 1) * fw, fh)))
		frames.append(f.convert("RGB").resize((fw * 8, fh * 8), Image.NEAREST))
	frames[0].save(out, save_all=True, append_images=frames[1:], duration=int(1000 / fps), loop=0)


def main() -> None:
	kind = sys.argv[1]
	if kind == "katman":
		on_bg(Image.open(sys.argv[2]), 8).save(sys.argv[3])
	elif kind == "bilesik":
		composite(sys.argv[2]).save(sys.argv[3])
	elif kind == "serit":
		strip(sys.argv[2], int(sys.argv[3]), int(sys.argv[4])).save(sys.argv[5])
	elif kind == "gif":
		gif(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), sys.argv[6])
	else:
		sys.exit(__doc__)


if __name__ == "__main__":
	main()
