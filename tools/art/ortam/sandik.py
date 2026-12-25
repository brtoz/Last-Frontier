#!/usr/bin/env python3
"""Terk edilmiş depoların (`SupplyCache.look`) bölgeye göre kılıfları: üstte kapalı, altta aranmış kare (48x48).
Kullanım: python3 tools/art/ortam/sandik.py [ad ...]
Yazdığı yer: assets/environment/supply_cache/<ad>.png ve <ad>_frames.tres. Kapalı karede sarı kilit "aranabilir" der."""
import os
import random
import sys

from ortam_cizim import AILE, Tuval, ot, rgb
from yapi_cizim import akinti, paslandir

G, K, A_, O, T, S_, M, P, GO, L_ = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba'))
YESIL = [rgb(c) for c in ('#1e2a24', '#2f4438', '#456353', '#6b8a74', '#9bb39c')]
HAKI = [rgb(c) for c in ('#23261a', '#353a24', '#4c5232', '#6b7146', '#8f9463')]
KOYU = GO[0]
N = 48


def kilit(t, x, y):
    t.kutu(x, y, 5, 6, A_[3])
    t.kutu(x, y, 5, 1, A_[5])
    t.kutu(x + 4, y + 1, 1, 5, A_[2])
    t.kutu(x + 2, y + 2, 1, 2, KOYU)


def govde(t, x, y, w, h, renk):
    t.kutu(x, y, w, h, renk[2])
    t.kutu(x, y, w, 1, renk[4])
    t.kutu(x, y + 1, 1, h - 1, renk[3])
    t.kutu(x + w - 3, y + 1, 3, h - 1, renk[1])
    t.kutu(x, y + h - 1, w, 1, renk[0])


def dolap(t, y0, r, acik, renk, isaret, raf):
    """Ayaklı sac dolap: iki kapak; açıkta kapaklar yana döner, raflar boş."""
    x, w, h = 9, 30, 38
    y = y0 + N - h - 2
    for q in (x + 1, x + w - 4):
        t.kutu(q, y0 + N - 2, 3, 2, renk[0])
    govde(t, x, y, w, h, renk)
    if acik:
        t.kutu(x + 3, y + 3, w - 6, h - 6, KOYU)
        for q in range(9, h - 6, 9):
            t.kutu(x + 3, y + 3 + q, w - 6, 1, renk[1])
        t.kutu(x + 6, y + h - 7, 6, 3, raf[1])
        t.nokta(x + 18, y + 11, raf[2])
        for s, q in ((-1, x - 5), (1, x + w)):
            t.kutu(q, y + 2, 5, h - 3, renk[3] if s < 0 else renk[1])
            t.kutu(q, y + 2, 5, 1, renk[4])
    else:
        t.kutu(x + w // 2 - 1, y + 2, 1, h - 4, renk[0])
        t.kutu(x + w // 2, y + 2, 1, h - 4, renk[3])
        for q in (x + 4, x + w - 11):
            for k in range(3):
                t.kutu(q, y + h - 11 + k * 2, 7, 1, renk[1])
        isaret(t, x + 5, y + 6)
        kilit(t, x + w // 2 - 2, y + 17)
    paslandir(t, x, y + h - 12, w, 12, r, 0.72)
    akinti(t, x + 1, y + 2, w - 4, h - 6, r, 4, renk[1:2], (4, 10))


def hac(renk):
    def ciz(t, x, y):
        t.kutu(x, y, 8, 8, S_[5])
        t.kutu(x + 3, y + 1, 2, 6, renk)
        t.kutu(x + 1, y + 3, 6, 2, renk)
    return ciz


def yildiz(t, x, y):
    for dx, dy, w in ((3, 0, 2), (0, 2, 8), (1, 4, 6), (1, 6, 2), (5, 6, 2)):
        t.kutu(x + dx, y + dy, w, 2 if dy < 6 else 1, A_[3])


def uyari(t, x, y):
    for k in range(7):
        t.kutu(x + 3 - k // 2, y + k, 1 + k // 2 * 2 + 1, 1, A_[3])
    t.kutu(x + 3, y + 2, 1, 3, KOYU)


def kapakli(t, y0, r, acik, renk, w, h, cember, sac=False):
    """Alçak sandık: kapağı kemerli, iki çemberli. Açıkta kapak arkaya yatar, içi boş."""
    x, y = (N - w) // 2, y0 + N - h
    if acik:
        t.kutu(x + 2, y - 5, w - 4, 6, renk[1])
        t.kutu(x + 2, y - 6, w - 4, 1, renk[3])
        t.kutu(x + 1, y, w - 2, 3, KOYU)
    govde(t, x, y + (2 if acik else 0), w, h - (2 if acik else 0), renk)
    if not sac:
        for q in range(5, h - 2, 4):
            t.kutu(x + 1, y + q, w - 2, 1, renk[1])
            t.kutu(x + 1, y + q + 1, w - 5, 1, renk[3])
            t.nokta(x + r.randrange(4, w - 4), y + q - 1, renk[0])
    if not acik:
        t.kutu(x + 1, y - 2, w - 2, 2, renk[3])
        t.kutu(x + 2, y - 3, w - 4, 1, renk[4])
        t.kutu(x - 1, y + 5, w + 2, 1, renk[0])
    for q in (x + 4, x + w - 7):
        t.kutu(q, y - (3 if not acik else -2), 3, h + (3 if not acik else -2), cember[2])
        t.kutu(q, y - (3 if not acik else -2), 1, h + (3 if not acik else -2), cember[3])
        for k in range(y + 3, y0 + N, 5):
            t.nokta(q + 1, k, cember[0])
    if not acik:
        kilit(t, N // 2 - 2, y + 3)


def tahta(t, y0, r, acik):
    kapakli(t, y0, r, acik, G, 34, 19, M)


def asker(t, y0, r, acik):
    kapakli(t, y0, r, acik, HAKI, 36, 18, [HAKI[0], HAKI[1], HAKI[1], HAKI[4]], True)
    y = y0 + N - 9
    for k in range(3):                                                     # damga
        t.kutu(28 + k * 3, y, 2, 4, A_[4])


def pas(t, y0, r, acik):
    kapakli(t, y0, r, acik, [P[0], P[1], P[2], P[3], P[4]], 34, 20, M, True)
    paslandir(t, 7, y0 + N - 18, 34, 18, r, 0.6)
    if not acik:
        kilit(t, N // 2 - 2, y0 + N - 17)


def kasa(t, y0, r, acik):
    """Üst üste plastik market kasaları; açıkta üstteki devrilmiş, boş."""
    def bir(x, y, renk, dolu):
        t.kutu(x, y, 30, 12, renk[1])
        t.kutu(x, y, 30, 2, renk[3])
        t.kutu(x, y + 11, 30, 1, renk[0])
        for q in range(2, 28, 4):
            t.kutu(x + q, y + 4, 3, 2, renk[0])
            t.kutu(x + q, y + 7, 3, 2, renk[0])
        if dolu:
            for q in range(2, 27, 5):
                c = (K[3], A_[3], O[4], S_[4])[r.randrange(4)]
                t.kutu(x + q, y - 4, 4, 4, c)
                t.kutu(x + q, y - 4, 4, 1, S_[5])
    kir = [K[0], K[1], K[2], K[3]]
    if acik:
        bir(9, y0 + N - 12, kir, False)
        for k in range(12):
            t.kutu(24 + k // 3, y0 + N - 24 + k, 18, 1, YESIL[2 if k else 4])
        t.kutu(27, y0 + N - 21, 13, 6, KOYU)
    else:
        bir(9, y0 + N - 12, kir, False)
        bir(9, y0 + N - 24, YESIL, True)
        kilit(t, N // 2 - 2, y0 + N - 15)


def _dolap(renk, isaret, raf):
    return lambda t, y0, r, acik: dolap(t, y0, r, acik, renk, isaret, raf)


BEYAZ = [M[1], S_[2], S_[4], M[4], M[5]]
URET = {
    'tahta': tahta, 'asker': asker, 'pas': pas, 'kasa': kasa,
    'ecza': _dolap(BEYAZ, hac(YESIL[2]), YESIL),
    'celik': _dolap([M[0], M[1], M[2], M[3], M[4]], yildiz, A_),
    'lab': _dolap([YESIL[0], YESIL[1], M[2], YESIL[3], YESIL[4]], uyari, A_),
}
KARE = '''[sub_resource type="AtlasTexture" id="{ad}"]
atlas = ExtResource("1_sheet")
region = Rect2(0, {y}, 48, 48)
filter_clip = true

'''


def yaz(ad):
    kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'environment', 'supply_cache')
    t = Tuval(N, N * 2)
    for i, acik in enumerate((False, True)):
        r = random.Random(ad)
        URET[ad](t, N * i, r, acik)
        for x in (4, 41):                                                  # dibinde ot: nesne zemine otursun
            ot(t, x, N * (i + 1) - 1, 5, O[1:4], r, 4, 3)
    t.yaz(os.path.join(kok, ad + '.png'))
    anim = ', '.join('{\n"frames": [{\n"duration": 1.0,\n"texture": SubResource("%s")\n}],\n"loop": true,\n"name": &"%s",\n"speed": 1.0\n}' % (a, a) for a in ('idle', 'open'))
    with open(os.path.join(kok, ad + '_frames.tres'), 'w', encoding='utf-8') as f:
        f.write('[gd_resource type="SpriteFrames" load_steps=4 format=3]\n\n[ext_resource type="Texture2D" path="res://assets/environment/supply_cache/%s.png" id="1_sheet"]\n\n' % ad
                + KARE.format(ad='idle', y=0) + KARE.format(ad='open', y=48) + '[resource]\nanimations = [' + anim + ']\n')
    print(ad)


if __name__ == '__main__':
    for a_ in (sys.argv[1:] or URET):
        yaz(a_)
