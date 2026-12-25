#!/usr/bin/env python3
"""Bütün bölgelerin paylaştığı çizimler: bulutlar ve yere düşen ışık lekesi.
Kullanım: python3 tools/art/ortam/ortak.py [ad ...]
Yazdığı yer: assets/environment/ortak/ortam/*.png."""
import math
import random

from ortam_cizim import AILE, BAYER, W, Tuval, calistir, gurultu

S_ = AILE['tas']


def bulut_serit(tohum, h, liste):
    """Yatık bulut bantları (iki ton); alt kenar düzenli noktalarla seyrelir, saydamlığı gölgelendirici verir."""
    r = random.Random(tohum)
    t = Tuval(W, h, True)
    for cx, cy, w_, hh in liste:
        ust = gurultu(w_ * 2, 2, 17, r)[0]
        alt = gurultu(w_ * 2, 2, 23, r)[0]
        for x in range(-w_, w_):
            f = 1 - (x / w_) ** 2
            u = hh * f * (0.35 + 0.9 * ust[x + w_])
            a = hh * f * (0.18 + 0.55 * alt[x + w_])
            for y in range(int(-u), int(a) + 1):
                d = y / max(a, 1)
                if d > 0.15 and (d - 0.15) / 0.85 > BAYER[(cy + y) % 4, (cx + x) % 4]:
                    continue
                t.nokta(cx + x, cy + y, S_[4] if d > -0.1 else S_[5])
    return t


def bulut():
    """Yüksek, seyrek bulutlar."""
    return bulut_serit(5, 110, ((120, 58, 170, 15), (640, 34, 190, 13), (930, 80, 80, 7)))


def bulut_alcak():
    """Ufka yakın küçük parçalar; öbür katmandan ayrı hızda kayar, dizilişi hep değişir."""
    return bulut_serit(9, 70, ((90, 40, 70, 6), (210, 48, 34, 4), (470, 26, 110, 8), (760, 44, 58, 5), (842, 38, 26, 3)))


def isik_yer():
    """Kapı, fener ve pencere önünde yere düşen ışık: beyaz, dört basamaklı saydamlık (rengi oyun verir)."""
    w, h = 112, 20
    t = Tuval(w, h)
    for y in range(h):
        for x in range(w):
            d = math.hypot((x - w / 2 + 0.5) / (w / 2), (y + 0.5) / h)
            k = int((1 - d) * 4 + BAYER[y % 4, x % 4])
            if k > 0:
                t.a[y, x] = (255, 255, 255, min(k, 4) * 34)
    return t


URET = {'bulut': bulut, 'bulut_alcak': bulut_alcak, 'isik_yer': isik_yer}

if __name__ == '__main__':
    calistir('ortak', URET)
