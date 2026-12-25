#!/usr/bin/env python3
"""Terk Edilmiş Kasaba bölgesinin özgün çizimleri: doğanın geri aldığı küçük kasaba sokağı.
Kullanım: python3 tools/art/ortam/kasaba.py [ad ...]     (adsız: hepsi)
Yazdığı yer: assets/environment/kasaba/ortam/*.png; adlar `data/ambience/kasaba/ortam.tres` ile eşleşir."""
import math
import random

import baslangic
from ortam_cizim import (AILE, BAYER, W, Tuval, agac, cali, calistir, gurultu, kume, ot, rgb, sirt_cizgisi, tas, tek, uc_kare)

G, K, A_, O, T, S_, M, P, GO, KM = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'kumas'))
L = AILE['lamba']
# Bölgenin iki ek dizisi: solgun sıva ve güneş yemiş mavi-yeşil boya. Elma kırmızısı ve sağlık yeşili yalnız küçük işarettir.
SV = [rgb(c) for c in ('#5d4c3d', '#846d55', '#a68d6d', '#c2aa86', '#d8c4a0')]
EL = [rgb(c) for c in ('#6b201c', '#6b201c', '#a8352b', '#dc7350')]
BY = [rgb(c) for c in ('#2f3835', '#485651', '#667469', '#8a9584', '#aeb39c')]
DERZ, TAS_DERZ = rgb('#3a2620'), rgb('#38302d')
IVY = [O[0], O[1], K[1], K[2], K[3]]                                       # güz sarmaşığı: yarı yeşil yarı kızıl
YESIL = [O[0], O[1], O[2], O[3], O[4]]


# --- Parçalar ---
def ton(renk, v, x, y):
    k = v * (len(renk) - 1) + (BAYER[int(y) % 4, int(x) % 4] - 0.5) * 0.6
    return renk[max(0, min(len(renk) - 1, int(k + 0.5)))]


def tugla_rengi(x, k, r_, tohum):
    """(x, yerden yükseklik) → tuğla ya da derz rengi; sıra 4 px, tuğla 8 px."""
    s = k // 4
    xx = x + (4 if s % 2 else 0)
    if k % 4 == 3 or xx % 8 == 7:
        return DERZ
    q = (s * 31 + (xx // 8) * 17 + tohum) % 11
    c = [P[1], S_[2], P[1], S_[1], P[0], P[2], S_[2], P[1], S_[1], P[1], P[2]][q]
    return S_[3] if k % 4 == 2 and q in (1, 6) else c


def tas_rengi(x, k, tohum):
    """Gri taş örgü: gizli bodrum duvarıyla aynı ton."""
    s = k // 6
    xx = x + (6 if s % 2 else 0)
    if k % 6 == 5 or xx % 12 == 11:
        return TAS_DERZ
    q = (s * 13 + (xx // 12) * 7 + tohum) % 5
    c = [S_[2], S_[2], S_[1], S_[2], S_[1]][q]
    return S_[3] if k % 6 == 4 and c == S_[2] else c


def duvar(t, x, taban, ust, w, r, tur, tohum=0):
    """Cephe yüzeyi. `ust(i)`: i. sütunun yüksekliği; `tur`: siva, tugla, ahsap, boya, tas."""
    hh = int(max(ust(i) for i in range(int(w)))) + 2
    n = gurultu(int(w), hh, 17, r)
    n2 = gurultu(int(w), hh, 8, r)
    for i in range(int(w)):
        b = int(ust(i))
        for k in range(b):
            y = taban - 1 - k
            if tur == 'tugla':
                c = tugla_rengi(i, k, r, tohum)
            elif tur == 'tas':
                c = tas_rengi(i, k, tohum)
            elif tur == 'ahsap':
                q = k % 6
                c = SV[0] if q == 0 else ton(SV[1:4], 0.65 - 0.1 * q + (n[k, i // 2] - 0.5) * 0.7 - 0.25 * i / w, x + i, y)
                if n2[k, i // 3] > 0.74:
                    c = G[2] if q else G[1]
            else:
                pal = SV if tur == 'siva' else BY
                c = ton(pal, 0.78 - 0.22 * i / w + (n[k, i] - 0.5) * 0.34 - (0.2 if k < 9 else 0), x + i, y)
                if n2[k, i] * 0.6 + n[k, i] * 0.4 > 0.63:                 # sıva dökülmüş, tuğla görünür
                    c = tugla_rengi(i, k, r, tohum)
            t.nokta(x + i, y, c)


def pencere(t, x, y, w, h, r, tur, cerceve=None):
    """`tur`: kirik, tahta, perde, bos."""
    ce = cerceve or SV
    t.kutu(x - 2, y - 2, w + 4, h + 4, ce[1])
    t.kutu(x - 2, y - 2, w + 4, 1, ce[3])
    t.kutu(x, y, w, h, GO[1])
    t.kutu(x, y, w, 2, GO[0])
    if tur == 'kirik':
        for yy in range(h):
            for xx in range(w):
                if xx + (h - yy) * 0.9 < w * 0.62 + (yy * 7 + xx * 3) % 4:
                    t.nokta(x + xx, y + yy, BY[1] if (xx - yy) % 7 > 1 else BY[3])
        t.kutu(x + w // 2, y, 1, h, ce[2])
        t.kutu(x, y + h // 2, w, 1, ce[2])
    elif tur == 'perde':
        for xx in range(w):
            u = int(h * (0.9 if xx < w * 0.42 else (0.35 if xx > w * 0.7 else 0.12)))
            for yy in range(u):
                t.nokta(x + xx, y + yy, KM[2 if xx % 4 < 2 else 1])
        t.kutu(x + w // 2, y, 1, h, ce[2])
    elif tur == 'tahta':
        for k in range(1, h, 5):
            t.cizgi(x - 2, y + k + r.randint(-1, 1), x + w + 1, y + k + r.randint(-1, 1), G[3], 3)
            t.cizgi(x - 2, y + k + 2, x + w + 1, y + k + 2, G[1])
    t.kutu(x - 3, y + h + 1, w + 6, 2, ce[3])
    t.kutu(x - 3, y + h + 3, w + 6, 1, ce[0])


def kapi(t, x, taban, w, h, tur, renk=None):
    renk = renk or BY
    t.kutu(x - 2, taban - h - 2, w + 4, h + 2, SV[1])
    t.kutu(x - 2, taban - h - 2, w + 4, 1, SV[3])
    t.kutu(x, taban - h, w, h, GO[0])
    if tur != 'acik':
        for xx in range(w):
            for yy in range(h):
                c = renk[2] if xx < w * 0.6 else renk[1]
                if xx in (0, w - 1) or yy in (0, h // 2, h - 1):
                    c = renk[1] if xx else renk[3]
                elif 2 < xx < w - 3 and 3 < yy < h // 2 - 2:
                    c = renk[0]
                t.nokta(x + xx, taban - h + yy, c)
        t.kutu(x + w - 4, taban - h // 2 - 1, 2, 2, L[1])
    else:
        for xx in range(w // 3):
            for yy in range(xx // 2, h):
                t.nokta(x + xx, taban - h + yy, renk[2 if xx % 3 else 1])
    t.kutu(x - 4, taban - 3, w + 8, 3, S_[2])
    t.kutu(x - 4, taban - 3, w + 8, 1, S_[3])


def cati(t, x0, x1, y, h, r, renk=None, delik=0.0, sacak=4):
    """Yandan görünen kırma çatı: alaca kiremit sıraları, çökmüş yerinde mertek."""
    renk = renk or P
    n = gurultu(int(x1 - x0) + sacak * 2 + 2, h + 2, 11, r)
    for k in range(h):
        f = k / h
        a, b = x0 - sacak + f * h * 0.62, x1 + sacak - f * h * 0.62
        for x in range(int(a), int(b)):
            yy = y - k
            i = x - x0 + sacak
            if delik and n[k, i] > 1 - delik and 2 < k < h - 2:
                t.nokta(x, yy, G[2] if i % 9 < 2 else GO[0])
                continue
            c = renk[2] if n[k, i] > 0.42 else renk[1]
            if (k + (i // 5) % 2) % 4 == 0:
                c = renk[1] if c == renk[2] else renk[0]
            elif i % 5 == 0:
                c = renk[1]
            if k == h - 1:
                c = renk[3]
            if n[k, i] < 0.2:
                c = O[2] if k % 3 else O[1]                                # yosun
            t.nokta(x, yy, c)
    t.kutu(x0 - sacak, y + 1, x1 - x0 + sacak * 2, 2, G[1])
    t.kutu(x0 - sacak, y + 1, x1 - x0 + sacak * 2, 1, G[3])


def ucgen(t, x0, x1, y, h, r, tur='ahsap', renk=None):
    """Sokağa bakan üçgen alınlık ve eğimli saçak."""
    renk = renk or P
    m = (x0 + x1) / 2
    for x in range(int(x0) - 4, int(x1) + 5):
        b = h * (1 - abs(x - m) / ((x1 - x0) / 2 + 5))
        for k in range(int(b) + 1):
            if x0 <= x < x1:
                q = k % 6
                t.nokta(x, y - k, SV[0] if q == 0 and tur == 'ahsap' else ton(SV[1:4], 0.55 - 0.3 * (x - x0) / (x1 - x0), x, y - k))
        for q in range(5):
            t.nokta(x, y - b - q + 1, renk[3 if q == 4 else (2 if q == 3 else 1)] if q > 1 else G[1])


def sarmasik(t, x, taban, w, h, r, renk=None, yogun=1.0):
    """Köşeden tırmanan sarmaşık: dipte geniş, yukarı incelen kollar."""
    renk = renk or IVY
    for _ in range(max(2, int(w / 9 * yogun))):
        px, py = x + r.uniform(0, w), float(taban)
        a = r.uniform(-0.35, 0.35)
        for k in range(int(h * r.uniform(0.45, 1.0) / 4)):
            a = a * 0.9 + r.uniform(-0.3, 0.3)
            px += math.sin(a) * 4
            py -= 4
            f = 1 - (taban - py) / h
            if t.dolu(px, py):
                kume(t, px, py, 2.5 + 5 * f * r.uniform(0.6, 1.1), 2.5 + 3.5 * f, renk, r)


def direk(t, x, taban, boy, egim, r, kollar=2, kal=4):
    """Ahşap telefon direği; tel bağlanacak noktaları döndürür."""
    for i in range(boy):
        for j in range(kal):
            t.nokta(x + i * egim + j, taban - i, G[[3, 2, 1, 0][j * 4 // kal]] if r.random() > 0.05 else G[1])
    uc = []
    for q in range(kollar):
        i = boy - 7 - q * 13
        cx, cy = x + i * egim + kal / 2, taban - i
        u = 17 - q * 3
        t.cizgi(cx - u, cy + u * egim * 1.0, cx + u, cy - u * egim * 1.0, G[1], 3)
        t.cizgi(cx - u, cy + u * egim * 1.0, cx + u, cy - u * egim * 1.0, G[3], 1)
        for d in (-u + 1, -u // 2, u // 2, u - 2):
            t.kutu(cx + d, cy - d * egim - 3, 2, 3, S_[3])
        uc += [(cx - u + 1, cy + u * egim - 3), (cx + u - 2, cy - u * egim - 3)]
    return uc


def tel(t, a, b, sark, c):
    n = int(abs(b[0] - a[0]))
    for i in range(n + 1):
        f = i / max(1, n)
        t.nokta(round(a[0] + (b[0] - a[0]) * f), round(a[1] + (b[1] - a[1]) * f + 4 * sark * f * (1 - f)), c)


def dip(t, r, adim=6, boy=(4, 9), renk=None):
    for x in range(3, t.w - 2, adim):
        ot(t, x, t.h - 1, r.uniform(*boy), renk or O[1:5], r, 3, 3)


def tekerlek(t, cx, taban, rr, jant=True, lastik=True):
    for yy in range(-rr - 1, rr + 2):
        for xx in range(-rr - 1, rr + 2):
            d = math.hypot(xx, yy)
            if d > rr + 0.4 or yy > rr:
                continue
            if d > rr * 0.58:
                if not lastik:
                    continue
                c = GO[0] if d > rr - 0.8 else (S_[0] if xx + yy < -rr * 0.4 else GO[1])
            elif jant:
                c = M[3] if xx + yy < -rr * 0.2 else M[2]
                if d < rr * 0.24:
                    c = M[0]
            else:
                c = GO[0]
            t.nokta(cx + xx, taban - rr + yy, c)


def yaslandir(t, r, esik=0.62, renk=None, atla=()):
    """Boyalı sacın üstüne aşağı süzülen pas; `atla` renkleri (cam, lastik) korunur."""
    renk = renk or P
    n = gurultu(t.w, t.h, 9, r)
    n2 = gurultu(t.w, t.h // 4 + 2, 3, r)
    for y in range(t.h):
        for x in range(t.w):
            if t.a[y, x, 3] and tuple(int(v) for v in t.a[y, x, :3]) not in atla:
                v = n[y, x] * 0.6 + n2[y // 4, x] * 0.4 + (BAYER[y % 4, x % 4] - 0.5) * 0.12
                if v > esik:
                    t.nokta(x, y, renk[1 if v < esik + 0.06 else (2 if v < esik + 0.16 else 3)])


def kirik_ust(w, r, en_az, en_cok):
    """Kırılıp kopmuş üst kenar: sütun başına yükseklik (basamaklı, taraksız)."""
    n = gurultu(w, 2, 6, r)[0]
    return [int(en_az + (en_cok - en_az) * (n[(x // 2) * 2 % w] * 0.7 + 0.3 * x / w)) for x in range(w)]


# --- Arka plan katmanları ---
def uzak():
    """Sisli sırtlar; öndekinin yamacında küçük çatılar, su kulesi ve ağaç kümeleri."""
    r = random.Random(411)
    h = 170
    t = Tuval(W, h, True)
    y1 = sirt_cizgisi(W, 66, 26, r, [(1, 0.6), (2, 0.5), (3, 0.35), (7, 0.08), (13, 0.04)])
    y2 = sirt_cizgisi(W, 112, 12, r, [(2, 0.6), (3, 0.5), (5, 0.3)])
    for x in range(W):
        for y in range(int(y1[x]), h):
            t.nokta(x, y, S_[3] if y - y1[x] > 10 + 26 * BAYER[y % 4, x % 4] else S_[2])
    c = S_[1]
    x = 10
    while x < W - 20:                                                      # uzaktaki mahalle: siluet
        z = r.random()
        by = int(y2[x]) + 6
        if z < 0.62:
            w_, b = r.randint(14, 26), r.randint(12, 24)
            t.kutu(x, by - b, w_, b + 6, c)
            for k in range(7):
                t.kutu(x - 2 + k * 1.6, by - b - k, w_ + 4 - k * 3.2, 1, c)
            if r.random() < 0.5:
                t.kutu(x + w_ * 0.7, by - b - 11, 3, 8, c)
            for q in range(3, w_ - 4, 6):
                t.kutu(x + q, by - b + 5, 2, 3, S_[2])
            x += w_ + r.randint(1, 12)
        else:
            kume(t, x + 8, by - 8, 11, 11, [c, c, O[1]], r)
            x += r.randint(12, 26)
    by = int(y2[705]) + 6                                                  # su kulesi
    for q in (-9, -3, 3, 9):
        t.cizgi(705 + q, by, 705 + q * 0.8, by - 46, c)
    t.kutu(693, by - 66, 25, 20, c)
    for k in range(8):
        t.kutu(693 + k * 1.5, by - 67 - k, 25 - k * 3, 1, c)
    for x in range(W):
        for y in range(int(y2[x]), h):
            t.nokta(x, y, S_[2] if y - y2[x] > 8 + 30 * BAYER[y % 4, x % 4] else O[1])
    return t


def kasaba_uzak():
    """Orta uzak: arka sokak; kırık çatılar, bacalar, aradan taşan ağaçlar, direkler."""
    r = random.Random(423)
    h = 170
    t = Tuval(W, h, True)
    taban = 146
    uclar = []
    x = 4
    while x < W - 30:
        w_ = r.randint(38, 66)
        b = r.randint(34, 66)
        if r.random() < 0.3:                                               # arada ağaç
            boy = r.randint(60, 92)
            agac(t, x + 14, taban + 4, boy, 4, r, r.choice((K[0:4], A_[0:4], O[0:4])), 0.9)
            x += r.randint(20, 34)
            continue
        tur = r.choice(('siva', 'siva', 'tugla', 'ahsap', 'boya'))
        cokuk = r.random() < 0.34
        f = (lambda i, b=b, w_=w_: b - max(0, (i - w_ * 0.45)) * 0.9 - (i * 7 % 5)) if cokuk else (lambda i, b=b: b)
        duvar(t, x, taban + 6, f, w_, r, tur, r.randrange(99))
        if not cokuk:
            if r.random() < 0.55:
                cati(t, x, x + w_, taban + 6 - b, r.randint(12, 19), r, delik=0.25)
            else:
                ucgen(t, x, x + w_, taban + 6 - b, r.randint(14, 20), r)
            if r.random() < 0.7:
                q = x + w_ * r.uniform(0.2, 0.75)
                t.kutu(q, taban - b - 20, 7, 18, P[1])
                t.kutu(q, taban - b - 20, 2, 18, P[2])
                t.kutu(q - 1, taban - b - 21, 9, 2, S_[2])
        for yy in range(int(taban + 14 - b), taban - 14, 22):
            for xx in range(x + 7, x + (int(w_ * 0.5) if cokuk else w_ - 12), 15):
                t.kutu(xx - 1, yy - 1, 9, 12, SV[1])
                t.kutu(xx, yy, 7, 10, GO[1])
                if r.random() < 0.35:
                    t.cizgi(xx - 1, yy + 3, xx + 7, yy + 5, G[3], 2)
        sarmasik(t, x, taban + 4, w_ * 0.5, b, r, IVY if r.random() < 0.6 else YESIL)
        x += w_ + r.choice((0, 3, 12, 20))
    for px, b, e in ((132, 104, 0.02), (476, 98, -0.03), (820, 108, 0.025)):
        uclar.append(direk(t, px, taban + 6, b, e, r, 1, 3))
    for i in range(3):
        a, b = uclar[i][1], uclar[(i + 1) % 3][0]
        tel(t, a, (b[0] + (W if i == 2 else 0), b[1]), 15, G[1])
        tel(t, (a[0] - 6, a[1] + 1), (b[0] + (W if i == 2 else 0) + 5, b[1] + 1), 19, G[1])
    for x in range(0, W, 8):                                               # dip çalılığı
        kume(t, x, taban + r.uniform(2, 8), 9, r.uniform(5, 10), r.choice(([O[0], O[1], O[2]], [O[0], O[1], O[2], O[3]], K[0:3])), r)
    for x in range(W):
        for y in range(taban + 6, h):
            t.nokta(x, y, O[1] if (y - taban - 6) > 8 * BAYER[y % 4, x % 4] else O[2])
    return t


def kasaba_orta():
    """Orta: sokağın öbür yakası. Sarmaşık bürümüş cepheler, çökük köşe, aralarında bahçe ağaçları."""
    r = random.Random(437)
    h = 230
    t = Tuval(W, h, True)
    tb = h - 22
    agac(t, 172, tb + 2, 148, 7, r, K[:5], 0.75)
    agac(t, 512, tb + 2, 162, 8, r, A_[:5], 0.72)
    agac(t, 548, tb + 2, 104, 5, r, K[:5], 0.7)
    agac(t, 818, tb + 2, 136, 6, r, None, 0)
    agac(t, 986, tb + 2, 150, 7, r, K[:5], 0.7)
    # 1: iki katlı sıvalı ev, kırma çatı
    duvar(t, 24, tb, lambda i: 92, 104, r, 'siva', 3)
    cati(t, 24, 128, tb - 93, 26, r, delik=0.3, sacak=5)
    t.kutu(98, tb - 134, 10, 26, P[1]); t.kutu(98, tb - 134, 3, 26, P[2]); t.kutu(96, tb - 136, 14, 3, S_[2])
    for x, tur in ((36, 'perde'), (69, 'kirik'), (102, 'tahta')):
        pencere(t, x, tb - 80, 15, 21, r, tur)
    pencere(t, 36, tb - 38, 16, 21, r, 'tahta')
    pencere(t, 101, tb - 38, 16, 21, r, 'kirik')
    kapi(t, 68, tb, 17, 34, 'kapali')
    sarmasik(t, 24, tb, 38, 104, r)
    # 2: tuğla dükkân, düz çatı, asılı tabela iskeleti
    duvar(t, 226, tb, lambda i: 74 + (4 if i < 8 or i > 80 else 0), 88, r, 'tugla', 5)
    t.kutu(223, tb - 76, 94, 4, SV[2]); t.kutu(223, tb - 76, 94, 1, SV[4]); t.kutu(223, tb - 72, 94, 1, SV[0])
    pencere(t, 236, tb - 62, 14, 14, r, 'kirik'); pencere(t, 263, tb - 62, 14, 14, r, 'bos'); pencere(t, 290, tb - 62, 14, 14, r, 'tahta')
    t.kutu(232, tb - 36, 50, 30, SV[1]); t.kutu(234, tb - 34, 46, 26, GO[1])
    for x in range(234, 280):
        for y in range(26):
            if (x * 3 + y * 5) % 41 < 9 and x < 262 - y * 0.6:
                t.nokta(x, tb - 34 + y, BY[2])
    t.kutu(256, tb - 34, 2, 26, SV[1])
    kapi(t, 290, tb, 15, 33, 'acik')
    for x in range(230, 312):                                              # solgun tente, yarısı çökük
        d = 0 if x < 284 else (x - 284) * 0.3
        for q in range(9 - (x * 7 % 13 == 0) * 4):
            t.nokta(x, tb - 47 + q + d, (KM[2] if q < 7 else KM[1]) if (x // 7) % 2 else (K[2] if q < 7 else K[1]))
    sarmasik(t, 286, tb, 28, 90, r, YESIL)
    # 3: yarısı çökmüş üç katlı tuğla/sıva bina
    ust3 = lambda i: 118 if i < 40 else 118 - (i - 40) * 1.7 + 5 * math.sin(i * 0.9) + (i * 11 % 7)
    duvar(t, 376, tb, ust3, 92, r, 'siva', 8)
    for x, y, tur in ((386, 106, 'bos'), (386, 70, 'kirik'), (386, 36, 'tahta'), (414, 106, 'bos'), (414, 70, 'bos'), (414, 36, 'kirik')):
        pencere(t, x, tb - y, 13, 19, r, tur)
    for k in range(4):                                                     # açılan kat döşemeleri
        t.cizgi(424 + k * 7, tb - 84 + k * 10, 452 + k * 3, tb - 82 + k * 10, G[2 - k % 2], 2)
    for x in range(436, 486, 7):
        tas(t, x, tb + 2, r.randint(9, 17), r.randint(5, 13), r)
    sarmasik(t, 376, tb, 60, 122, r)
    # 4: ahşap ev, sokağa üçgen alınlık, veranda
    duvar(t, 620, tb, lambda i: 66, 92, r, 'ahsap', 2)
    ucgen(t, 620, 712, tb - 66, 40, r)
    pencere(t, 657, tb - 92, 15, 16, r, 'bos')
    pencere(t, 632, tb - 50, 16, 22, r, 'perde'); pencere(t, 685, tb - 50, 16, 22, r, 'tahta')
    kapi(t, 658, tb, 16, 34, 'kapali', [K[0], K[0], K[1], K[2], K[3]])
    for x in (614, 640, 690, 714):
        t.kutu(x, tb - 40, 3, 40, SV[3]); t.kutu(x + 2, tb - 40, 1, 40, SV[1])
    for x in range(608, 724):
        for q in range(5):
            t.nokta(x, tb - 45 + q + (x - 690) * 0.12 * (x > 690), P[3 if q == 0 else (2 if q < 3 else 1)])
    sarmasik(t, 690, tb, 30, 76, r)
    # 5: alçak depo ve su deposu
    duvar(t, 868, tb, lambda i: 58 + (i // 21 % 2) * 0, 84, r, 'boya', 4)
    cati(t, 868, 952, tb - 58, 12, r, [M[0], M[1], M[2], M[3], M[4]], 0.2, 4)
    t.kutu(884, tb - 42, 36, 42, GO[1])
    for y in range(0, 28, 3):                                              # yarı inik kepenk
        t.kutu(884, tb - 42 + y, 36, 2, M[2 if y % 6 else 3])
    pencere(t, 932, tb - 40, 11, 13, r, 'kirik')
    sarmasik(t, 868, tb, 18, 70, r, YESIL)
    # bahçe duvarı ve dip çalılığı
    for a, b in ((128, 226), (314, 376), (484, 620), (712, 868), (952, 1048)):
        n = gurultu(b - a, 2, 12, r)[0]
        duvar(t, a, tb, lambda i, n=n: 15 + 7 * (n[i] > 0.45) + 3 * (n[i] > 0.7), b - a, r, 'tugla', a)
    for x in range(0, W, 8):
        z = r.random()
        pal = O[0:4] if z < 0.58 else (K[0:4] if z < 0.8 else A_[0:4])
        kume(t, x, tb + r.uniform(2, 8), 9, r.uniform(4, 9), pal, r)
    for x in range(W):
        for y in range(tb + 6, h):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
    return t


def kasaba_yakin():
    """Oyun düzleminin hemen arkası: eğik telefon direkleri, sarkan teller, yıkık bahçe çiti, tek ağaç; araları açık."""
    r = random.Random(452)
    h = 250
    t = Tuval(W, h, True)
    tb = h - 10
    a1 = direk(t, 96, tb, 188, 0.05, r, 2, 5)
    a2 = direk(t, 470, tb, 196, -0.035, r, 2, 5)
    a3 = direk(t, 806, tb, 176, 0.09, r, 2, 5)
    for a, b, k in ((a1, a2, 0), (a2, a3, 0), (a3, a1, W)):
        tel(t, a[1], (b[0][0] + k, b[0][1]), 20, G[0])
        tel(t, a[0], (b[1][0] + k, b[1][1]), 25, G[0])
    tel(t, a1[3], a2[2], 34, G[0])
    onceki = a3[3]                                                         # kopuk tel otların arasına iner
    for k in range(1, 16):
        f = k / 15
        yeni = (a3[3][0] + 34 * f ** 0.6, a3[3][1] + (tb - a3[3][1]) * f)
        t.cizgi(*onceki, *yeni, G[0])
        onceki = yeni
    agac(t, 246, tb, 170, 9, r, K[:5], 0.72)
    agac(t, 640, tb, 128, 6, r, A_[:5], 0.68)
    # bahçe çiti (beyazı solmuş sivri tahta) ve alçak duvar
    for bas, son in ((282, 384), (672, 744)):
        x = bas
        while x < son:
            if r.random() < 0.16:
                x += 7
                continue
            b, e = r.randint(22, 27), r.choice((0, 0, 0, 0.1, -0.14))
            for i in range(b):
                for j in range(4):
                    if i > b - 3 and j in (0, 3):
                        continue
                    t.nokta(x + j + i * e, tb - i, KM[3 if j == 0 else (2 if j < 3 else 1)] if r.random() > 0.12 else G[2])
            x += 7
        for q in (18, 8):
            t.cizgi(bas - 2, tb - q, son, tb - q + r.randint(-1, 1), KM[1], 2)
    n = gurultu(120, 2, 14, r)[0]
    duvar(t, 880, tb, lambda i: 14 + 14 * n[i], 118, r, 'tugla', 6)
    sarmasik(t, 884, tb, 60, 30, r)
    for x, w_, hh, pal in ((30, 60, 20, O[:5]), (140, 66, 22, K[:5]), (330, 50, 16, O[:5]), (420, 70, 20, A_[:4]), (540, 80, 24, O[:5]),
                           (610, 50, 18, K[:5]), (760, 70, 22, O[:5]), (860, 48, 18, A_[:4]), (990, 60, 20, O[:5])):
        cali(t, x, tb + 2, w_, hh, pal, r)
    for x in range(0, W, 3):
        if r.random() < 0.8:
            ot(t, x, tb + 3, r.uniform(5, 13), [O[0], O[1], O[1], O[2], O[3]], r, 4, 4)
    for x in range(W):
        for y in range(tb + 1, h):
            t.nokta(x, y, O[0])
    return t


# --- Zemin ---
def zemin():
    """Dünyanın ortak toprağı; üstünde çatlamış ince asfalt, yer yer çökük, kenarında bordür taşı ve ot."""
    t = baslangic.zemin()
    r = random.Random(471)
    AS = [S_[0], S_[1], rgb('#574d46'), S_[2], rgb('#776b60')]
    yuz = [int((t.a[:, x, 3] > 0).argmax()) for x in range(W)]
    n = gurultu(W, 24, 13, r, True)
    n1 = gurultu(W, 24, 4, r, True)
    kal = gurultu(W, 2, 46, r, True)[0]
    for x in range(W):
        d = 11 + (n[3, x] - 0.5) * 5 if kal[x] > 0.27 else max(0, 11 - (0.27 - kal[x]) * 160)
        for k in range(int(d)):
            y = yuz[x] + k
            v = 0.62 - 0.36 * k / 11 + (n[k, x] - 0.5) * 0.5 + (n1[k, x] - 0.5) * 0.25
            c = ton(AS, v, x, y)
            if k == 0:
                c = AS[4] if n[1, x] > 0.4 else AS[3]
            if k >= d - 2:
                c = AS[0]
            t.nokta(x, y, c)
    for _ in range(30):                                                    # çatlak: yüzeyden aşağı, dallı
        x = r.randrange(W)
        for k in range(r.randint(6, 13)):
            t.nokta(x, yuz[x % W] + k, T[1])
            x += r.choice((-1, -1, 0, 1, 1))
    x = 0
    while x < W:                                                           # solmuş yol çizgisi
        if kal[x % W] > 0.34 and r.random() < 0.7:
            for i in range(26):
                if n1[5, (x + i) % W] > 0.36 and kal[(x + i) % W] > 0.3:
                    t.nokta(x + i, yuz[(x + i) % W] + 5, SV[2])
                    t.nokta(x + i, yuz[(x + i) % W] + 6, SV[1])
        x += r.randint(58, 92)
    for _ in range(120):
        x, y = r.randrange(W), int(abs(r.gauss(0, 5))) + 2
        t.nokta(x, yuz[x] + y, r.choice((K[2], K[3], A_[2], A_[3])))
        if r.random() < 0.5:
            t.nokta(x + 1, yuz[x] + y, r.choice((K[1], A_[1])))
    return t


def zemin_ot():
    """Asfaltın çatlağından çıkan seyrek ot ve yaprak."""
    r = random.Random(472)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 44, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.5) * 0.9:
            ot(t, x, 11, r.uniform(3, 8), [O[1], O[2], O[2], O[3], O[4]], r, 3, 2)
    for _ in range(22):
        x = r.randrange(W)
        kume(t, x, 11, r.uniform(3, 8), 1.8, K[1:5] if r.random() < 0.7 else A_[1:4], r)
    for _ in range(12):                                                    # asfalt kırığı
        x = r.randrange(W)
        t.kutu(x, 10, r.randint(2, 5), 2, S_[1])
        t.kutu(x, 10, 2, 1, S_[2])
    return t


def on_plan():
    """Koyu ön plan: ot kümeleri, bir yanda ezik yol korkuluğu."""
    r = random.Random(481)
    h = 128
    t = Tuval(W, h, True)
    g = GO
    y0 = sirt_cizgisi(W, 93, 5, r, [(1, 0.7), (3, 0.5), (5, 0.3)])
    kumeler = ((330, 74), (850, 52))
    for x, u in kumeler:
        for i in range(-u - 26, u + 27):
            f = max(0.0, 1 - (abs(i) / (u + 26)) ** 2)
            y0[(x + i) % W] -= 20 * f ** 1.3
    for i in range(-80, 71):                                               # ezik korkuluk
        ege = 9 * math.exp(-((i - 22) / 17) ** 2)
        yb = y0[330] - 12 + i * 0.05 + ege
        for q in range(9):
            t.nokta(330 + i, yb + q, g[2] if q in (0, 5) else (g[0] if q in (4, 8) else g[1]))
    for i in (-70, -24, 60):
        t.kutu(330 + i, y0[330] - 11 + i * 0.05, 5, 40, g[1])
        t.kutu(330 + i, y0[330] - 11 + i * 0.05, 1, 40, g[2])
    for x in range(W):
        for y in range(int(y0[x]), h):
            t.nokta(x, y, g[1] if y - y0[x] < 3 + 6 * BAYER[y % 4, x % 4] else g[0])
    for x in range(0, W, 2):
        k = 0.5 + 0.5 * math.sin(math.tau * 2 * x / W + 0.4) * math.sin(math.tau * 5 * x / W)
        ot(t, x, int(y0[x]) + 2, r.uniform(4, 9) + 11 * max(0, k - 0.55), [g[0], g[1], g[1], g[2]], r, 3, 3)
    for x, u in kumeler:
        for i in range(-u, u + 1, 3):
            f = 1 - (abs(i) / (u + 1)) ** 2
            ot(t, x + i, int(y0[(x + i) % W]) + 2, 6 + 13 * f * r.uniform(0.5, 1.0), [g[0], g[1], g[1], g[2]], r, 2, 3)
    return t


def gecis():
    """Başlangıç korusunun içinden çıkan ilk ev: sınırda ağaçlar yıkık duvara ve sarmaşığa karışır."""
    t = baslangic.gecis()
    r = random.Random(491)
    tb = t.h - 3
    ust = lambda i: (76 if i < 50 else 76 - (i - 50) * 1.15 + 4 * math.sin(i * 0.8) + (i * 11 % 6)) - max(0, 9 - i) * 2
    duvar(t, 238, tb, ust, 96, r, 'siva', 12)
    for x, tur in ((248, 'kirik'), (272, 'bos')):
        pencere(t, x, tb - 62, 13, 18, r, tur)
        pencere(t, x, tb - 30, 13, 18, r, 'tahta')
    for x in range(300, 344, 7):
        tas(t, x, tb + 1, r.randint(8, 16), r.randint(4, 11), r)
    sarmasik(t, 238, tb, 74, 84, r, None, 1.3)
    for x, w_, hh, pal in ((228, 44, 24, O[:5]), (300, 50, 18, K[:5]), (346, 40, 20, O[:5])):
        cali(t, x, tb + 1, w_, hh, pal, r)
    for x in range(222, 366, 4):
        ot(t, x, tb, r.uniform(5, 12), O[0:4], r, 4, 4)
    return t


# --- Oyun düzlemi süsleri (cepheler, sokak eşyası) ---
def cephe(w, h, f, tohum):
    """Cephe süsü bir ton solar: önündeki sandık, kaynak ve kişi ondan seçilir."""
    t = tek(w, h, f, tohum)
    m = t.a[..., 3] > 0
    t.a[m, :3] = (t.a[m, :3] * 0.83 + [int(c * 0.17) for c in rgb('#a48d6e')]).astype('uint8')
    return t


def sus_market(t, r):
    """Mahalle marketi: kırık vitrin, yırtık çizgili tente, solmuş tabela (yazısız: file simgesi)."""
    w, tb = t.w, t.h - 1
    duvar(t, 6, t.h, lambda i: 86, w - 12, r, 'siva', 21)
    t.kutu(3, tb - 88, w - 6, 4, SV[2]); t.kutu(3, tb - 88, w - 6, 1, SV[4]); t.kutu(3, tb - 84, w - 6, 1, SV[0])
    for a, b in ((3, 9), (w - 9, w - 3)):
        t.kutu(a, tb - 93, b - a, 6, SV[2]); t.kutu(a, tb - 93, b - a, 1, SV[4])
    t.kutu(20, tb - 79, w - 40, 17, BY[1]); t.kutu(20, tb - 79, w - 40, 1, BY[3]); t.kutu(20, tb - 63, w - 40, 1, BY[0])
    cx = w // 2                                                            # file simgesi
    t.cizgi(cx - 8, tb - 74, cx + 8, tb - 74, SV[3], 2)
    t.cizgi(cx - 7, tb - 73, cx - 4, tb - 66, SV[3]); t.cizgi(cx + 7, tb - 73, cx + 4, tb - 66, SV[3])
    t.cizgi(cx - 4, tb - 66, cx + 4, tb - 66, SV[3])
    for q in (-3, 0, 3):
        t.cizgi(cx + q, tb - 72, cx + q, tb - 67, SV[2])
    for a, u in ((28, 14), (w - 46, 18)):                                  # kalkmış boya
        t.cizgi(a, tb - 71, a + u, tb - 71, BY[2], 3)
    # vitrinler
    for x0, u in ((14, 52), (w - 54, 40)):
        t.kutu(x0 - 2, tb - 44, u + 4, 34, BY[1]); t.kutu(x0, tb - 42, u, 30, GO[0])
        for xx in range(u):
            for yy in range(30):
                if yy > 24:
                    t.nokta(x0 + xx, tb - 42 + yy, G[1] if yy == 25 else GO[1])
                if (xx < 13 - yy * 0.4) or (xx > u - 9 and yy > 12 + (u - xx)):
                    t.nokta(x0 + xx, tb - 42 + yy, BY[2] if (xx + yy) % 9 < 2 else BY[1])
        for q in range(4, u - 4, 9):                                       # boş raflar
            t.kutu(x0 + q, tb - 27, 7, 1, G[1])
        t.kutu(x0 - 3, tb - 11, u + 6, 2, BY[3])
        t.kutu(x0 - 2, tb - 9, u + 4, 8, BY[1])
    kapi(t, 78, t.h, 20, 42, 'acik')
    # tente
    for x in range(8, w - 8):
        cok = max(0, x - 118) * 0.42
        u = 15 - (x * 13 % 17 < 3) * 5 - (5 if 60 < x < 70 else 0)
        for q in range(u):
            c = (KM[3] if q < 3 else KM[2]) if (x // 9) % 2 else (K[3] if q < 3 else K[2])
            if q > u - 3:
                c = KM[1] if (x // 9) % 2 else K[1]
            if (x * 5 + q * 3) % 53 == 0:
                c = GO[1]
            t.nokta(x, tb - 60 + q + cok * (0.4 + 0.6 * q / 15), c)
    sarmasik(t, 6, tb, 24, 92, r)
    sarmasik(t, w - 26, tb, 18, 70, r, YESIL)
    dip(t, r, 9, (3, 7))


def sus_eczane(t, r):
    """Eczane: iki katlı, yeşil artı tabelası, yarı inik kepenk, üstte perdeli pencere."""
    w, tb = t.w, t.h - 1
    ust = lambda i: 104 if i < 84 else 104 - (i - 84) * 1.2 + (i * 7 % 6)
    duvar(t, 8, t.h, ust, w - 18, r, 'tugla', 31)
    t.kutu(5, tb - 106, 90, 4, SV[2]); t.kutu(5, tb - 106, 90, 1, SV[4]); t.kutu(5, tb - 102, 90, 1, SV[0])
    pencere(t, 20, tb - 92, 17, 24, r, 'perde'); pencere(t, 55, tb - 92, 17, 24, r, 'kirik')
    t.kutu(8, tb - 58, w - 18, 14, SV[2]); t.kutu(8, tb - 58, w - 18, 1, SV[4]); t.kutu(8, tb - 45, w - 18, 1, SV[0])
    Y = [rgb('#2f4a37'), rgb('#4b7a55'), rgb('#7ea67a')]
    t.kutu(38, tb - 58, 28, 14, Y[0])
    t.kutu(49, tb - 56, 6, 10, Y[2]); t.kutu(45, tb - 53, 14, 4, Y[2])
    # yandan çıkan tabela
    t.cizgi(w - 18, tb - 52, w - 4, tb - 52, M[1], 2)
    t.kutu(w - 14, tb - 50, 12, 12, Y[0]); t.kutu(w - 10, tb - 49, 4, 10, Y[2]); t.kutu(w - 13, tb - 46, 10, 4, Y[2])
    # vitrin ve kepenk
    t.kutu(14, tb - 42, 58, 32, BY[1]); t.kutu(16, tb - 40, 54, 28, GO[0])
    for y in range(0, 15, 3):
        e = y * 0.12
        t.cizgi(16, tb - 40 + y, 69, tb - 40 + y + e * 4, M[2], 2); t.cizgi(16, tb - 40 + y, 69, tb - 40 + y + e * 4, M[3])
    for x in (22, 34, 46, 57):                                             # rafta kalan şişeler
        t.kutu(x, tb - 18, 3, 5, [SV[3], Y[1], A_[2], SV[2]][x % 4])
    t.kutu(16, tb - 13, 54, 1, G[2])
    t.kutu(13, tb - 11, 60, 2, BY[3]); t.kutu(14, tb - 9, 58, 8, BY[1])
    kapi(t, 82, t.h, 17, 38, 'acik')
    for x in range(98, w - 4, 6):
        tas(t, x, t.h, r.randint(6, 12), r.randint(3, 8), r)
    sarmasik(t, 88, tb, 22, 84, r)
    sarmasik(t, 8, tb, 14, 60, r, YESIL)
    dip(t, r, 9, (3, 7))


def sus_ev(t, r):
    """Bahçeli ev: üçgen alınlık, direkli veranda, tahta çakılı pencere; bir ucu sarmaşıkla kapalı."""
    w, tb = t.w, t.h - 1
    x0, x1 = 12, w - 14
    duvar(t, x0, t.h, lambda i: 60, x1 - x0, r, 'ahsap', 41)
    ucgen(t, x0, x1, tb - 60, 40, r)
    pencere(t, w // 2 - 9, tb - 86, 15, 15, r, 'kirik')
    pencere(t, 24, tb - 46, 18, 23, r, 'tahta'); pencere(t, x1 - 32, tb - 46, 18, 23, r, 'perde')
    kapi(t, w // 2 - 9, t.h, 17, 36, 'acik', [K[0], K[0], K[1], K[2], K[3]])
    for x in (8, 48, 78, w - 12):
        t.kutu(x, tb - 50, 3, 50, SV[3]); t.kutu(x + 2, tb - 50, 1, 50, SV[0])
    for x in range(3, w - 4):                                              # sundurma çatısı: sağ ucu sarkık
        y = tb - 57 + max(0, x - 96) * 0.22
        for q in range(7):
            t.nokta(x, y + q, P[3] if q == 0 else (P[2] if (x // 6 + q // 3) % 2 else P[1]) if q < 5 else G[1])
    for x in range(10, 46, 5):                                             # korkuluk
        t.kutu(x, tb - 14, 2, 12, SV[2])
    t.kutu(8, tb - 16, 40, 2, SV[3])
    t.kutu(6, tb - 2, w - 14, 3, G[2]); t.kutu(6, tb - 2, w - 14, 1, G[3])
    sarmasik(t, w - 34, tb, 28, 92, r)
    dip(t, r, 7, (4, 10))


def sus_harabe(t, r):
    """Çökmüş apartman kalıntısı: sıvası dökük duvar, boş pencere, çıkan demir; ortadaki gri örgü gizli bodrum duvarına uyar."""
    w, tb = t.w, t.h - 1
    c = w / 2
    n = gurultu(w, 2, 9, r)[0]
    n2 = gurultu(w, t.h, 10, r)
    def ust(i):                                                            # solda iki kat ayakta, sağa doğru eğimle iner
        x = i + 4
        y = 78 if x < 52 else max(9, 78 - (x - 52) * 0.92)
        return max(4, y - (3 if n[(x // 3) * 3 % w] > 0.55 else 0) - 5 * n[x] - max(0, 12 - x) * 3)
    duvar(t, 4, t.h, ust, w - 8, r, 'siva', 2)
    for x in range(4, w - 4):
        for y in range(t.h):
            d = math.hypot((x - c) / 40, (tb - y - 18) / 40) + (n2[y, x] - 0.5) * 0.5
            if d < 0.95 and t.dolu(x, y):
                t.nokta(x, y, tas_rengi(x, tb - y, 2))
    pencere(t, 18, tb - 66, 14, 19, r, 'kirik')
    t.kutu(5, tb - 34, 46, 2, SV[0])                                       # kat izi
    for x, u, e in ((58, 11, 2), (70, 9, 4), (83, 10, 3), (97, 8, 5)):     # betondan çıkan demir
        y = tb - ust(x - 4)
        t.cizgi(x, y, x + e, y - u, P[2])
        t.cizgi(x + 1, y, x + e + 1, y - u, P[1])
    for x in list(range(8, 26, 7)) + list(range(w - 40, w - 5, 7)):
        tas(t, x, t.h, r.randint(8, 16), r.randint(4, 10), r)
    sarmasik(t, 6, tb, 24, 84, r)
    sarmasik(t, w - 34, tb, 20, 36, r, YESIL)
    dip(t, r, 7, (4, 10))


def sus_lamba(t, r):
    """Eğilmiş sokak lambası: camı kırık, dibinde sarmaşık."""
    tb = t.h - 1
    for k in range(82):
        x = 7 + k * 0.07
        for j, c in enumerate((M[3], M[2], M[1])):
            t.nokta(x + j, tb - k, c if r.random() > 0.12 else P[1])
    t.kutu(5, tb - 6, 8, 7, M[1]); t.kutu(5, tb - 6, 3, 7, M[2])
    for k in range(15):
        t.kutu(13 + k, tb - 82 - math.sin(k / 15 * 2.4) * 4, 1, 2, M[2])
    t.kutu(25, tb - 85, 10, 3, M[2]); t.kutu(25, tb - 85, 10, 1, M[4])
    t.kutu(27, tb - 82, 6, 2, GO[1])
    for k in range(7):
        kume(t, 8 + k * 0.4, tb - 4 - k * 5, 4.5 - k * 0.3, 3.5, IVY, r)
    dip(t, r, 6)


def sus_konteyner(t, r):
    """Devrilmemiş ama taşmış çöp konteyneri ve kara torbalar."""
    tb = t.h - 1
    for x in range(4, 44):
        for y in range(21):
            f = (x - 4) / 40
            if (y > 18 and (x < 6 or x > 41)):
                continue
            c = BY[2 if f < 0.3 else 1]
            if x % 8 == 4:
                c = BY[0]
            if y > 18:
                c = BY[3]
            if y in (9, 10) and x % 8 != 4:
                c = BY[1 if y == 9 else 3] if f < 0.7 else BY[1]
            t.nokta(x, tb - 3 - y, c)
    yaslandir(t, r, 0.6)
    t.cizgi(2, tb - 25, 22, tb - 33, BY[1], 3); t.cizgi(2, tb - 26, 22, tb - 34, BY[3])
    for x, y, u in ((31, 27, 7), (39, 25, 5), (52, 5, 7), (60, 4, 5)):
        for yy in range(-u, u):
            for xx in range(-u, u + 1):
                if math.hypot(xx, yy * 1.25) < u and tb - y + yy <= tb:
                    t.nokta(x + xx, tb - y + yy, GO[2] if xx + yy < -u * 0.5 else GO[1])
    for x in (9, 38):
        t.kutu(x, tb - 2, 4, 3, GO[0])
    dip(t, r, 7, (3, 8))


def sus_telefon(t, r):
    """Solmuş telefon kulübesi: camı kırık, ahizesi sarkık."""
    w, tb = t.w, t.h - 1
    t.kutu(3, tb - 55, w - 6, 56, BY[1])
    t.kutu(5, tb - 45, w - 10, 40, GO[1])
    t.kutu(1, tb - 58, w - 2, 6, BY[2]); t.kutu(1, tb - 58, w - 2, 1, BY[4]); t.kutu(1, tb - 53, w - 2, 1, BY[0])
    t.kutu(3, tb - 55, 1, 56, BY[3])
    for y in range(40):
        for x in range(w - 10):
            if x + y * 0.5 < 8:
                t.nokta(5 + x, tb - 45 + y, BY[2] if (x + y) % 6 < 2 else BY[1])
    t.kutu(13, tb - 38, 7, 11, M[2]); t.kutu(13, tb - 38, 7, 1, M[4])
    t.cizgi(15, tb - 27, 13, tb - 15, GO[0]); t.kutu(11, tb - 16, 3, 5, K[1])
    t.kutu(5, tb - 6, w - 10, 6, BY[2])
    yaslandir(t, r, 0.66, None, (GO[0], GO[1], K[1]))
    sarmasik(t, 2, tb, 8, 46, r)
    dip(t, r, 5)


def sus_ilan(t, r):
    """Belediye ilan panosu: üst üste yapıştırılmış, kenarı kalkmış kâğıtlar (yazısız)."""
    w, tb = t.w, t.h - 1
    for x in (5, w - 9):
        t.kutu(x, tb - 40, 4, 41, G[2]); t.kutu(x, tb - 40, 1, 41, G[3]); t.kutu(x + 3, tb - 40, 1, 41, G[0])
    t.kutu(2, tb - 42, w - 4, 26, G[1]); t.kutu(4, tb - 40, w - 8, 22, SV[1])
    t.kutu(0, tb - 45, w, 4, G[2]); t.kutu(0, tb - 45, w, 1, G[4])
    for x, y, a, b, c in ((6, 38, 11, 14, 4), (18, 36, 9, 12, 3), (29, 39, 10, 13, 4), (12, 26, 10, 7, 3), (26, 25, 12, 6, 4)):
        for yy in range(b):
            for xx in range(a):
                if xx > a - 3 and yy > b - 3 + (a - xx):
                    continue
                t.nokta(x + xx, tb - y + yy, SV[c] if yy % 3 or xx in (0, 1, a - 1) or yy < 2 else SV[c - 2])
    t.kutu(31, tb - 37, 6, 2, K[2])
    dip(t, r, 5, (4, 10))


def sus_barikat(t, r):
    """Karantinadan kalma beton engel: soluk kırmızı-krem çizgili tahta ve kopuk şerit."""
    w, tb = t.w, t.h - 1
    for y in range(22):
        g = 8 if y > 12 else (8 - (12 - y) * 0.45 if y > 5 else 3)
        a, b = 8 - (8 - g), w - 16 + (8 - g)
        for x in range(int(8 + g * 0.5 - 4), int(w - 8 - g * 0.5 + 4)):
            c = ton(S_[1:5], 0.75 - 0.35 * (22 - y) / 22 - 0.2 * x / w, x, y)
            if y == 21:
                c = S_[4]
            t.nokta(x, tb - y, c)
    for q in range(2):
        t.kutu(16 + q * 32, tb - 36, 3, 18, G[2]); t.kutu(16 + q * 32, tb - 36, 1, 18, G[3])
    for x in range(8, w - 7):
        for y in range(8):
            c = (K[2] if y else K[3]) if ((x + y) // 8) % 2 else (KM[3] if y < 6 else KM[2])
            t.nokta(x, tb - 36 + y + (x - 8) * 0.05, c)
    for k in range(18):
        t.nokta(w - 8 + k * 0.4, tb - 31 + k * 1.4, L[1] if k % 5 < 3 else GO[1])
        t.nokta(w - 7 + k * 0.4, tb - 31 + k * 1.4, L[1] if k % 5 < 3 else GO[1])
    kume(t, 11, tb - 3, 7, 4, YESIL, r)
    dip(t, r, 7, (3, 9))


def sus_saksi(t, r):
    """Belediye saksısı: çatlak beton, taşan ot ve kuru çiçek."""
    w, tb = t.w, t.h - 1
    cali(t, w / 2, tb - 9, w * 0.82, 13, YESIL, r)
    kume(t, w * 0.68, tb - 17, 7, 4, K[1:5], r)
    for y in range(11):
        for x in range(4 + (10 - y) // 4, w - 4 - (10 - y) // 4):
            t.nokta(x, tb - y, S_[4] if y == 10 else ton(S_[1:4], 0.8 - 0.5 * x / w - 0.02 * (10 - y), x, y))
    t.cizgi(w * 0.4, tb - 10, w * 0.34, tb, S_[0])
    dip(t, r, 8, (3, 7))


# --- Kaynak yerleri: dolu, yarı, boş ---
def odun_sundurma(t, r, i):
    """Çökmüş ahşap sundurma: kırık direkler, kayan çatı tahtaları; söküldükçe iskelet, sonunda iki kısa direk."""
    w, tb = t.w, t.h - 1
    for x, b in ((8, [50, 46, 12][i]), (44, [38, 34, 7][i]), (w - 14, [22, 18, 9][i])):
        for y in range(b):
            for j, c in enumerate((G[4], G[3], G[2], G[1], G[0])):
                t.nokta(x + j, tb - y, c)
        t.kutu(x, tb - b, 5, 1, A_[4] if i else G[4])
    t.kutu(4, tb - 2, w - 10, 3, G[1]); t.kutu(4, tb - 2, w - 10, 1, G[2])
    def egim(x):
        return tb - 54 + (x - 2) * 0.36
    if i < 2:
        t.cizgi(4, egim(4) + 4, w - 4, egim(w - 4) + 4, G[1], 3)
        for n, x in enumerate(range(2, w - 5, 8)):                         # çatı tahtaları
            if i == 1 and n % 3 != 0:
                continue
            u = 14 - (n * 5 % 7)
            for y in range(u):
                for j in range(7):
                    c = G[4] if j == 0 else (G[3] if j < 5 else G[2])
                    if y > u - 2:
                        c = A_[4]
                    if (y * 3 + j * 7 + n) % 19 == 0:
                        c = G[2]
                    t.nokta(x + j + y * 0.25, egim(x + j) - 7 + y, c)
    if i == 0:                                                             # dayanmış ve yere düşmüş kalaslar
        for x0, y0, x1, y1 in ((20, 0, 34, 34), (28, 0, 40, 30), (56, 0, 63, 25)):
            t.cizgi(x0, tb - y0, x1, tb - y1, G[3], 4); t.cizgi(x0, tb - y0, x1, tb - y1, G[4], 1)
            t.kutu(x1, tb - y1 - 1, 4, 2, A_[4])
    if i < 2:
        for q in range(3 - i):
            t.kutu(50 + q * 3, tb - 6 - q * 4, 34 - q * 5, 4, G[3]); t.kutu(50 + q * 3, tb - 6 - q * 4, 34 - q * 5, 1, G[4])
            t.kutu(82 - q * 2, tb - 6 - q * 4, 3, 4, A_[4]); t.kutu(50 + q * 3, tb - 3 - q * 4, 34 - q * 5, 1, G[1])
    else:
        for _ in range(20):
            t.nokta(r.randint(8, w - 10), tb - r.randint(2, 4), r.choice((G[4], G[3], A_[3])))
    kume(t, 7, tb - 5, 6, 5, IVY, r)
    dip(t, r, 7, (4, 9))


def odun_esya(t, r, i):
    """Tahliyede kaldırımda kalan eşya: dolap, masa, sandalye; kırıldıkça kapaklar, sonunda dolabın sırtı kalır."""
    w, tb = t.w, t.h - 1
    # dolap
    b = [46, 46, 20][i]
    kir = kirik_ust(40, r, 6, 21)
    for x in range(8, 38):
        for y in range(3, b):
            c = G[2]
            if x in (8, 37) or y in (3, b - 1):
                c = G[3]
            if i < 2 and y == b - 1:
                c = G[4]
            if i or 23 <= x < 36:
                if 9 < x < 36 and 4 < y < b - 2:
                    c = (G[1] if x % 6 else G[0]) if i == 2 else (GO[1] if y % 14 else G[2])
            if i == 0 and 9 < x < 23 and 5 < y < 43:
                c = G[4] if x in (10, 22) or y in (6, 24, 42) else G[3]
            if i == 2 and y > kir[x]:
                continue
            if i == 2 and y >= kir[x] - 1:
                c = A_[4] if x % 5 else G[4]
            t.nokta(x, tb - y, c)
    if i < 2:
        t.kutu(6, tb - 47, 34, 3, G[3]); t.kutu(6, tb - 47, 34, 1, A_[4])
    for x in (9, 34):
        t.kutu(x, tb - 3, 3, 4, G[1])
    if i == 0:                                                             # aralık kapak ve askıda ceket
        for y in range(6, 43):
            for j in range(5):
                t.nokta(37 + j, tb - y - j // 2, G[4] if j == 0 else (G[3] if j < 4 else G[1]))
        t.kutu(26, tb - 38, 7, 14, K[1]); t.kutu(26, tb - 38, 2, 14, K[2])
    # masa
    if i < 2:
        t.kutu(46, tb - 21, 34, 4, G[3]); t.kutu(46, tb - 21, 34, 1, A_[4]); t.kutu(46, tb - 18, 34, 1, G[1])
        for x in (48, 75):
            t.kutu(x, tb - 17, 3, 18, G[2]); t.kutu(x, tb - 17, 1, 18, G[4])
        if i == 0:                                                         # masanın üstünde ters sandalye
            t.kutu(52, tb - 27, 16, 3, G[3]); t.kutu(52, tb - 27, 16, 1, G[4])
            for x in (53, 65):
                t.kutu(x, tb - 38, 2, 12, G[3])
            t.cizgi(67, tb - 24, 72, tb - 38, G[2], 2)
    if i == 1:
        t.cizgi(54, tb, 70, tb - 6, G[4], 3); t.kutu(70, tb - 7, 3, 3, A_[4])
    if i == 2:                                                             # masa ayağı ve kıymık
        t.kutu(48, tb - 9, 3, 10, G[2]); t.kutu(48, tb - 9, 3, 1, A_[4])
        t.cizgi(56, tb - 1, 74, tb - 2, G[2], 2)
        for _ in range(16):
            t.nokta(r.randint(40, w - 8), tb - r.randint(0, 1), r.choice((G[4], G[3], A_[3])))
    dip(t, r, 9, (3, 7))


def metal_kamyonet(t, r, i):
    """Direğe çarpmış kamyonet: soluk boyası pas yemiş; kaput, kapı ve kasa söküldükçe şasi kalır."""
    w, tb = t.w, t.h - 1
    def ust(x):
        if x < 46:
            return 22                                                      # kasa
        if x < 52:
            return 22 + (x - 46) * 2.6
        if x < 72:
            return 38
        if x < 82:
            return 38 - (x - 72) * 1.5
        return 23 - max(0, x - 96) * 0.8
    for x in range(3, 103):
        u = ust(x)
        for y in range(8, int(u)):
            c = BY[3] if y > 17 else (BY[2] if y > 11 else BY[1])
            if y >= u - 1.5:
                c = BY[4]
            if x < 46 and x % 11 == 5 and y < 20:
                c = BY[1]
            if x in (47, 72) and y < 23:
                c = BY[0]
            if y > 23 and 52 < x < 78 and y < u - 3:                       # cam
                c = GO[1] if i or (x + y) % 9 > 2 or x > 70 else BY[4]
                if 64 <= x < 66:
                    c = BY[2]
            if i >= 1:
                if 49 <= x < 71 and 9 < y < 23:
                    c = GO[0] if y > 12 else GO[2]
                if x > 82 and y > 14:
                    continue
                if x < 44 and y > 15 and x % 11 != 5:
                    continue
            if i == 2:
                if y > 23 and not (x in (52, 53, 78, 79) and y < 34) and not y >= u - 1.5:
                    continue
                if y > 13 and (x < 46 or x > 72):
                    continue
                if y > 34:
                    continue
            t.nokta(x, tb - y, c)
    yaslandir(t, r, 0.56 - 0.06 * i, None, (GO[0], GO[1], GO[2]))
    if i == 0:                                                             # ezik kaput kalkık, kasada sac
        t.cizgi(84, tb - 22, 99, tb - 31, BY[4], 2); t.cizgi(84, tb - 21, 99, tb - 29, BY[2], 2)
        t.kutu(12, tb - 30, 26, 8, M[4]); t.kutu(12, tb - 30, 26, 1, M[5])
        for x in range(12, 38, 4):
            t.kutu(x, tb - 29, 1, 7, M[3])
        t.cizgi(6, tb - 24, 41, tb - 35, P[3], 2)
        t.kutu(99, tb - 16, 3, 3, L[1])
    if i == 1:
        for x in range(84, 98):
            t.kutu(x, tb - 19 - (x % 6 > 2) * 2, 1, 6, M[3 if x % 3 == 0 else 2])
        t.kutu(16, tb - 21, 14, 5, M[4]); t.kutu(16, tb - 21, 14, 1, M[5])
    t.kutu(2, tb - 11, 4, 3, M[3])
    tekerlek(t, 20, tb, 9, True, i == 0)
    tekerlek(t, 87, tb, 9, True, i < 2)
    if i:
        t.kutu(12, tb - 3, 16, 4, S_[1]); t.kutu(12, tb - 3, 16, 1, S_[3])
    kume(t, 5, tb - 5, 7, 6, YESIL, r)
    kume(t, 56, tb - 4, 8, 4, IVY, r)
    dip(t, r, 5, (4, 10))


def metal_otobus(t, r, i):
    """Yolun ortasında kalmış belediye otobüsü; kaplaması söküldükçe kaburgası görünür, sonunda alçak şasi."""
    w, tb = t.w, t.h - 1
    x0, x1 = 5, w - 5
    tavan = [58, 58, 26][i]
    kir = kirik_ust(w, r, 13, 21)
    for x in range(x0, x1):
        for y in range(9, tavan):
            q = x - x0
            kose = (x1 - 1 - x)
            if y > 53 and (q < y - 53 or kose < (y - 53) * 1.6):
                continue
            kb = q % 21 in (0, 1)                                          # kaburga
            c = SV[4] if y > 50 else (SV[3] if y > 28 else (K[2] if y > 22 else SV[2]))
            if y >= tavan - 1 and i < 2:
                c = SV[4]
            if y in (28, 22):
                c = SV[1]
            pen = 30 < y < 50 and not kb and 3 < q and kose > 4
            if pen:
                c = GO[1] if (q * 3 + y * 2) % 37 > 7 or (q // 21) % 3 == 1 else BY[3]
                if y == 49:
                    c = SV[1]
            kap = 118 < q < 137
            if kap and y < 50:
                c = GO[0] if q not in (119, 127, 128, 136) else SV[1]
            if i == 1 and not kap and not kb and y < 50:
                bol = (q // 21) % 2 == 0
                if bol and 11 < y < 31:
                    c = GO[1] if y % 9 else M[1]
                if bol and y > 30:
                    continue
            if i == 2:
                if not kb and y > 14:
                    if y > kir[q]:
                        continue
                    c = P[1] if y == kir[q] else SV[1]
                elif kb:
                    c = P[2 if q % 21 == 0 else 1]
            t.nokta(x, tb - y, c)
    yaslandir(t, r, 0.575 - 0.05 * i, None, (GO[0], GO[1], BY[3]))
    if i == 0:                                                             # parlak parçalar: ızgara, ayna, tavan havalandırması
        t.kutu(44, tb - 61, 22, 3, M[3]); t.kutu(44, tb - 61, 22, 1, M[5])
        t.kutu(96, tb - 60, 14, 2, M[3])
        for x in range(x1 - 9, x1 - 1):
            for y in range(12, 20):
                t.nokta(x, tb - y, M[4 if y % 2 else 1])
        t.kutu(x1 - 3, tb - 24, 2, 3, L[1])
    if i == 1:                                                             # sökülmüş levhalar yanda
        t.cizgi(24, tb - 1, 40, tb - 21, M[4], 3); t.cizgi(24, tb - 2, 40, tb - 22, M[5])
        t.cizgi(33, tb - 1, 47, tb - 17, M[3], 3)
    if i == 2:                                                             # koltuk iskeletleri
        for x in range(30, 116, 18):
            t.kutu(x, tb - 27, 2, 13, M[2]); t.kutu(x, tb - 19, 8, 2, M[1])
    for cx in (34, w - 36):
        for yy in range(-12, 1):
            for xx in range(-12, 13):
                if math.hypot(xx, yy) < 12:
                    t.nokta(cx + xx, tb - 8 + yy, GO[0])
        tekerlek(t, cx, tb, 9, True, i < 2)
    sarmasik(t, 6, tb, 22, [56, 50, 22][i], r)
    for x in (12, 74, w - 16):
        kume(t, x, tb - 4, 9, 5, YESIL, r)
    dip(t, r, 5, (4, 11))


def metal_pano(t, r, i):
    """Sokak elektrik dağıtım kutusu: kapağı açık, içinde sac ve bobin; sonunda boş kabuk."""
    w, tb = t.w, t.h - 1
    t.kutu(7, tb - 4, 44, 5, S_[2]); t.kutu(7, tb - 4, 44, 1, S_[4])
    u = 42
    for x in range(10, 48):
        for y in range(5, u):
            c = BY[3] if x < 13 else (BY[2] if x < 45 else BY[1])
            if y == u - 1:
                c = BY[4]
            if 13 < x < 45 and 8 < y < 39:
                c = GO[1] if y % 10 else GO[2]
                if i == 2:                                                 # boş kabuk: çıplak paslı arka sac
                    c = P[0] if 16 < x < 42 and 11 < y < 36 and (x % 9 or y % 8 != 3) else GO[1]
            t.nokta(x, tb - y, c)
    yaslandir(t, r, 0.6, None, (GO[0], GO[1], GO[2]))
    if i < 2:
        t.kutu(8, tb - 44, 42, 3, M[2]); t.kutu(8, tb - 44, 42, 1, M[4])
        for n, (x, y) in enumerate(((16, 36), (26, 36), (36, 36), (16, 23), (36, 23), (26, 23))):   # bobin ve şalter
            if i == 1 and n not in (1, 3):
                continue
            t.kutu(x, tb - y, 7, 9, M[3]); t.kutu(x, tb - y, 7, 1, M[5]); t.kutu(x, tb - y, 1, 9, M[4])
            for q in (3, 5, 7):
                t.kutu(x + 1, tb - y + q, 5, 1, P[4])
    if i == 0:                                                             # açık kapak
        for x in range(12):
            for y in range(7 + x // 3, 40 + x // 4):
                t.nokta(48 + x, tb - y, M[4] if x == 0 else (M[3] if x < 9 else M[2]))
        t.kutu(51, tb - 32, 5, 5, L[1]); t.cizgi(53, tb - 31, 53, tb - 29, GO[0])
    if i < 2:                                                              # sarkan kablo ve makara
        for k in range(16):
            t.nokta(22 + math.sin(k * 0.4) * 2, tb - 12 + k * 0.7, P[3])
        t.kutu(1, tb - 8, 8, 9, M[2]); t.kutu(1, tb - 8, 8, 2, M[4]); t.kutu(1, tb - 1, 8, 2, M[1])
        for q in (3, 5):
            t.kutu(2, tb - 8 + q, 6, 1, P[4])
    kume(t, 46, tb - 4, 6, 4, IVY, r)
    dip(t, r, 6, (4, 9))


def yiyecek_tezgah(t, r, i):
    """Market önü tezgâhı: kasalarda elma, bal kabağı ve konserve; boşalınca eğik raflar ve boş kasalar."""
    w, tb = t.w, t.h - 1
    for x in (5, w - 9):                                                   # tente ayakları
        t.kutu(x, tb - 46, 3, 47, G[2]); t.kutu(x, tb - 46, 1, 47, G[4])
    for x in range(1, w - 1):
        d = 8 * (abs(x - w * 0.5) / w) ** 2
        for q in range(9 - (x * 11 % 13 == 0) * 4):
            t.nokta(x, tb - 52 + q + d, (KM[3] if q < 2 else KM[2]) if (x // 8) % 2 else (O[3] if q < 2 else O[2]))
    for k, y in ((0, 27), (1, 14)):                                        # iki eğimli raf
        t.kutu(7, tb - y, w - 14, 4, G[2]); t.kutu(7, tb - y, w - 14, 1, G[4]); t.kutu(7, tb - y + 3, w - 14, 1, G[0])
        for n, x in enumerate(range(9, w - 24, 20)):
            t.kutu(x, tb - y - 7, 18, 7, G[3]); t.kutu(x, tb - y - 7, 18, 1, G[4]); t.kutu(x, tb - y - 4, 18, 1, G[1])
            t.kutu(x + 1, tb - y - 8, 16, 2, GO[1])
            dolu = i == 0 or (i == 1 and (n + k) % 3 == 0)
            if not dolu:
                continue
            tur = (n + k * 2) % 3
            if tur == 0:                                                   # elma
                for q in range(5):
                    for z in range(2 if q % 2 == 0 else 1):
                        t.kutu(x + 1 + q * 3 + z, tb - y - 10 - z * 3, 3, 3, EL[2] if (q + z) % 3 else K[3])
                        t.nokta(x + 1 + q * 3 + z, tb - y - 10 - z * 3, K[5])
            elif tur == 1:                                                 # bal kabağı
                for q in range(2):
                    for yy in range(7):
                        for xx in range(8):
                            if math.hypot((xx - 3.5) / 4.2, (yy - 3) / 3.7) < 1:
                                t.nokta(x + 1 + q * 8 + xx, tb - y - 13 + yy, K[4 if xx < 3 and yy < 3 else (3 if xx % 3 else 2)])
                    t.kutu(x + 4 + q * 8, tb - y - 15, 2, 2, O[3])
            else:                                                          # konserve
                for q in range(4):
                    t.kutu(x + 1 + q * 4, tb - y - 13, 3, 6, K[2] if q % 2 else A_[3]); t.kutu(x + 1 + q * 4, tb - y - 13, 3, 1, M[5])
                    t.nokta(x + 2 + q * 4, tb - y - 10, KM[3])
    if i == 0:                                                             # yere yuvarlanmış iki elma
        for x in (w - 4, 2):
            t.kutu(x - 1, tb - 2, 3, 3, EL[2]); t.nokta(x - 1, tb - 2, K[5])
    dip(t, r, 9, (3, 7))


def yiyecek_elma(t, r, i):
    """Bahçeden sokağa taşan elma ağacı: dolu iken dalları kırmızı, sonunda yapraklı ama yemişsiz."""
    cx, tb = t.w // 2, t.h - 1
    uc = agac(t, cx, tb, t.h * 0.92, 8, r, [O[0], O[1], O[2], O[3], O[4]] if i < 2 else [O[0], O[1], O[2], A_[1], A_[2]], 1.0)
    q = random.Random(7)
    k, d = 0, 0
    while k < [34, 11, 0][i] and d < 4000:
        d += 1
        x, y = q.randrange(4, t.w - 5), q.randrange(3, int(t.h * 0.62))
        if not (t.dolu(x, y) and t.dolu(x + 2, y + 2) and t.dolu(x, y + 2)):
            continue
        t.kutu(x, y, 3, 3, EL[2]); t.kutu(x, y, 2, 1, EL[3]); t.nokta(x + 2, y + 2, EL[1])
        k += 1
    if i < 2:                                                              # dipte sepet
        for y in range(8):
            for x in range(14):
                t.nokta(cx + 12 + x, tb - y, A_[2 if (x // 2 + y // 2) % 2 else 1] if y < 7 else A_[4])
        if i == 0:
            for x in range(4):
                t.kutu(cx + 13 + x * 3, tb - 10, 3, 3, EL[2]); t.nokta(cx + 13 + x * 3, tb - 10, EL[3])
    dip(t, r, 7, (4, 10))


def yiyecek_otomat(t, r, i):
    """Kaldırıma çekilmiş yiyecek otomatı: camı kırık, raflarda renkli paketler; sonunda boş raf, sarkan kapak."""
    w, tb = t.w, t.h - 1
    for x in range(5, w - 6):
        for y in range(1, 57):
            f = (x - 5) / (w - 11)
            c = K[2] if f < 0.75 else K[1]
            if x == 5 or y == 56:
                c = K[3]
            if y > 47 and y < 55 and 7 < x < w - 9:
                c = KM[3] if y > 50 else KM[2]
            if 9 < y < 46 and 8 < x < 30:
                c = GO[1]
                if y % 9 == 1:
                    c = M[3]
            if x in (8, 30) and 9 < y < 46:
                c = M[2]
            t.nokta(x, tb - y, c)
    yaslandir(t, r, 0.66, [K[0], K[0], P[1], P[2]], (GO[1], M[3], KM[3], KM[2]))
    t.kutu(33, tb - 38, 5, 12, M[1]); t.kutu(34, tb - 37, 3, 4, BY[3]); t.kutu(34, tb - 30, 3, 1, M[4])
    t.kutu(10, tb - 7, 20, 5, GO[0])
    PK = (K[3], A_[4], O[4], KM[3], EL[2])
    for s in range(4):
        for q in range(5):
            if i == 2 or (i == 1 and (s * 5 + q * 3) % 7 > 2):
                continue
            c = PK[(s * 2 + q) % 5]
            t.kutu(10 + q * 4, tb - 18 - s * 9 + 2, 3, 5, c); t.kutu(10 + q * 4, tb - 18 - s * 9 + 2, 1, 5, A_[5] if q % 2 else c)
    if i == 0:                                                             # camda kalan parlak kıymık
        for k in range(9):
            t.nokta(10 + k, tb - 45 + k, BY[4]); t.nokta(11 + k, tb - 45 + k, BY[3])
    if i == 2:
        t.cizgi(9, tb - 27, 29, tb - 21, M[3])
        for k in range(20):
            t.nokta(31 + k * 0.25, tb - 44 + k * 1.4, M[2])
    if i < 2:
        for x, c in ((2, K[3]), (w - 5, A_[4])):
            t.kutu(x, tb - 2, 4, 3, c)
    kume(t, w - 8, tb - 3, 6, 4, IVY, r)
    dip(t, r, 7, (3, 8))


YK = [rgb('#2f4a37'), rgb('#4b7a55'), rgb('#7ea67a')]                      # sağlık yeşili (ilk yardım dolabıyla aynı)


def canta(t, x, y, acik=False):
    """Yeşil artılı ilaç çantası (18x12), sol üst köşesi (x, y)."""
    t.kutu(x, y, 18, 12, SV[4]); t.kutu(x, y + 10, 18, 2, SV[2]); t.kutu(x + 16, y, 2, 12, SV[3])
    t.kutu(x + 7, y - 2, 4, 2, M[2])
    t.kutu(x + 7, y + 2, 3, 7, YK[1]); t.kutu(x + 5, y + 4, 7, 3, YK[1])


def ilac_ambulans(t, r, i):
    """Terk edilmiş ambulans: arka kapısı açık, içinde sedye ve çantalar; boşalınca karanlık kasa."""
    w, tb = t.w, t.h - 1
    def ust(x):
        if x < 82:
            return 50
        if x < 92:
            return 50 - (x - 82) * 1.5
        return 34 - max(0, x - 96) * 0.55 - max(0, x - 112) * 1.4
    for x in range(8, 119):
        u = ust(x)
        for y in range(9, int(u)):
            c = SV[4] if y > 30 else SV[3]
            if y >= u - 1.5:
                c = rgb('#ebdfc6')
            if 17 < y < 22:
                c = YK[1]
            if y < 12:
                c = SV[1]
            if 82 < x < 104 and y > 23 and y < u - 3:
                c = GO[1] if (x + y) % 9 > 2 else BY[4]
            if x in (81, 104) and y < 34:
                c = SV[1]
            if 10 <= x < 40 and 11 < y < 46:                               # açık yan bölme
                c = GO[0] if y > 13 else GO[2]
                if x in (10, 39) or y == 45:
                    c = SV[1]
            t.nokta(x, tb - y, c)
    yaslandir(t, r, 0.64, [SV[1], SV[1], P[1], P[2]], (GO[0], GO[1], GO[2], YK[1]))
    for yy in range(16):                                                   # kasada artı
        for xx in range(16):
            if 5 <= xx < 11 or 5 <= yy < 11:
                t.nokta(54 + xx, tb - 45 + yy, YK[1] if xx + yy > 8 else YK[2])
    t.kutu(60, tb - 54, 20, 4, K[2]); t.kutu(60, tb - 54, 20, 1, K[4]); t.kutu(68, tb - 54, 4, 4, M[3])
    t.kutu(13, tb - 28, 25, 1, M[3]); t.kutu(13, tb - 14, 25, 1, M[3])     # raflar
    for x in range(2, 10):                                                 # savrulmuş kapı
        for y in range(11 + (9 - x) // 2, 46 + (9 - x) // 3):
            t.nokta(x, tb - y, SV[4] if x > 3 else SV[3])
    if i == 0:
        canta(t, 17, tb - 26); canta(t, 15, tb - 40)
        for x, c in ((14, YK[1]), (34, A_[3]), (36, SV[4])):
            t.kutu(x, tb - 20, 2, 6, c)
        canta(t, 34, tb - 11)
    elif i == 1:
        canta(t, 17, tb - 26)
    tekerlek(t, 28, tb, 9, True, True)
    tekerlek(t, 99, tb, 9, True, i < 2)
    t.kutu(116, tb - 14, 3, 3, L[1])
    if i == 2:
        for x in (16, 24, 31):
            t.kutu(x, tb - 16, 4, 2, SV[2])
    kume(t, 62, tb - 4, 11, 5, YESIL, r)
    kume(t, 112, tb - 4, 7, 5, IVY, r)
    dip(t, r, 5, (4, 10))


def ilac_sedye(t, r, i):
    """Sokakta bırakılmış tekerlekli sedye: üstünde ve altında ilaç çantaları, serum askısı."""
    w, tb = t.w, t.h - 1
    t.cizgi(9, tb - 22, w - 10, tb - 22, M[3], 2); t.cizgi(9, tb - 20, w - 10, tb - 20, M[1])
    t.cizgi(14, tb - 20, w - 18, tb - 5, M[2], 2); t.cizgi(w - 18, tb - 20, 14, tb - 5, M[2], 2)
    t.cizgi(12, tb - 6, w - 14, tb - 6, M[2], 2)
    for x in (13, w - 15):
        tekerlek(t, x, tb, 3)
    for x in range(10, w - 14):                                            # şilte ve sarkan örtü
        t.kutu(x, tb - 26, 1, 4, BY[3] if x % 9 else BY[2])
        t.nokta(x, tb - 27, BY[4])
    t.cizgi(w - 14, tb - 25, w - 6, tb - 36, M[3], 2)
    t.cizgi(13, tb - 26, 13, tb - 50, M[3]); t.cizgi(10, tb - 50, 17, tb - 50, M[4])   # serum askısı
    if i < 2:
        t.kutu(15, tb - 49, 5, 8, SV[4]); t.kutu(15, tb - 45, 5, 4, YK[2])
        for k in range(14):
            t.nokta(17 + math.sin(k * 0.3) * 2, tb - 41 + k, SV[3])
    if i == 0:
        canta(t, 24, tb - 39); canta(t, 42, tb - 39)
    if i < 2:
        canta(t, 26, tb - 18)
    if i == 2:
        for k in range(12):                                                # sıyrılmış örtü
            t.kutu(40 + k, tb - 24 + k * 0.5, 2, 12, KM[3 if k % 4 else 2])
        t.kutu(24, tb - 1, 6, 2, SV[3])
    dip(t, r, 9, (3, 7))


def ilac_dolap(t, r, i):
    """Eczaneden sürüklenmiş camlı ecza dolabı: raflarda şişe ve kutular; boşalınca kapakları açık çerçeve."""
    w, tb = t.w, t.h - 1
    for x in range(6, w - 6):
        for y in range(2, 50):
            kn = x in (6, 7, w - 8, w - 7) or y in (2, 3, 48, 49)
            c = SV[4] if kn and x < w - 9 else (SV[2] if kn else GO[1])
            if not kn and y % 15 == 3:
                c = SV[3]
            t.nokta(x, tb - y, c)
    t.kutu(4, tb - 52, w - 8, 4, SV[3]); t.kutu(4, tb - 52, w - 8, 1, rgb('#ebdfc6'))
    t.kutu(w // 2 - 2, tb - 58, 4, 7, YK[1]); t.kutu(w // 2 - 4, tb - 56, 8, 3, YK[1])
    RN = (YK[1], A_[3], SV[4], K[3], BY[4], YK[2])
    for s in range(3):
        for q in range(6):
            if i == 2 or (i == 1 and (s * 4 + q * 3) % 5 > 1):
                continue
            c = RN[(s * 2 + q) % 6]
            b = 7 + (q * 3 + s) % 4
            x = 10 + q * 5
            t.kutu(x, tb - 4 - s * 15 - b, 4, b, c)
            t.kutu(x, tb - 4 - s * 15 - b, 1, b, SV[4]); t.kutu(x + 1, tb - 5 - s * 15 - b, 2, 1, M[4])
    if i == 0:
        for k in range(12):
            t.nokta(12 + k, tb - 44 + k, BY[4])
        t.kutu(w // 2, tb - 47, 1, 44, SV[2])
        canta(t, w - 13, tb - 11)
    if i:                                                                  # iki yana açılmış kapak
        for x in range(5):
            t.kutu(1 + x, tb - 48 + x // 2, 1, 44 - x, SV[3] if x in (0, 4) else BY[2])
            t.kutu(w - 6 + x, tb - 46 - x // 2, 1, 44 - (4 - x), SV[2] if x in (0, 4) else BY[2])
    if i == 2:
        for x in (12, 20, 27):
            t.kutu(x, tb - 5, 3, 2, YK[0])
    for x in (8, w - 12):
        t.kutu(x, tb - 1, 4, 2, G[1])
    dip(t, r, 7, (3, 7))


URET = {
    'uzak': uzak, 'kasaba_uzak': kasaba_uzak, 'kasaba_orta': kasaba_orta, 'kasaba_yakin': kasaba_yakin,
    'gecis': gecis, 'zemin': zemin, 'zemin_ot': zemin_ot, 'on_plan': on_plan,
    'sus_market': lambda: cephe(168, 98, sus_market, 501), 'sus_eczane': lambda: cephe(126, 112, sus_eczane, 502),
    'sus_ev': lambda: cephe(132, 108, sus_ev, 503), 'sus_harabe': lambda: cephe(132, 88, sus_harabe, 504),
    'sus_lamba': lambda: tek(38, 92, sus_lamba, 505), 'sus_konteyner': lambda: tek(68, 38, sus_konteyner, 506),
    'sus_telefon': lambda: tek(28, 60, sus_telefon, 507), 'sus_ilan': lambda: tek(44, 48, sus_ilan, 508),
    'sus_barikat': lambda: tek(70, 38, sus_barikat, 509), 'sus_saksi': lambda: tek(46, 28, sus_saksi, 510),
    'kaynak_odun_a': lambda: uc_kare(96, 64, odun_sundurma, 521, 8), 'kaynak_odun_b': lambda: uc_kare(86, 50, odun_esya, 522, 6),
    'kaynak_metal_a': lambda: uc_kare(108, 42, metal_kamyonet, 523, 9), 'kaynak_metal_b': lambda: uc_kare(176, 64, metal_otobus, 524, 9),
    'kaynak_metal_c': lambda: uc_kare(62, 47, metal_pano, 525, 6),
    'kaynak_yiyecek_a': lambda: uc_kare(74, 56, yiyecek_tezgah, 526, 6), 'kaynak_yiyecek_b': lambda: uc_kare(96, 104, yiyecek_elma, 527, 26),
    'kaynak_yiyecek_c': lambda: uc_kare(46, 60, yiyecek_otomat, 528, 6),
    'kaynak_ilac_a': lambda: uc_kare(122, 58, ilac_ambulans, 529, 9), 'kaynak_ilac_b': lambda: uc_kare(70, 54, ilac_sedye, 530, 6),
    'kaynak_ilac_c': lambda: uc_kare(46, 60, ilac_dolap, 531, 8),
}

if __name__ == '__main__':
    calistir('kasaba', URET)
