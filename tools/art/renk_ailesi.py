#!/usr/bin/env python3
"""Yerleşim, enkaz, araç, sandık, kamp ve gizli oda çizimlerini ortamın renk ailesine taşır: mor taş sıcak griye, mavi sac kurşuniye, gündüz pencere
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
    '5a4e5b': '564a42', '867882': '7c6f63', 'b3a5ad': 'aa9c8c', '4d4558': '4b413b', '6e6678': '70645a',
    '3b4650': '454a46', '7f93a0': '888f86', 'a9d0dc': 'b6bfb0', 'c8d8f0': 'c9cdbb',
    '2f4f7a': '4d5a58', '4f86b8': '72867f',
    'f5c542': 'dca23f', 'ffe9a0': 'f0cf85',
}
YOLLAR = [p for p in glob.glob(os.path.join(KOK, 'assets/buildings/*/*.png')) if not p.endswith('_light.png')] \
    + [os.path.join(KOK, 'assets/environment', n, n + '.png') for n in ('stand_weapon', 'stand_tool', 'stand_apron', 'debris',
        'vehicle', 'vehicle_wreck', 'supply_cache', 'survivor_camp', 'dropped_weapon', 'story_point', 'vehicle_sign', 'document')] \
    + [os.path.join(KOK, 'assets/environment/secrets', n, n + '.png') for n in ('secret_wall', 'secret_hatch', 'secret_tunnel')] \
    + [os.path.join(KOK, 'assets/ui', n) for n in ('panel_frame.png', 'title.png')]
BASLIK_EK = {'0d0b14': '120d0b', '8e2a34': '712e20'}
# Diyalog portreleri: mor ve lacivert fon sıcak koyuya döner; ten ve atkı durur.
PORTRE = {'1f3550': '3b423d', '2a3440': '363a34', '3e4e5e': '565b51', '0f1530': '231b17', '1b2550': '3a2e26'}
# Duman ve toz: yalnız taş tonları döner, alevin parlaklığı durur.
DUMAN = [os.path.join(KOK, 'assets/effects', n) for n in ('explosion', 'dust', 'campfire')]
TAS = ('5a4e5b', '867882', 'b3a5ad', '4d4558', '6e6678')


def sayi(h):
    return int(h, 16)


DUMAN = [p for d in DUMAN for p in glob.glob(d + '/*.png')]
PORTRELER = glob.glob(os.path.join(KOK, 'assets/ui/portraits/*.png'))
for yol in sorted(YOLLAR + DUMAN + PORTRELER):
    a = np.array(Image.open(yol).convert('RGBA'))
    k = (a[..., 0].astype(int) << 16) | (a[..., 1].astype(int) << 8) | a[..., 2]
    y = k.copy()
    for eski, yeni in (ESLEME | (BASLIK_EK if yol.endswith('title.png') else PORTRE if yol in PORTRELER else {})).items():
        if yol in DUMAN and eski not in TAS:
            continue
        y[k == sayi(eski)] = sayi(yeni)
    if (y != k).any():
        a[..., 0], a[..., 1], a[..., 2] = y >> 16, (y >> 8) & 255, y & 255
        Image.fromarray(a, 'RGBA').save(yol, optimize=True)
        print(os.path.relpath(yol, KOK))
