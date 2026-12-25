#!/usr/bin/env python3
"""Orman bölgesinin özgün çizimleri: başlangıç korusunun içinden derinleşen sık, sisli çam ormanı.
Kullanım: python3 tools/art/ortam/orman.py [ad ...]     (adsız: hepsi)
Yazdığı yer: assets/environment/orman/ortam/*.png; adlar `data/ambience/orman/ortam.tres` ile eşleşir."""
import math
import random

import baslangic
from ortam_cizim import (AILE, BAYER, W, Tuval, agac, cali, calistir, cam, dal, gurultu, kume, ot, rgb, sirt_cizgisi,
                         tas, tek, uc_kare)

G, K, A_, O, T, S_, M, P, GO = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge'))
# Bölgenin tek ek dizisi: koyu çam iğnesi ve yosun.
C_ = [rgb(c) for c in ('#1d231b', '#2a3325', '#3b4731', '#535d3d', '#737a4e', '#969663')]


# --- Parçalar ---
def ladin(t, x, taban, boy, r, renk=None, en=0.2, ciplak=0.12, govde=None):
    """Sarkık dallı çam: her kat gövdeden iki yana iner, altından iğne püskülleri sarkar."""
    renk = renk or C_
    govde = govde or G
    for i in range(int(boy * 0.97)):
        k = max(1, round(1 + 4 * (1 - i / boy) * boy / 170))
        for j in range(k):
            t.nokta(round(x - k / 2 + j), taban - i, govde[2 if j < k * 0.4 else (1 if j < k * 0.8 else 0)])
    y = boy * ciplak
    katlar = []
    while y < boy - 3:
        katlar.append(y)
        y += r.uniform(3.2, 5.4) * (0.75 + 0.4 * boy / 200)
    for y in katlar:                                                       # alttan üste: üst kat alttakini örter
        f = 1 - y / boy
        u = max(2, boy * en * (f ** 0.85) * r.uniform(0.72, 1.12))
        if r.random() < 0.08 and f > 0.35:
            u *= 0.45                                                      # kırık dal: siluet tekdüze olmasın
        for s in (-1, 1):
            uu = u * r.uniform(0.82, 1.1)
            for i in range(int(uu) + 1):
                g = i / max(1, uu)
                yy = taban - y + 5.5 * g * g * (0.5 + f) - 2.0 * math.sin(g * 3.1)
                sark = 1 + int((2.2 + 3.4 * f) * (1 - 0.65 * g) * r.uniform(0.55, 1.2))
                k0 = 3 if s < 0 else 2
                for q in range(sark + 1):
                    k = k0 - (q > sark * 0.35) - (q > sark * 0.75)
                    if q == 0 and s < 0 and r.random() < 0.35:
                        k += 1
                    t.nokta(x + s * i, round(yy) + q, renk[max(0, min(len(renk) - 1, k))])
    for q in range(4):
        t.nokta(x, taban - boy + q, renk[2])


def dev(t, x, taban, ust, kal, r, renk=None, egim=0.0, yosun=0.35, kok=True):
    """Tepesi ekranın dışına çıkan iri gövde: dikey kabuk damarı, sol yüzde ışık, dibinde yosun ve kök."""
    renk = renk or G
    boy = int(taban - ust)
    n = gurultu(int(kal * 1.8) + 14, boy // 7 + 3, 2.1, r)
    n2 = gurultu(int(kal * 1.8) + 14, boy + 2, 11, r)
    for i in range(boy + 1):
        f = i / boy
        k = kal * (1 - 0.22 * f)
        if kok and i < kal * 0.9:
            k += (kal * 0.9 - i) ** 1.5 * 0.055 * 2
        ox = x + egim * i
        for j in range(int(k)):
            g = (j + 0.5) / k
            v = (0.88 - abs(g - 0.24) * 1.1) + (n[i // 7, j] - 0.5) * 0.75
            c = renk[max(0, min(len(renk) - 1, int(v * 4.2)))]
            if n2[i, j] > 1 - yosun * (1.05 - f) and g < 0.72:
                c = C_[3 if g < 0.2 else (2 if g < 0.5 else 1)]
            t.nokta(round(ox - k / 2 + j), taban - i, c)


def kirik_dal(t, x, y, s, boy, r, renk=None):
    """Gövdeden çıkan kuru, budanmış dal."""
    renk = renk or G
    px, py, a = float(x), float(y), s * r.uniform(1.0, 1.4)
    for i in range(int(boy)):
        a -= s * 0.02
        px += math.sin(a)
        py -= math.cos(a)
        for q in range(2 if i < boy * 0.5 else 1):
            t.nokta(px, py + q, renk[2 if q == 0 else 1])
        if i > 4 and r.random() < 0.13:
            t.cizgi(px, py, px + s * r.randint(2, 6), py + r.randint(2, 7), renk[1])


def egrelti(t, x, taban, boy, r, renk, adet=7):
    """Eğrelti öbeği: kavisle açılan yapraklar, iki yanda kısalan dişler."""
    for a in sorted((r.uniform(-1.25, 1.25) for _ in range(adet)), key=lambda q: -abs(q)):
        u = int(boy * r.uniform(0.85, 1.2))
        px, py, ac = float(x + a * 2), float(taban), a * 0.45
        for i in range(u):
            f = i / u
            ac += a * 0.055 * (24 / max(12, u))
            px += math.sin(ac)
            py -= math.cos(ac)
            k = 2 if a < 0 else 1
            dis = int((1 - f) * boy * 0.24 * min(1, f * 5) + 0.6)
            if i % 2 == 0:
                for q in range(1, dis + 1):
                    t.nokta(px - q * math.cos(ac), py - q * math.sin(ac) * 0.6 + q * 0.35, renk[min(len(renk) - 1, k + (q == dis) + 1)])
                    t.nokta(px + q * math.cos(ac), py + q * math.sin(ac) * 0.6 + q * 0.35, renk[k])
            t.nokta(px, py, renk[min(len(renk) - 1, k + 1)])


def dip(t, r, adim=6, boy=(4, 9), renk=None):
    """Nesnenin dibini zemine bağlayan ot."""
    for x in range(3, t.w - 2, adim):
        ot(t, x, t.h - 1, r.uniform(*boy), renk or (O[1:4] + C_[2:4]), r, 3, 3)


# --- Arka plan katmanları ---
def uzak():
    """Sisli iki sırt; ikisinin de tepesi kesintisiz çam dişi."""
    r = random.Random(211)
    h = 170
    t = Tuval(W, h, True)
    y1 = sirt_cizgisi(W, 54, 24, r, [(1, 0.6), (2, 0.5), (3, 0.35), (7, 0.06)])
    y2 = sirt_cizgisi(W, 96, 15, r, [(2, 0.6), (3, 0.5), (5, 0.3)])
    for y0, renk, alt, bmin, bmax, sik in ((y1, S_[2], S_[3], 5, 13, 5), (y2, C_[3], S_[2], 12, 30, 7)):
        for x in range(W):
            for y in range(int(y0[x]), h):
                t.nokta(x, y, alt if y - y0[x] > 12 + 34 * BAYER[y % 4, x % 4] else renk)
        x = 0
        while x < W:
            b = r.uniform(bmin, bmax)
            for i in range(int(b)):
                g = i / b
                u = b * 0.2 * g * (0.7 + 0.5 * ((i % 4) / 4))
                for xx in range(-int(u + 0.5), int(u + 0.5) + 1):
                    t.nokta(x + xx, int(y0[x]) + 3 - b + i, renk)
            x += r.randint(max(2, sik - 3), sik + 2)
    return t


def orman_uzak():
    """Orta uzak: çam duvarı; tepeler dalgalı, arada tek tük sararmış ağaç ve kurumuş direk gibi gövde."""
    r = random.Random(223)
    h = 190
    t = Tuval(W, h, True)
    yog = gurultu(W, 2, 64, r, True)[0]
    y0 = sirt_cizgisi(W, 150, 6, r, [(1, 0.5), (3, 0.5)])
    for sira, (bmin, bmax, renk) in enumerate(((78, 60, [C_[1], C_[2], C_[3]]), (46, 52, [C_[0], C_[1], C_[2], C_[3]]))):
        xs = []
        x = 0
        while x < W:
            xs.append(x)
            x += r.randint(8, 17) if sira == 0 else r.randint(12, 24)
        r.shuffle(xs)
        for x in xs:
            b = bmin + bmax * yog[(x + sira * 300) % W] + r.uniform(-10, 14)
            by = int(y0[x]) + 14 + sira * 4
            z = r.random()
            if z < 0.80:
                cam(t, x, by, b, renk[:3], r, 0.17 + 0.03 * sira)
            elif z < 0.90 and sira:
                kume(t, x, by - b * 0.5, b * 0.2, b * 0.3, r.choice(([K[1], K[2], K[3]], [A_[0], A_[1], A_[2]])), r)
                t.cizgi(x, by, x, by - b * 0.35, G[1])
            else:
                dal(t, x, by, r.uniform(-0.05, 0.05), b * 0.62, 2, [G[1], G[1], G[2], G[2]], r, [], ince=0.7, derin=2)
    for x in range(W):
        yy = y0[x] + 4 + 3 * math.sin(x * 0.19) * math.sin(x * 0.07)
        for y in range(int(yy), h):
            t.nokta(x, y, C_[1] if (y - yy) > 14 * BAYER[y % 4, x % 4] + 3 else C_[2])
    return t


ORTA_H = 310                                                               # dev gövdeler ekranın tepesinden çıkar


def orman_orta():
    """Orta orman: tepesi görünmeyen düz gövdeler ve aralarında çamlar; kümeler arasında ışıklı açıklık."""
    r = random.Random(237)
    h = ORTA_H
    t = Tuval(W, h, True)
    taban = h - 26
    for x in range(0, W, 9):
        kume(t, x, taban - r.uniform(2, 9), 11, r.uniform(8, 15), [C_[0], C_[1], C_[2], O[2]], r)
    for x, b in ((18, 150), (118, 196), (196, 128), (402, 172), (470, 118), (556, 206), (742, 150), (806, 188), (985, 172)):
        ladin(t, x, taban + 3, b, r, C_[:5], 0.19, 0.1)
    for x, k, e in ((64, 11, 0.01), (88, 6, -0.012), (300, 8, 0.0), (338, 13, -0.008), (366, 6, 0.02), (612, 12, 0.012),
                    (650, 7, -0.004), (694, 9, 0.0), (902, 13, -0.01), (934, 7, 0.014)):
        dev(t, x, taban + 6, -1, k, r, None, e, 0.3)
        for _ in range(r.randint(2, 4)):
            i = r.uniform(80, 270)
            s = r.choice((-1, 1))
            kirik_dal(t, x + e * i + s * k * 0.4, taban + 6 - i, s, r.uniform(9, 24), r)
    for x, b, y in ((250, 116, A_), (512, 96, K), (846, 122, K)):
        agac(t, x, taban + 4, b, 4, r, y[:5], 0.75)
    for x in range(0, W, 7):
        z = r.random()
        pal = [C_[0], C_[1], C_[2], C_[3]] if z < 0.74 else ([O[0], O[1], O[2], O[3]] if z < 0.88 else r.choice((K[:4], A_[:3])))
        kume(t, x, taban + r.uniform(4, 12), 10, r.uniform(6, 12), pal, r)
    for x in range(W):
        for y in range(taban + 10, h):
            if not t.dolu(x, y):
                t.nokta(x, y, C_[0])
    return t


def orman_yakin():
    """Oyun düzleminin hemen arkası: birkaç dev gövde, yaslanmış ölü ağaç, eğrelti ve yosunlu kaya; araları açık."""
    r = random.Random(252)
    h = ORTA_H
    t = Tuval(W, h, True)
    taban = h - 10
    # yaslanmış ölü gövde (dev ağaca dayalı)
    for i in range(176):
        x, y = 262 - i * 0.62, taban - i * 0.86
        kal = 7 - i // 50
        for j in range(kal + 1):                                           # yatay dilim: eğik gövdede delik kalmaz
            t.nokta(x + j, y, G[max(0, 3 - j * 4 // (kal + 1))] if r.random() > 0.12 else C_[2])
        if i > 40 and r.random() < 0.05:
            kirik_dal(t, x, y - 3, r.choice((-1, 1)), r.uniform(8, 18), r)
    for x, k, e in ((150, 21, -0.012), (196, 9, 0.016), (640, 17, 0.01), (886, 11, -0.016)):
        dev(t, x, taban + 2, -1, k, r, None, e, 0.42)
        for _ in range(3):
            i = r.uniform(110, 285)
            s = r.choice((-1, 1))
            kirik_dal(t, x + e * i + s * k * 0.4, taban - i, s, r.uniform(12, 28), r)
    ladin(t, 700, taban + 1, 132, r, C_, 0.21, 0.06)
    ladin(t, 40, taban + 1, 92, r, C_, 0.23, 0.05)
    ladin(t, 936, taban + 1, 74, r, C_, 0.25, 0.05)
    agac(t, 460, taban, 150, 7, r, K[:5], 0.62)
    # yosunlu kayalar
    for x, w_, hh in ((338, 44, 22), (374, 26, 13), (806, 38, 18)):
        tas(t, x, taban + 2, w_, hh, r)
        kume(t, x - 4, taban - hh + 3, w_ * 0.4, 3.5, C_[1:5], r)
    for x, w_, hh, pal in ((90, 60, 18, C_[:5]), (240, 64, 20, C_[:5]), (420, 56, 18, O[:5]), (540, 70, 20, C_[:5]), (600, 44, 15, K[:4]),
                           (760, 60, 18, C_[:5]), (860, 54, 16, O[:5]), (985, 66, 20, C_[:5])):
        cali(t, x, taban + 2, w_, hh, pal, r)
    for x in (24, 118, 182, 284, 316, 402, 492, 566, 668, 730, 782, 842, 912, 960):
        egrelti(t, x, taban + 1, r.uniform(16, 24), r, C_[1:5] if r.random() < 0.72 else A_[0:4])
    for x in range(0, W, 3):
        if r.random() < 0.8:
            ot(t, x, taban + 3, r.uniform(4, 11), [C_[0], C_[1], C_[2], O[2], O[3]], r, 4, 4)
    for x in range(W):
        for y in range(taban + 1, h):
            t.nokta(x, y, C_[0])
    return t


def sis():
    """Gövdelerin arasında sürüklenen yatık sis bantları; saydamlığı ve rengi gölgelendirici verir."""
    r = random.Random(261)
    t = Tuval(W, 74, True)
    for cx, cy, u, b in ((110, 40, 150, 11), (380, 52, 120, 9), (560, 30, 100, 7), (720, 48, 170, 12), (930, 34, 120, 8)):
        ust = gurultu(u * 2, 2, 21, r)[0]
        for x in range(-u, u):
            f = 1 - (x / u) ** 2
            for y in range(-int(b * f * (0.5 + 0.8 * ust[x + u])), int(b * f * 1.3) + 1):
                d = abs(y) / max(1.0, b * f * 1.3)
                if d < 0.35 or (d - 0.35) / 0.65 < BAYER[(cy + y) % 4, (cx + x) % 4]:
                    t.nokta(cx + x, cy + y, AILE['kumas'][3])
    return t


# --- Zemin ---
def zemin():
    """Dünyanın ortak toprağı; üstünde yosun, iğne döküntüsü ve yüzeye çıkan kökler."""
    t = baslangic.zemin()
    r = random.Random(271)
    yuz = [int((t.a[:, x, 3] > 0).argmax()) for x in range(W)]
    y1 = gurultu(W, 2, 54, r, True)[0]
    y2 = gurultu(W, 14, 6, r, True)
    for x in range(W):                                                     # yosun kuşağı: kalınlığı dalgalı, altı noktalı
        d = max(0.0, (y1[x] - 0.3) * 15)
        for k in range(int(d) + 1):
            if k > d * 0.45 and (k / max(d, 1) + y2[k % 14, x] * 0.5 - 0.25) > 0.45 + 0.6 * BAYER[k % 4, x % 4]:
                continue
            t.nokta(x, yuz[x] + k, C_[4 if k == 0 and y2[0, x] > 0.45 else (3 if k < 2 else 2)] if d > 1 else O[2])
    for _ in range(170):                                                   # iğne ve yaprak döküntüsü
        x = r.randrange(W)
        y = yuz[x] + int(abs(r.gauss(0, 6))) + 1
        c = r.choice((A_[1], A_[2], K[2], G[3], O[3]))
        for i in range(r.randint(1, 3)):
            t.nokta(x + i, y, c)
    for x0 in (90, 260, 470, 655, 880):                                    # kalın kökler: yüzeyde kabarır, toprağa dalar
        for s in (-1, 1):
            x, y, kal = float(x0), yuz[x0] + 1.0, 4.0
            for i in range(r.randint(38, 74)):
                x += s * r.uniform(0.7, 1.0)
                y += 0.05 + 0.5 * (i / 60) ** 2 + r.uniform(-0.25, 0.3)
                kal = max(1.0, kal - 0.045)
                for q in range(int(kal + 0.5)):
                    t.nokta(x, y + q, G[3 if q == 0 else (2 if q < kal * 0.6 else 1)])
                t.nokta(x, y + int(kal + 0.5), T[1])
    return t


def zemin_ot():
    """Ayakların önünde seyrek ot, küçük eğrelti ve yaprak."""
    r = random.Random(272)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 60, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.38) * 0.7:
            ot(t, x, 11, r.uniform(3, 8), [C_[1], C_[2], C_[3], O[3], C_[4]], r, 3, 2)
    for x in range(W):
        if yog[x] > 0.5 and r.random() < 0.75:
            t.nokta(x, 11, C_[2])
            t.nokta(x, 12, C_[1])
    for _ in range(9):
        egrelti(t, r.randrange(W), 12, 8, r, C_[1:5], 5)
    for _ in range(14):
        kume(t, r.randrange(W), 11, r.uniform(3, 6), 1.8, r.choice((K[1:4], A_[0:3])), r)
    return t


def on_plan():
    """Koyu ön plan: eğrelti kümeleri ve bir devrik gövde silueti."""
    r = random.Random(281)
    h = 128
    t = Tuval(W, h, True)
    g = GO
    y0 = sirt_cizgisi(W, 94, 5, r, [(1, 0.7), (3, 0.5), (5, 0.3)])
    kumeler = ((230, 60), (760, 70))
    for x, u in kumeler:
        for i in range(-u - 26, u + 27):
            f = max(0.0, 1 - (abs(i) / (u + 26)) ** 2)
            y0[(x + i) % W] -= 24 * f ** 1.3
    # devrik gövde: ikinci kümenin sırtında, dalları kırık
    for i in range(-74, 60):
        y = y0[(760 + i) % W] - 5 - (i + 74) * 0.045
        for q in range(12):
            t.nokta(760 + i, y + q, g[2] if q == 0 else (g[1] if q < 4 else g[0]))
    for i, b in ((-52, 13), (-20, 17), (18, 12), (38, 9)):
        for k in range(b):
            t.kutu(760 + i + k * 0.45, y0[(760 + i) % W] - 6 - k, 3 if k < b * 0.5 else 2, 1, g[1])
    for x in range(W):
        for y in range(int(y0[x]), h):
            t.nokta(x, y, g[1] if y - y0[x] < 3 + 6 * BAYER[y % 4, x % 4] else g[0])
    for x in range(0, W, 2):
        k = 0.5 + 0.5 * math.sin(math.tau * 2 * x / W + 2.2) * math.sin(math.tau * 5 * x / W)
        ot(t, x, int(y0[x]) + 2, r.uniform(3, 8) + 9 * max(0, k - 0.55), [g[0], g[1], g[1], g[2]], r, 3, 3)
    for x, b in ((178, 24), (206, 32), (236, 36), (268, 30), (292, 20), (470, 20), (500, 17), (700, 22), (820, 26), (846, 18), (985, 18)):
        egrelti(t, x, int(y0[x]) + 4, b, r, [g[0], g[1], g[1], g[2]], 8)
    return t


# --- Oyun düzlemi süsleri ---
def sus_egrelti(renk, b):
    return lambda t, r: (egrelti(t, t.w * 0.36, t.h - 1, b * 0.8, r, renk, 6), egrelti(t, t.w * 0.62, t.h - 1, b, r, renk, 8),
                         dip(t, r, 7, (3, 6)))


def sus_fidan(boy):
    def f(t, r):
        ladin(t, t.w // 2, t.h - 1, boy, r, C_, 0.3, 0.06)
        dip(t, r, 7, (4, 8))
    return f


def sus_kaya(t, r):
    """Yosun tutmuş iki kaya."""
    tas(t, 20, t.h, 36, 23, r)
    tas(t, 42, t.h, 20, 11, r)
    kume(t, 16, t.h - 21, 13, 4, C_[1:6], r)
    kume(t, 8, t.h - 12, 5, 5, C_[1:5], r)
    kume(t, 43, t.h - 10, 7, 2.6, C_[1:5], r)
    egrelti(t, 32, t.h - 1, 12, r, C_[1:5], 6)
    dip(t, r)


def sus_devrik(t, r):
    """Çürümüş, yosun kaplı devrik gövde: kesiti yok, dalları kırık (odunluk devrik çamdan ayrılır)."""
    w, tb = t.w, t.h - 1
    n = gurultu(w, 14, 5, r)
    for x in range(5, w - 4):
        f = x / w
        k = 9 - 3 * f
        ust = tb - 3 - k + 1.6 * math.sin(f * 7)
        for y in range(int(k) + 1):
            c = G[2 if y < k * 0.45 else (1 if y < k * 0.8 else 0)]
            if n[y, x] + (0.5 - y / k) * 0.6 > 0.55:
                c = C_[4 if y == 0 else (3 if y < 3 else 2)]
            t.nokta(x, ust + y, c)
    for x, b, s in ((24, 9, -1), (52, 13, 1), (78, 8, 1)):
        for k in range(b):
            t.kutu(x + s * k * 0.5, tb - 9 - k, 2 if k < b * 0.6 else 1, 1, G[1 + (k % 3 == 0)])
    for yy in range(-5, 6):                                                # kovuk, karanlık uç
        for xx in range(-2, 3):
            if math.hypot(xx / 2.4, yy / 5) < 1:
                t.nokta(6 + xx, tb - 7 + yy, G[1] if math.hypot(xx / 1.6, yy / 3.8) > 1 else GO[0])
    egrelti(t, w - 16, tb, 13, r, C_[1:5], 6)
    dip(t, r, 5)


def sus_pano(t, r):
    """Orman yolu panosu: iki direk, küçük çatı, solmuş harita (yazısız)."""
    w, h = t.w, t.h
    for x in (7, w - 11):
        for y in range(8, h):
            for j in range(4):
                t.nokta(x + j, y, G[[3, 2, 1, 0][j]])
    for y in range(13, 34):
        for x in range(9, w - 9):
            kn = x in (9, w - 10) or y in (13, 33)
            c = G[2] if kn else (rgb('#bfae88') if (x + y * 2) % 17 else rgb('#a99772'))
            t.nokta(x, y, c)
    t.cizgi(14, 29, 20, 22, O[2])
    t.cizgi(20, 22, 27, 25, O[2])
    t.cizgi(27, 25, 34, 17, O[2])
    for x, y in ((14, 18), (18, 17), (31, 28), (28, 30)):
        t.cizgi(x, y, x + 3, y, C_[3])
        t.nokta(x + 1, y - 1, C_[3])
    t.kutu(33, 16, 2, 2, K[3])
    for i in range(w - 4):                                                 # çatı
        yy = 9 - 5 * (1 - abs(i - (w - 4) / 2) / ((w - 4) / 2))
        for q in range(4):
            t.nokta(2 + i, yy + q + 1, C_[3] if q == 0 and r.random() < 0.6 else G[[3, 2, 1, 0][q]])
    dip(t, r, 5, (4, 10))


def sus_ates(t, r):
    """Sönmüş kamp ateşi: taş halka, kömür, oturulan kütük."""
    tb = t.h - 1
    for x in range(33, 58):
        for y in range(7):
            t.nokta(x, tb - 8 + y, G[[3, 2, 2, 1, 1, 0, 0][y]])
    t.kutu(33, tb - 7, 2, 5, G[1])
    for x in (37, 52):
        t.kutu(x, tb - 2, 4, 3, G[0])
    kume(t, 47, tb - 8, 6, 2, C_[1:5], r)
    for i, (x, w_) in enumerate(((5, 7), (11, 6), (17, 8), (23, 6))):
        tas(t, x, t.h, w_, 5 - i % 2, r)
    for a, b, c in ((6, 21, GO[1]), (9, 17, GO[0]), (13, 24, G[1])):
        t.cizgi(a, tb - 4, b, tb - 8 + (a % 3), c, 2)


def sus_kulube(t, r):
    """Avcı kulübesi: yuvarlak tomruk duvar, yosunlu çökük çatı, çakma pencere, aralık kapı, dirsekli soba borusu."""
    w, h = t.w, t.h
    tb = h - 1
    dl, dr = 14, w - 14                                                    # duvarın iki ucu
    ust = 44                                                               # duvar üst çizgisi
    # duvar: 6 px'lik tomruk sıraları
    for y in range(ust - 4, tb - 3):
        s = (y - ust) % 6
        for x in range(dl, dr):
            c = G[[3, 2, 2, 2, 1, 0][s]]
            if r.random() < 0.08:
                c = G[max(0, [3, 2, 2, 2, 1, 0][s] - 1)]
            t.nokta(x, y, c)
    for s in range((tb - 3 - ust) // 6 + 1):                               # köşede taşan tomruk uçları
        for x0 in (dl - 5, dr):
            for yy in range(5):
                for xx in range(6):
                    if math.hypot((xx - 2.5) / 3.2, (yy - 2) / 2.7) < 1.03:
                        t.nokta(x0 + xx, ust + s * 6 + yy, G[3] if (xx + yy) % 4 == 1 and yy < 3 else G[1])
    t.kutu(dl - 3, tb - 4, dr - dl + 6, 4, S_[1])                          # taş temel
    for x in range(dl - 3, dr + 3, 7):
        t.kutu(x, tb - 4, 6, 3, S_[2])
        t.kutu(x, tb - 4, 5, 1, S_[3])
    # kapı: aralık, içi karanlık
    kx = 66
    t.kutu(kx - 2, 56, 24, tb - 59, G[1])
    t.kutu(kx, 58, 20, tb - 61, GO[0])
    for x in range(9):
        for y in range(58 + x // 3, tb - 3 + x // 3):
            t.nokta(kx + x, y, G[3] if x % 4 == 0 else (G[2] if x % 4 < 3 else G[1]))
    t.kutu(kx + 1, 66, 7, 1, M[2])
    t.kutu(kx + 1, 80, 7, 1, M[2])
    # pencere: tahta çakılı
    px = 28
    t.kutu(px - 2, 56, 22, 18, G[1])
    t.kutu(px, 58, 18, 14, GO[1])
    t.cizgi(px - 3, 60, px + 20, 63, G[3], 3)
    t.cizgi(px - 3, 70, px + 20, 66, G[3], 3)
    # boynuz: kapının üstünde
    for s in (-1, 1):
        bx = kx + 10
        for a, b, c, d in ((0, 52, 6, 48), (6, 48, 9, 42), (6, 48, 11, 47), (3, 50, 4, 45)):
            t.cizgi(bx + s * a, b, bx + s * c, d, AILE['kumas'][3])
    # soba borusu
    for y in range(4, 30):
        for x in range(6):
            t.nokta(100 + x, y, M[[3, 3, 2, 2, 1, 1][x]] if r.random() > 0.2 else P[2])
    t.kutu(98, 3, 10, 3, M[2])
    t.kutu(98, 3, 10, 1, M[3])
    def tepe_y(x):                                                         # çökük çatının üst çizgisi
        return 14 + 26 * (abs(x - w / 2) / (w / 2)) ** 1.15 + 5 * math.exp(-((x - 82) / 13) ** 2)
    for x in range(dl + 6, dr - 6):                                        # kalkan tahtası
        for y in range(int(tepe_y(x)) + 8, ust - 3):
            t.nokta(x, y, G[[2, 1, 1, 1, 0][x % 5]])
    # çatı: kiremit yerine kabuk sırası, ortası çökük, yosun
    n = gurultu(w, 40, 9, r)
    for x in range(1, w - 1):
        tepe = tepe_y(x)
        for y in range(int(tepe), int(tepe) + 15):
            k = y - int(tepe)
            s = (k + (x // 5) % 2) % 5
            c = G[3] if k == 0 else G[[2, 2, 1, 1, 0][s]]
            if n[k, x] > 0.52 + k * 0.012:
                c = C_[4 if k == 0 else (3 if k < 5 else 2)]
            if k > 11:
                c = G[0]
            t.nokta(x, y, c)
    for y in range(int(ust - 12), ust + 2):                                # saçak gölgesi
        for x in range(dl, dr):
            if t.dolu(x, y) and tuple(int(v) for v in t.a[y, x, :3]) in (G[2], G[3]) and y > ust - 5:
                t.nokta(x, y, G[0] if y < ust else G[1])
    egrelti(t, 9, tb, 14, r, C_[1:5], 6)
    egrelti(t, w - 9, tb, 16, r, C_[1:5], 7)
    dip(t, r, 7, (3, 8))


def sus_kule(t, r):
    """Yangın gözetleme kulesi: dört ince ayak, çapraz bağ, kırık merdiven, camsız kabin."""
    w, h = t.w, t.h
    tb = h - 1
    ky = 46                                                                # kabin döşemesi
    for s, x0, x1 in ((-1, 10, 21), (1, w - 11, w - 22)):                  # ayaklar yukarı daralır
        for y in range(ky, h):
            f = (y - ky) / (tb - ky)
            x = x1 + (x0 - x1) * f
            for j, c in enumerate((G[3], G[2], G[1], G[0])):
                t.nokta(x - 2 + j, y, c)
    def ayak(y, s):
        f = (y - ky) / (tb - ky)
        return (21 + (10 - 21) * f) if s < 0 else (w - 22 + 11 * f)
    kat = [ky + 4, ky + 34, ky + 66, ky + 98]
    for a, b in zip(kat, kat[1:]):
        t.cizgi(ayak(a, -1), a, ayak(b, 1), b, G[1], 2)
        t.cizgi(ayak(a, 1), a, ayak(b, -1), b, G[2], 2)
        t.cizgi(ayak(b, -1), b, ayak(b, 1), b, G[2], 2)
    # merdiven: alt basamaklar kopuk
    for y in range(ky, tb - 26):
        t.nokta(w // 2 - 5, y, G[2])
        t.nokta(w // 2 + 5, y, G[1])
        if y % 6 == 0 and y % 42:
            t.cizgi(w // 2 - 5, y, w // 2 + 5, y, G[3])
    # kabin
    t.kutu(8, ky, w - 16, 4, G[2])
    t.kutu(8, ky, w - 16, 1, G[4])
    t.kutu(8, ky + 3, w - 16, 1, G[0])
    for x in range(13, w - 13):
        for y in range(18, ky):
            if y > 33:
                c = G[[3, 2, 2, 1][(x - 13) % 4 if (x - 13) % 8 else 0]] if y > 34 else G[4]
            elif x < 17 or x > w - 18 or w // 2 - 2 <= x < w // 2 + 2:
                c = G[2]
            else:
                c = GO[1] if y < 24 else GO[2]
            t.nokta(x, y, c)
    for y in range(6, 20):                                                 # kırma çatı
        u = 5 + (y - 6) * 1.95
        for x in range(int(w / 2 - u), int(w / 2 + u)):
            c = P[2 if x < w / 2 else 1] if (x + y) % 6 else P[0]
            if y > 17:
                c = G[0]
            if r.random() < 0.09:
                c = P[3]
            t.nokta(x, y, c)
    for x in range(4, 12):                                                 # korkuluk ucu
        t.nokta(x, ky - 9, G[2])
        t.nokta(w - 1 - x, ky - 9, G[2])
    for x in (4, w - 5):
        for y in range(ky - 10, ky + 2):
            t.nokta(x, y, G[1])
    t.cizgi(4, ky, 12, ky, G[2], 2)
    t.cizgi(w - 12, ky, w - 4, ky, G[2], 2)
    t.cizgi(w // 2, 6, w // 2, 0, M[2])
    egrelti(t, 12, tb, 13, r, C_[1:5], 6)
    egrelti(t, w - 13, tb, 15, r, C_[1:5], 6)
    dip(t, r, 6)


# --- Kaynak yerleri: dolu, yarı, boş ---
def halka(t, cx, cy, rx, ry):
    """Açık renkli kesit ve yaş halkası."""
    for yy in range(-int(ry) - 1, int(ry) + 2):
        for xx in range(-int(rx) - 1, int(rx) + 2):
            d = math.hypot(xx / rx, yy / ry)
            if d < 1.04:
                t.nokta(cx + xx, cy + yy, G[1] if d > 0.84 else (A_[4] if d > 0.55 else (G[4] if d > 0.3 else A_[4])))


def odun_cam(t, r, i):
    """Devrik çam: kök tablası havada; gövde soldan kesilerek kısalır, sonunda kök ve kütük kalır."""
    w, tb = t.w, t.h - 1
    kx = w - 24
    son = [8, 56, kx - 9][i]
    n = gurultu(w, 24, 4, r)
    for x in range(son, kx):
        f = (kx - x) / (kx - 8)
        k = 17 - 5 * f
        ust = tb - 1 - k
        for y in range(int(k) + 1):
            g = y / k
            v = 0.92 - g * 0.85 + (n[min(23, y), x // 3] - 0.5) * 0.5
            c = G[max(0, min(4, int(v * 4.6)))]
            if g < 0.3 and n[(y * 3) % 24, x // 2] > 0.6:
                c = C_[4 if y == 0 else 3]
            t.nokta(x, ust + y, c)
    k = 17 - 5 * (kx - son) / (kx - 8)
    if i < 2:
        halka(t, son, tb - 1 - k / 2, 4.2, k / 2)
    else:
        halka(t, son, tb - 1 - k / 2, 4.4, k / 2)
    # kök tablası: toprak yumrusu ve ışınsal kökler
    for yy in range(-31, 1):
        for xx in range(-9, 13):
            if math.hypot(xx / 10.5, (yy + 15) / 16) < 1 + r.uniform(-0.1, 0.1):
                t.nokta(kx + xx, tb + yy, T[4 if xx < -3 and yy < -8 else (3 if xx < 3 else 2)])
    for a, u in ((-0.9, 13), (-0.45, 17), (0.0, 16), (0.45, 18), (0.95, 17), (1.4, 15), (1.9, 12)):
        px, py, q = float(kx + 2), float(tb - 16), a
        for k_ in range(u):
            q += 0.035 * (1 if a > 0.2 else -1)
            px += math.sin(q)
            py -= math.cos(q)
            if py < tb:
                t.kutu(px, py, 2 if k_ < u * 0.6 else 1, 2 if k_ < u * 0.4 else 1, G[3 if a < 0.2 else (2 if a < 1 else 1)])
    if i == 0:                                                             # budanmış dallar, kuru iğneler
        for bx, u in ((24, 13), (45, 18), (70, 12)):
            for k_ in range(u):
                t.kutu(bx - k_ * 0.5, tb - 14 - k_ * 0.85, 2, 2, G[2 if k_ % 4 else 1])
        for bx, by, rr in ((17, 27, 7), (36, 31, 8), (60, 26, 6)):
            kume(t, bx, tb - by, rr * 1.3, rr * 0.6, [K[1], A_[1], A_[2], A_[3]], r)
    if i == 1:                                                             # kesilmiş takozlar
        for bx, rr in ((14, 5.6), (27, 5.6), (20, 5.2)):
            halka(t, bx, tb - 5 - (9 if bx == 20 else 0), rr, rr * 0.92)
    if i < 2:                                                              # balta
        bx = son + 20
        t.cizgi(bx, tb - 17 + i, bx + 11, tb - 29 + i, A_[3], 2)
        t.kutu(bx - 3, tb - 19 + i, 6, 4, M[4])
        t.kutu(bx - 3, tb - 16 + i, 6, 1, M[2])
    else:
        for _ in range(26):
            t.nokta(r.randint(8, kx - 10), tb - r.randint(0, 1), r.choice((G[4], G[3], A_[3])))
    egrelti(t, w - 8, tb, 13, r, C_[1:5], 5)
    dip(t, r, 8, (3, 7))


def odun_kirik(t, r, i):
    """Fırtınada kırılmış gövde: tepesi yana sarkar, kırığı parlak kıymık; sonunda kısa kütük."""
    tb = t.h - 1
    x0 = 34
    b = [78, 78, 13][i]
    dev(t, x0, tb, tb - b, 15, r, None, 0.0, 0.4 if i < 2 else 0.2)
    if i < 2:
        for j in range(-7, 6):                                             # kıymıklı kırık
            u = r.randint(2, 11) + (6 if abs(j + 2) < 3 else 0)
            for q in range(u):
                t.nokta(x0 + j, tb - b - q, A_[4] if j < 0 else (G[4] if q % 3 else A_[3]))
        for q, s in ((34, -1), (56, 1)):
            kirik_dal(t, x0 + s * 6, tb - q, s, 13, r)
    else:
        for j in range(-8, 8):
            t.kutu(x0 + j, tb - b - 2, 1, 3, A_[4] if j % 3 else G[4])
        for _ in range(24):
            t.nokta(r.randint(12, t.w - 14), tb - r.randint(0, 1), r.choice((G[4], G[3], A_[3])))
    if i == 0:                                                             # sarkan tepe: yere kadar iner
        for k in range(82):
            f = k / 82
            x, y = x0 + 3 + k * 0.62, tb - 80 + k * 0.96
            kal = 9 - 5 * f
            for j in range(int(kal)):
                t.nokta(x + j, y, G[3 if j < kal * 0.25 else (2 if j < kal * 0.6 else 1)] if r.random() > 0.1 else C_[3])
            if k > 14 and k % 9 == 4:
                for s in (-1, 1):
                    u = int(20 * (1 - f * 0.4) * r.uniform(0.7, 1.1))
                    for q in range(u):
                        yy = y + q * 0.35 + (q / u) ** 2 * 5
                        if yy < tb:
                            t.nokta(x + kal / 2 + s * q, yy, G[2 if s < 0 else 1])
                            for z in range(r.randint(1, 4)):
                                t.nokta(x + kal / 2 + s * q, min(tb, yy + z), r.choice((C_[2], C_[3], A_[1], A_[2])))
    if i == 1:
        for bx, by in ((58, 0), (70, 0), (82, 0), (64, 9), (76, 9)):
            halka(t, bx, tb - 5 - by, 5.6, 5)
    if i < 2:
        for yy in range(-8, 7):                                            # soyulmuş kabuk işareti
            for xx in range(-4, 2):
                if abs(yy) < 8 - (xx + 4) * 0.8:
                    t.nokta(x0 + xx, tb - 21 + yy, G[4] if xx < 0 else G[3])
    dip(t, r, 7)


def odun_istif(t, r, i):
    """Kesimden kalan tomruk istifi: kazıklar arasında uçları görünen kütükler; boşalınca kızak ve kazıklar kalır."""
    w, tb = t.w, t.h - 1
    t.kutu(6, tb - 3, w - 12, 3, G[1])
    t.kutu(6, tb - 3, w - 12, 1, G[2])
    rr = 6
    sira = [(5, 4, 3), (4, 0, 0), (0, 0, 0)][i]
    for s, n in enumerate(sira):
        x0 = 15 + s * rr + (0 if i == 0 else 4)
        for k in range(n):
            halka(t, x0 + k * (rr * 2) - (0 if s else 0), tb - 9 - s * 10, rr + 0.1, rr - 0.3)
    if i == 1:
        halka(t, 33, tb - 19, rr, rr - 0.3)
    for x in (4, w - 8):
        for y in range(36 if i < 2 else 30):
            for j, c in enumerate((G[3], G[2], G[1], G[0])):
                t.nokta(x + j + (y * 0.05 if x > w / 2 else -y * 0.03), tb - y, c)
    if i == 2:
        for _ in range(30):
            t.nokta(r.randint(10, w - 12), tb - r.randint(3, 5), r.choice((G[4], G[3], A_[3], K[2])))
        t.cizgi(20, tb - 4, 40, tb - 6, G[2], 2)
    dip(t, r, 6, (4, 8))


def yiyecek_mantar(t, r, i):
    """Mantar basmış çürük kütük: turuncu mantar kümeleri ve kütükte raf mantarı."""
    w, tb = t.w, t.h - 1
    for x in range(20, 46):                                                # kütük
        b = 25 + (4 if x < 26 else 0) - (x - 20) * 0.12 + (2 if x % 5 == 0 else 0)
        yay = max(0, 5 - (min(x - 20, 45 - x)))
        for y in range(int(b)):
            g = (x - 20) / 26
            c = G[3 if g < 0.18 else (2 if g < 0.5 else (1 if g < 0.85 else 0))]
            if r.random() < 0.15:
                c = G[1]
            if y > b - 4 and r.random() < 0.8:
                c = C_[4 if y > b - 2 else 3]
            t.nokta(x, tb - y, c)
        if yay:
            t.kutu(x + (-yay if x < 33 else yay), tb - 1, 2, 2, G[1])
    KR = AILE['kumas']

    def mantar(x, y, u, boy):
        for q in range(boy):
            for j in range(3):
                t.nokta(x - 1 + j, y - q, KR[3 if j < 2 else 1])
        for q in range(5):                                                 # şapka: beş satır, üstü dar
            uu = [u, u + 1, u, u - 1, u - 3][q]
            for xx in range(-uu, uu + 1):
                k = 4 if xx < uu * 0.1 and q > 1 else (3 if q else 2)
                t.nokta(x + xx, y - boy - q, K[k])
        t.kutu(x - 2, y - boy - 3, 2, 1, K[5])
    raf = [((20, 13), (21, 20), (45, 12), (45, 18)), ((45, 12),), ()][i]
    for x, y in raf:
        s = -1 if x < 33 else 1
        for q in range(8):
            t.nokta(x + s * q, tb - y, K[5 if q > 5 else 4])
            t.nokta(x + s * min(q, 7), tb - y + 1, K[3])
            if q < 5:
                t.nokta(x + s * q, tb - y + 2, K[2])
    yer = [((11, 5, 8), (5, 3, 4), (52, 5, 9), (60, 4, 5), (36, 4, 5)), ((5, 3, 4), (60, 4, 5)), ()][i]
    for x, u, b in yer:
        mantar(x, tb - 1, u, b)
    if i:                                                                  # koparılmış saplar
        for x in (11, 36, 52) if i == 1 else (5, 11, 36, 52, 60):
            t.kutu(x - 1, tb - 3, 3, 3, KR[2])
    if i == 2:
        egrelti(t, 30, tb, 9, r, C_[1:5], 4)
    dip(t, r, 7, (3, 6))


def yiyecek_kusburnu(t, r, i):
    """Kuşburnu: kavisli uzun sürgünler, dolu iken kırmızı meyve salkımları."""
    w, h = t.w, t.h
    cali(t, w / 2, h, w * 0.7, h * 0.5, [C_[1], C_[2], O[2], O[3], O[4]] if i < 2 else [C_[1], C_[2], O[1], O[2]], r)
    q = random.Random(17)
    uc = []
    for a, u in ((-1.0, 27), (-0.62, 32), (-0.25, 33), (0.12, 34), (0.5, 33), (0.85, 30), (1.15, 26)):
        px, py, ac = w / 2 + a * 6, h - 4.0, a * 0.35
        for k in range(u):
            ac += a * 0.052
            px += math.sin(ac)
            py -= math.cos(ac)
            t.nokta(px, py, K[1] if k % 5 else G[3])
            if k > 7 and k % 3 == 0 and (i < 2 or q.random() < 0.5):
                s = q.choice((-1, 1))
                t.kutu(px + s * 1.5, py + q.randint(-1, 1), 2, 2, q.choice((O[2], O[3], C_[3], O[4])))
            if k > 9 and k % 4 == 1:
                uc.append((px, py))
    q.shuffle(uc)
    for px, py in uc[:[24, 8, 0][i]]:
        t.kutu(px, py + 1, 3, 3, K[3])
        t.nokta(px, py + 1, K[5])
        t.nokta(px + 2, py + 3, K[1])
        t.nokta(px, py + 3, K[2])
    dip(t, r, 7)


def yiyecek_aski(t, r, i):
    """Avcının kurutma askısı: iki çatal kazık, sırıkta dizili balık ve et; boşalınca çıplak sırık ve kancalar."""
    w, tb = t.w, t.h - 1
    for x in (9, w - 12):
        for s in (-1, 1):
            t.cizgi(x + 1 + s * 7, tb, x + 1 - s * 3, tb - 41, G[2 if s < 0 else 1], 2)
    t.cizgi(3, tb - 36, w - 4, tb - 35, G[3], 2)
    t.cizgi(3, tb - 34, w - 4, tb - 33, G[1])
    t.cizgi(12, tb - 16, w - 12, tb - 16, G[1], 2)
    R = [K[1], K[2], K[3]]
    for n, x in enumerate(range(17, w - 15, 7)):
        t.cizgi(x + 1, tb - 34, x + 1, tb - 31, AILE['kumas'][2])
        if i == 2 or (i == 1 and n % 3 != 1):
            t.nokta(x + 2, tb - 30, M[3])
            continue
        if n % 2:                                                          # balık: kuyruktan asılı
            for y in range(15):
                u = [1, 2, 1, 1, 2, 2, 3, 3, 3, 3, 3, 2, 2, 1, 1][y]
                for q in range(-u + 1, u + 1):
                    t.nokta(x + 1 + q, tb - 31 + y, AILE['amber'][4] if q < 0 else (AILE['amber'][3] if q < u else AILE['amber'][1]))
            t.nokta(x + 1, tb - 19, GO[0])
        else:                                                              # et şeridi
            for y in range(13 + n % 3):
                for q in range(5):
                    t.nokta(x - 1 + q + (y > 7), tb - 31 + y, R[2 if q == 0 else (1 if q < 3 else 0)] if (y + q) % 6 else K[4])
    for x in range(w // 2 - 7, w // 2 + 8):                                # altında isli kül
        t.kutu(x, tb - 1, 1, 2, GO[1 if x % 3 else 2])
    for x in (w // 2 - 9, w // 2 + 9):
        tas(t, x, t.h, 7, 4, r)
    dip(t, r, 9, (3, 7))


def metal_traktor(t, r, i):
    """Kesim sahasında kalmış tomruk traktörü: iri arka teker, vinç, egzoz; söküldükçe şasiye iner."""
    w, tb = t.w, t.h - 1
    n = gurultu(w, t.h, 6, r)
    def boya(x, y, v):
        k = max(1, min(4, int(1 + v * 3.6)))
        return M[max(1, k - 1)] if n[int(y) % t.h, int(x) % w] > 0.6 else P[max(1, k - (n[int(y) % t.h, int(x) % w] > 0.42))]
    # şasi
    for x in range(14, 92):
        for y in range(6):
            t.nokta(x, tb - 17 + y, P[1] if y else P[2])
    if i < 2:                                                              # motor kaputu
        for x in range(54, 90):
            u = 17 - max(0, (x - 82)) * 0.5
            for y in range(int(u)):
                yy = tb - 17 - y
                if i == 1 and x > 58 and y > 3:
                    continue
                c = boya(x, yy, 0.35 + 0.6 * y / u)
                if 4 < y < 12 and x % 5 == 0 and x > 62:
                    c = GO[1]
                if y >= u - 1:
                    c = P[4]
                t.nokta(x, yy, c)
        if i == 1:                                                         # açıkta motor
            for x in range(61, 86):
                for y in range(8 + (x % 7 < 4) * 3):
                    t.nokta(x, tb - 21 - y, M[[1, 2, 3, 2][x % 4]] if y < 9 else M[1])
        for y in range(16):                                                # egzoz
            t.kutu(70, tb - 34 - y, 3, 1, M[2] if y % 5 else P[2])
        t.kutu(69, tb - 50, 5, 2, M[1])
    # kabin
    if i < 2:
        for x in range(28, 56):
            for y in range(30):
                kn = x < 31 or x > 52 or y > 26 or (39 <= x < 41 and y > 9)
                if y < 9 or kn:
                    t.nokta(x, tb - 18 - y, boya(x, tb - 18 - y, 0.3 + 0.5 * y / 30) if y != 28 else P[4])
                else:
                    t.nokta(x, tb - 18 - y, GO[1] if (i or (x + y) % 13 > 2) else M[3])
        t.kutu(26, tb - 48, 32, 3, P[2])
        t.kutu(26, tb - 48, 32, 1, P[4])
    else:
        for x in (29, 53):
            t.kutu(x, tb - 30, 2, 13, P[2])
        t.kutu(34, tb - 24, 10, 2, GO[1])
        t.kutu(34, tb - 32, 2, 9, GO[1])
    # vinç ve çelik halat
    if i == 0:
        for x in range(8, 24):
            for y in range(13):
                t.nokta(x, tb - 18 - y, M[[4, 3, 2, 1][min(3, y // 3)]] if x % 3 else M[2])
        t.cizgi(9, tb - 30, 2, tb - 44, P[3], 3)
        t.cizgi(2, tb - 43, 1, tb - 12, M[1])
        t.cizgi(1, tb - 12, 4, tb - 9, M[3], 2)
    def teker(cx, rr, var):
        for yy in range(-rr - 1, rr + 2):
            for xx in range(-rr - 1, rr + 2):
                d = math.hypot(xx, yy)
                if d < rr + 0.4 and yy < rr:
                    if d > rr * 0.62:
                        if not var:
                            continue
                        dis = int(math.atan2(yy, xx) * rr / 3.2) % 2
                        c = GO[0] if d > rr - 1 and dis else (S_[0] if xx + yy < 0 else GO[1])
                    else:
                        c = P[3] if xx + yy < -rr * 0.25 else P[2]
                        if d < rr * 0.2:
                            c = M[1]
                    t.nokta(cx + xx, tb - rr + 1 + yy, c)
    teker(36, 15, i < 2)
    teker(80, 9, i == 0)
    if i:
        t.kutu(74, tb - 8, 12, 3, G[2])                                    # takoz
        t.kutu(76, tb - 4, 8, 4, G[1])
    if i == 2:
        kume(t, 60, tb - 17, 14, 4, C_[1:5], r)
    kume(t, 95, tb - 5, 7, 6, C_[1:5], r)
    egrelti(t, 14, tb, 12, r, C_[1:5], 6)
    egrelti(t, 58, tb, 11, r, C_[1:5], 6)
    dip(t, r, 5, (4, 10))


URET = {
    'uzak': uzak, 'orman_uzak': orman_uzak, 'orman_orta': orman_orta, 'orman_yakin': orman_yakin, 'sis': sis,
    'zemin': zemin, 'zemin_ot': zemin_ot, 'on_plan': on_plan,
    'sus_egrelti_a': lambda: tek(46, 24, sus_egrelti(C_[1:6], 20), 301), 'sus_egrelti_b': lambda: tek(40, 21, sus_egrelti(A_[0:5], 17), 302),
    'sus_fidan_a': lambda: tek(44, 72, sus_fidan(68), 303), 'sus_fidan_b': lambda: tek(34, 46, sus_fidan(42), 304),
    'sus_kaya': lambda: tek(56, 30, sus_kaya, 305), 'sus_devrik': lambda: tek(112, 26, sus_devrik, 306),
    'sus_pano': lambda: tek(46, 52, sus_pano, 307), 'sus_ates': lambda: tek(62, 14, sus_ates, 308),
    'sus_kulube': lambda: tek(130, 100, sus_kulube, 309), 'sus_kule': lambda: tek(72, 168, sus_kule, 310),
    'kaynak_odun_a': lambda: uc_kare(126, 46, odun_cam, 321, 11), 'kaynak_odun_b': lambda: uc_kare(104, 104, odun_kirik, 322, 8),
    'kaynak_odun_c': lambda: uc_kare(84, 42, odun_istif, 323, 7),
    'kaynak_yiyecek_a': lambda: uc_kare(66, 34, yiyecek_mantar, 324, 9), 'kaynak_yiyecek_b': lambda: uc_kare(66, 40, yiyecek_kusburnu, 325, 9),
    'kaynak_yiyecek_c': lambda: uc_kare(70, 46, yiyecek_aski, 326, 7),
    'kaynak_metal_a': lambda: uc_kare(104, 56, metal_traktor, 327, 10),
}

if __name__ == '__main__':
    calistir('orman', URET)
