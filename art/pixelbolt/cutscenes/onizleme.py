#!/usr/bin/env python3
"""B2 ara sahne önizlemeleri (yalnız inceleme için). Her sahnenin panoları, oyundaki gibi 640x360 orta kesitle,
alt alta tek görselde. Kullanım: onizleme.py <pano_klasörü> <çıktı_klasörü>"""
import os
import sys
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
groups = {}
for f in sorted(os.listdir(src)):
    if f.endswith(".png"):
        scene, _n = f[:-4].rsplit("_", 1)
        groups.setdefault(scene, []).append(f)
for scene, files in groups.items():
    ims = [Image.open(os.path.join(src, f)).convert("RGBA") for f in files]
    out = Image.new("RGBA", (640, 364 * len(ims) - 4), (40, 40, 44, 255))
    for i, im in enumerate(ims):
        x = (im.width - 640) // 2
        y = (im.height - 360) // 2
        out.paste(im.crop((x, y, x + 640, y + 360)), (0, i * 364))
    out.save(os.path.join(dst, scene + ".png"))
    print("önizleme:", scene)
