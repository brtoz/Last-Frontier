#!/usr/bin/env python3
"""Yerleşim, enkaz ve gizli oda çizimlerini ortamın renk ailesine taşır: mor taş sıcak griye, mavi sac kurşuniye, gündüz pencere
sönük kehribara döner. Biçim, kare ve alfa değişmez. Yeniden çalıştırmak bir şey değiştirmez (hedef renkler
kaynakta yoktur). `build_bina.sh` binaları yeniden üretince bundan sonra bir kez çalıştırılır."""
import glob
import os

import numpy as np
from PIL import Image

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
ESLEME = {
    '1a1626': '1e1917', '2b2438': '2e2623', '433a52': '4b413b', '6a5f72': '70645a', '9a8f95': '998c7d',
    'cfc4b8': 'cbbda6', 'f2ead8': 'ebdfc6',
    '3b4650': '454a46', '7f93a0': '888f86', 'a9d0dc': 'b6bfb0', 'c8d8f0': 'c9cdbb',
    '2f4f7a': '4d5a58', '4f86b8': '72867f',
    'f5c542': 'dca23f', 'ffe9a0': 'f0cf85',
}
YOLLAR = [p for p in glob.glob(os.path.join(KOK, 'assets/buildings/*/*.png')) if not p.endswith('_light.png')] \
    + [os.path.join(KOK, 'assets/environment', n, n + '.png') for n in ('stand_weapon', 'stand_tool', 'stand_apron', 'debris')] \
    + [os.path.join(KOK, 'assets/environment/secrets', n, n + '.png') for n in ('secret_wall', 'secret_hatch', 'secret_tunnel')] \
    + [os.path.join(KOK, 'assets/ui/panel_frame.png')]


def sayi(h):
    return int(h, 16)


for yol in sorted(YOLLAR):
    a = np.array(Image.open(yol).convert('RGBA'))
    k = (a[..., 0].astype(int) << 16) | (a[..., 1].astype(int) << 8) | a[..., 2]
    y = k.copy()
    for eski, yeni in ESLEME.items():
        y[k == sayi(eski)] = sayi(yeni)
    if (y != k).any():
        a[..., 0], a[..., 1], a[..., 2] = y >> 16, (y >> 8) & 255, y & 255
        Image.fromarray(a, 'RGBA').save(yol, optimize=True)
        print(os.path.relpath(yol, KOK))
