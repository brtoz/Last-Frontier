#!/usr/bin/env python3
"""Şehir Merkezi'nin özgün çizimleri: çökmüş kuleler, asılı kablolar, duman, çatlak asfalt.
Kullanım: python3 tools/art/ortam/sehir.py [ad ...]     (adsız: hepsi)"""
import math
import random

from ortam_cizim import (BAYER, W, Tuval, agac, cali, calistir, gurultu, kume, ot, sirt_cizgisi, tas, tek, uc_kare)
from yapi import (A_, ALARM, G, GO, K, KM, L_, M, O, P, S_, T, araba_govde, ayak_otu, beton, boru, el_arabasi, isik, kablo, kule, kutu3,
                  masa, moloz, pus_direk, teker, varil)
from yeralti import siper

KUM = [T[2], T[3], T[4], T[5], T[6]]                                       # sıvalı cephe: dünyanın toprak ailesi


# --- Derinlik katmanları ---
def uzak():
    """Pusun içinde iki sıra kırık kule silueti ve yükselen duman."""
    r = random.Random(801)
    h = 236
    t = Tuval(W, h, True)
    for x, y0, y1, g in ((186, 120, 4, 26), (610, 150, 2, 34), (905, 140, 20, 22)):
        pus_direk(t, x, y0, y1, 4, g, (S_[3], S_[4]), r, 0.45)
    arka = [S_[2], S_[3], S_[3], S_[3], S_[3]]
    on = [S_[1], S_[2], S_[2], S_[2], S_[3]]
    x = 0
    while x < W - 8:
        w = r.randint(26, 52)
        b = int(66 + 84 * abs(math.sin(x * 0.0092 + 0.4)) + r.uniform(-14, 18))
        kule(t, x, h, w, b, arka, r, (6, 8), 0, 0)
        x += w + r.randint(-6, 12)
    # tepesi kırık en uzun kule ve ona yaslanan
    kule(t, 300, h, 54, 222, on, r, (6, 8), 0, 2)
    kule(t, 372, h, 40, 168, on, r, (6, 8), -0.20, 1)
    kule(t, 742, h, 60, 188, on, r, (7, 8), 0.0, 2)
    x = 10
    while x < W - 20:
        w = r.randint(30, 58)
        b = int(44 + 46 * abs(math.sin(x * 0.0123 + 2)) + r.uniform(-8, 12))
        kule(t, x, h, w, b, on, r, (6, 8), 0, 1 if r.random() < 0.4 else 0)
        x += w + r.randint(4, 26)
    return t


def kuleler():
    """Orta uzak: çöken gökdelenler, yarım vinç, binalar arasında sarkan kablolar."""
    r = random.Random(802)
    h = 262
    t = Tuval(W, h, True)
    tas_ = [S_[0], S_[1], S_[2], S_[3], S_[4]]
    sic = [T[1], T[3], T[4], T[5], T[6]]
    for x, y0, g in ((236, 214, 34), (656, 206, 44)):                      # yanan sokaklardan duman
        pus_direk(t, x, y0, 6, 7, g, (S_[1], S_[2]), r, 0.42)
    kule(t, 24, h, 74, 196, tas_, r, (8, 11), 0, 2, 0)
    kule(t, 122, h, 52, 128, sic, r, (8, 11), 0, 1, 1)
    kule(t, 262, h, 84, 246, tas_, r, (9, 12), 0, 3, 0)
    kule(t, 420, h, 56, 172, sic, r, (8, 11), -0.24, 2, 0)                 # komşusuna yaslanan
    kule(t, 566, h, 64, 116, tas_, r, (8, 11), 0, 1, 1)
    kule(t, 688, h, 90, 210, sic, r, (9, 12), 0, 3, 0)
    kule(t, 848, h, 58, 152, tas_, r, (8, 11), 0.05, 2, 1)
    kule(t, 938, h, 62, 98, sic, r, (8, 11), 0, 1, 0)
    # yarım kalmış vinç
    x0, y0 = 536, h - 212
    for y in range(y0, h):
        t.nokta(x0, y, P[1])
        t.nokta(x0 + 7, y, P[1])
        k = (y - y0) % 14
        t.nokta(x0 + (k if k < 7 else 14 - k), y, P[2])
    t.cizgi(x0 - 26, y0 + 9, x0 + 94, y0 - 4, P[1], 2)
    t.cizgi(x0 - 26, y0 + 4, x0 + 3, y0 - 14, P[1])
    t.cizgi(x0 + 3, y0 - 14, x0 + 90, y0 - 6, P[1])
    t.cizgi(x0 + 3, y0 - 14, x0 + 3, y0, P[1], 2)
    t.kutu(x0 - 28, y0 + 6, 12, 10, P[1])
    t.cizgi(x0 + 70, y0, x0 + 70, y0 + 62, P[0])
    t.kutu(x0 + 67, y0 + 62, 7, 4, P[1])
    for a, ya, b, yb, s in ((96, 108, 264, 74, 20), (172, 164, 262, 140, 14), (344, 76, 390, 126, 8), (344, 60, 536, 56, 34), (628, 154, 690, 96, 16),
                            (776, 100, 852, 122, 22), (908, 146, 1048, 82, 20), (346, 120, 566, 158, 30)):
        kablo(t, a, ya, b, yb, s, S_[0])
    for x in range(0, W, 13):                                              # dipte yıkıntı ve ağaç kümeleri
        z = r.random()
        if z < 0.5:
            moloz(t, x, h, r.randint(26, 60), r.randint(10, 26), r, tas_, z < 0.2)
        elif z < 0.75:
            kume(t, x, h - 8, 13, 10, [O[0], O[1], O[2]] if z < 0.65 else K[0:3], r)
    return t


def sokak():
    """Orta: cadde cepheleri; balkonlar, sönük tabelalar, yarısı çökmüş apartman, arada boşluk."""
    r = random.Random(803)
    h = 244
    t = Tuval(W, h, True)
    tb = h - 16

    def cephe(x, w, kat, renk, kirik, dukkan=True):
        ky, b = 27, kat * 27 + 30
        ust, y = [], 0.0
        for xx in range(w):                                                # `kirik`: sağdan ya da soldan çöken tepe
            f = xx / w if kirik > 0 else 1 - xx / w
            hedef = abs(kirik) * b * max(0, f - 0.45) / 0.55
            y += (hedef - y) * 0.3 if r.random() < 0.35 else 0
            ust.append(y + (r.random() * 3 if hedef > 2 else 0))
        g = gurultu(w, b, 15, r)
        for yy in range(b):
            for xx in range(w):
                if yy < ust[xx]:
                    continue
                k = 2
                if g[yy, xx] > 0.76:
                    k = 1
                elif g[yy, xx] < 0.12:
                    k = 3
                if xx < 2:
                    k = 4
                elif xx > w - 7:
                    k = 1
                if yy < ust[xx] + 2:
                    k = 4
                if kirik and ust[xx] > 6 and yy < ust[xx] + 20:            # açılan kat: döşeme ve karanlık
                    k = 3 if (yy % ky) in (0, 1) else 0
                t.nokta(x + xx, tb - b + yy, renk[k])
        for q in range(kat):
            y0 = tb - b + 8 + q * ky
            n = max(1, (w - 12) // 25)
            for j in range(n):
                px = x + 9 + j * ((w - 14) // n)
                if ust[min(w - 1, px - x + 7)] > y0 - (tb - b) - 3:
                    continue
                t.kutu(px - 1, y0 - 1, 14, 18, renk[1])
                t.kutu(px, y0, 12, 16, renk[0])
                z = r.random()
                if z < 0.25:                                               # perde, tahta
                    t.kutu(px, y0, 5, 13, KM[1])
                elif z < 0.42:
                    for e in (2, 8):
                        t.cizgi(px - 1, y0 + e, px + 12, y0 + e + 3, G[2], 2)
                elif z < 0.5:
                    t.kutu(px + 1, y0 + 1, 3, 7, renk[3])
                t.kutu(px - 2, y0 + 17, 16, 2, renk[4])
                if (j + q) % 3 == 0 and z > 0.4:                           # balkon
                    t.kutu(px - 5, y0 + 17, 23, 3, renk[3])
                    t.kutu(px - 5, y0 + 20, 23, 1, renk[0])
                    for e in range(0, 23, 3):
                        t.kutu(px - 5 + e, y0 + 9, 1, 8, renk[0])
                    t.kutu(px - 5, y0 + 8, 23, 1, renk[1])
        if dukkan:                                                         # zemin kat: kepenk, tente, boş tabela
            t.kutu(x, tb - 34, w, 3, renk[4])
            t.kutu(x, tb - 31, w, 2, renk[0])
            px = x + 6
            while px < x + w - 26:
                gen = r.randint(24, 38)
                gen = min(gen, x + w - 6 - px)
                t.kutu(px, tb - 27, gen, 28, renk[0])
                if r.random() < 0.55:
                    for e in range(0, 20, 3):
                        t.kutu(px, tb - 27 + e, gen, 1, M[1])
                    t.kutu(px, tb - 29, gen, 2, M[2])
                else:
                    c = r.choice((P[1], O[1], K[1]))
                    for e in range(gen + 4):
                        t.kutu(px - 2 + e, tb - 29 + (e % 9) // 5, 1, 7, c if (e // 5) % 2 else KM[1])
                px += gen + 7
    sic = [T[1], T[3], T[4], T[5], T[6]]
    tug = [T[0], P[0], P[1], P[1], P[2]]
    gri = [S_[0], S_[1], S_[2], S_[3], S_[4]]
    cephe(22, 118, 4, sic, 0.62)
    cephe(146, 76, 2, tug, -0.5)
    cephe(388, 132, 5, gri, -0.72)
    cephe(526, 70, 3, sic, 0)
    cephe(752, 104, 3, tug, 0.7)
    cephe(866, 98, 4, gri, 0.35)
    for x, b, k, y in ((300, 128, 6, K), (672, 142, 7, None), (712, 96, 4, A_)):
        agac(t, x, tb + 3, b, k, r, y[:5] if y else None, 0.6)
    for x, w_, hh in ((250, 70, 24), (336, 84, 32), (640, 90, 26), (838, 60, 30), (992, 84, 30), (118, 70, 28), (430, 60, 20)):
        moloz(t, x, tb + 3, w_, hh, r, gri)
    kablo(t, 96, tb - 116, 404, tb - 88, 34, GO[1])
    kablo(t, 590, tb - 92, 760, tb - 74, 28, GO[1])
    kablo(t, 594, tb - 84, 700, tb - 20, 14, GO[1])
    for x in range(0, W, 8):
        if r.random() < 0.6:
            kume(t, x, tb + 4, 9, r.uniform(4, 9), [G[0], O[0], O[1], O[2]] if r.random() < 0.75 else K[0:4], r)
    for x in range(W):
        for y in range(tb + 1, h):
            t.nokta(x, y, S_[0])
    return t


def yakin():
    """Yakın: eğik sokak lambaları ve telleri, trafik ışığı, kırık duvar, çıplak ağaç; çoğu boşluk."""
    r = random.Random(804)
    h = 252
    t = Tuval(W, h, True)
    tb = h - 8

    def direk(x, b, e, kol):
        for i in range(b):
            for j, c in enumerate((M[3], M[2], M[1], M[0])):
                t.nokta(x + j + i * e, tb - i, c)
        tx, ty = x + b * e, tb - b
        t.kutu(x - 2, tb - 11, 9, 12, M[1])
        t.kutu(x - 2, tb - 11, 2, 12, M[3])
        for i in range(kol):
            t.kutu(tx + i, ty - 3 * math.sin(i / kol * 1.6), 1, 3, M[2])
        t.kutu(tx + kol - 2, ty - 4, 14, 3, M[1])
        t.kutu(tx + kol, ty - 1, 10, 2, S_[4])
        return tx, ty
    p = [direk(96, 176, 0.03, 24), direk(438, 186, -0.05, 22), direk(782, 160, 0.10, 20)]
    for i in range(3):
        (xa, ya), (xb, yb) = p[i], p[(i + 1) % 3]
        if xb < xa:
            xb += W
        kablo(t, xa, ya + 16, xb, yb + 16, 34, GO[1])
        kablo(t, xa, ya + 28, xb, yb + 24, 46 if i != 1 else 74, GO[1])
    for x, u in ((262, 58), (286, 34), (610, 76), (938, 44)):              # tele takılmış bez, sarkan uç
        y0 = 118
        while y0 < 236 and not t.dolu(x, y0):
            y0 += 1
        kablo(t, x, y0, x + 6, y0 + u, 0, GO[1])
        for yy in range(12):
            for xx in range(7):
                t.nokta(x - 3 + xx + math.sin(yy * 0.5), y0 + yy, KM[1] if xx < 4 else KM[0])
    # trafik ışığı (sönük)
    x = 620
    t.kutu(x, tb - 104, 4, 105, M[1])
    t.kutu(x, tb - 104, 1, 105, M[3])
    t.kutu(x - 42, tb - 106, 46, 3, M[1])
    for q in (-44, -18):
        kutu3(t, x + q, tb - 107, 11, 27, M, 0)
        for k, c in enumerate((K[1], A_[1], O[2])):
            t.kutu(x + q + 3, tb - 104 + k * 8, 5, 5, c)
    # kırık duvar parçaları
    for x0, w_, b in ((196, 92, 46), (520, 64, 38), (884, 112, 54)):
        g = [b * (0.55 + 0.45 * abs(math.sin(i * 0.045 + x0))) - (r.random() * 3) for i in range(w_)]
        nn = gurultu(w_, 60, 15, r)
        for i in range(w_):
            for y in range(int(g[i])):
                s = y // 6
                der = y % 6 == 0 or (i + (6 if s % 2 else 0)) % 13 == 0
                siva = nn[y, i] > 0.5
                c = S_[2] if siva else (P[0] if der else P[1])
                if y > g[i] - 2:
                    c = S_[3] if siva else P[2]
                elif i < 2:
                    c = S_[3]
                t.nokta(x0 + i, tb - y, c)
        moloz(t, x0 + w_ * 0.8, tb + 2, 54, 18, r)
    agac(t, 356, tb, 158, 8, r, None)
    agac(t, 700, tb, 118, 6, r, K[:5], 0.55)
    for x, w_, hh, pal in ((40, 56, 18, O[:5]), (330, 66, 20, O[:5]), (470, 44, 14, A_[:4]), (724, 60, 20, K[:5]), (842, 50, 16, O[:5])):
        cali(t, x, tb + 2, w_, hh, pal, r)
    for x in range(0, W, 4):
        if r.random() < 0.55:
            ot(t, x, tb + 3, r.uniform(4, 9), [O[0], O[1], O[2], O[3]], r, 3, 4)
    for x in range(W):
        for y in range(tb + 1, h):
            t.nokta(x, y, S_[0])
    return t


# --- Zemin ve ön plan ---
def zemin():
    """Çatlak asfalt: silik şerit, rögar, ot bürümüş yarık; altında mıcır, boru ve toprak."""
    r = random.Random(806)
    h = 120
    t = Tuval(W, h, True)
    ust = gurultu(W, 2, 40, r, True)[0]
    n1, n2 = gurultu(W, h, 24, r, True), gurultu(W, h, 5, r, True)
    asf = [S_[0], S_[0], S_[1], S_[1], S_[2]]
    dip = [T[3], T[2], T[2], T[1], T[1], T[0]]
    for x in range(W):
        y0 = round(3 - 2.4 * max(0.0, ust[x] - 0.25))
        alt = 21 + 5 * (ust[x] - 0.5)
        for y in range(y0, h):
            d = y - y0
            if d < 2:
                c = S_[3] if ust[x] > 0.45 else S_[2]
            elif y < alt:
                v = 3.7 - d / 9 + (n1[y, x] - 0.5) * 1.7 + (BAYER[y % 4, x % 4] - 0.5) * 0.7
                c = asf[max(0, min(4, int(v)))]
            else:
                v = (y - alt) / 17 + (n1[y, x] - 0.5) * 1.8 + (BAYER[y % 4, x % 4] - 0.5) * 0.6
                c = dip[max(0, min(5, int(v)))]
            t.nokta(x, y, c)
    for a in range(20, W, 170):                                            # kesik yol çizgisi
        for x in range(a, a + 78):
            for y in (9, 10):
                if n2[y, x % W] > 0.40:
                    t.nokta(x, y, S_[4] if n2[y, x % W] > 0.6 else S_[3])
    for _ in range(20):                                                    # çatlak ve içinden çıkan ot
        x, y = r.randrange(W), 3
        for i in range(r.randint(10, 20)):
            x += r.choice((-1, 0, 1, 1))
            y += 1 if r.random() < 0.8 else 0
            t.nokta(x, y, GO[1])
            t.nokta(x + 1, y, S_[2])
    for x in (330, 850):                                                   # rögar ızgarası
        t.kutu(x, 5, 26, 5, GO[1])
        for k in range(0, 26, 4):
            t.kutu(x + k, 5, 2, 5, M[2])
    for _ in range(210):                                                   # mıcır
        x, y, w_ = r.randrange(W), int(21 + abs(r.gauss(0, 8))), r.randint(1, 4)
        t.kutu(x, y, w_, max(1, w_ // 2), S_[2] if y < 34 else S_[1])
    for _ in range(26):
        x, y, w_ = r.randrange(W), r.randint(36, 78), r.randint(4, 12)
        t.kutu(x, y, w_, max(2, w_ // 2), S_[1])
        t.kutu(x, y, w_, 1, S_[2] if y < 52 else S_[1])
    boru(t, 0, W, 47, 8, [T[0], P[0], P[0], P[0], P[1]], 90, r)
    for _ in range(90):                                                    # uçuşan yaprak ve kâğıt
        x, y = r.randrange(W), int(abs(r.gauss(0, 6))) + 4
        t.nokta(x, y, r.choice((K[2], K[3], A_[2], S_[4], S_[4])))
    return t


def zemin_ot():
    r = random.Random(807)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 70, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.45) * 0.6:
            ot(t, x, 11, r.uniform(3, 7), [O[1], O[2], O[2], O[3]], r, 3, 2)
    for _ in range(58):
        x, w_ = r.randrange(W), r.randint(2, 6)
        hh = max(1, w_ // 2)
        t.kutu(x, 12 - hh, w_, hh, S_[2])
        t.kutu(x, 12 - hh, w_ - 1, 1, S_[3])
    for _ in range(14):
        t.kutu(r.randrange(W), 11, 4, 1, S_[4])
    return t


def on_plan():
    """Koyu ön plan: kaldırım molozu, bükülmüş levha, filiz demiri, ot."""
    r = random.Random(808)
    h = 128
    t = Tuval(W, h, True)
    y0 = sirt_cizgisi(W, 95, 5, r, [(1, 0.6), (3, 0.5), (6, 0.3)])
    kumeler = ((286, 74), (846, 60))
    for x0, u in kumeler:
        for i in range(-u, u):
            y0[(x0 + i) % W] -= 26 * (1 - (abs(i) / u) ** 1.7)
    for x in range(W):
        for y in range(int(y0[x]), h):
            t.nokta(x, y, GO[1] if y - y0[x] < 3 + 6 * BAYER[y % 4, x % 4] else GO[0])
    for x0, u in kumeler:
        for _ in range(16):
            px = x0 + r.uniform(-0.9, 0.8) * u
            b, e, kal = r.randint(12, 26), r.uniform(-0.5, 0.5), r.randint(4, 9)
            for i in range(b):
                for j in range(kal):
                    t.nokta(px + i, y0[int(px) % W] + 3 - j + e * (i - b / 2), GO[2] if j == kal - 1 else (GO[1] if j > 1 else GO[0]))
        for _ in range(5):
            px, a = x0 + r.uniform(-0.6, 0.6) * u, r.uniform(-0.5, 0.5)
            py = y0[int(px) % W] + 2
            for i in range(r.randint(18, 30)):
                a += 0.04 * (1 if a > 0 else -1)
                px += math.sin(a)
                py -= math.cos(a)
                t.nokta(px, py, GO[1])
                t.nokta(px + 1, py, GO[0])
    x0 = 842                                                               # eğik yol levhası
    for i in range(46):
        t.kutu(x0 + i * 0.22, y0[x0] - i, 3, 1, GO[1])
    for y in range(17):
        for x in range(17):
            if abs(x - 8) + abs(y - 8) < 9:
                t.nokta(x0 + 3 + x, y0[x0] - 58 + y, GO[2] if abs(x - 8) + abs(y - 8) > 7 else GO[1])
    for x in range(0, W, 3):
        k = max(0.0, math.sin(math.tau * 3 * x / W + 0.6))
        if r.random() < 0.3 + 0.6 * k:
            ot(t, x, int(y0[x]) + 2, r.uniform(4, 8) + 9 * k * k, [GO[0], GO[1], GO[1], GO[2]], r, 3, 3)
    return t


def gecis():
    """Bölge sınırı: caddeye devrilmiş bina; katları üst üste, iki yana alçalır."""
    r = random.Random(809)
    w, h = 420, 226
    t = Tuval(w, h)
    tb = h - 3
    gri = [S_[0], S_[1], S_[2], S_[3], S_[4]]
    sic = [T[1], T[3], T[4], T[5], T[6]]
    kule(t, 128, tb, 84, 204, gri, r, (12, 17), 0, 3)
    kule(t, 214, tb, 96, 150, sic, r, (12, 17), 0, 2)
    kule(t, 66, tb, 66, 104, sic, r, (12, 17), 0, 2)
    kule(t, 300, tb, 50, 84, gri, r, (12, 17), 0.12, 1)
    for x0, y, u, a in ((40, tb - 40, 120, -0.42), (236, tb - 86, 140, 0.44), (150, tb - 64, 110, 0.20)):
        for i in range(u):                                                 # kayan döşemeler
            for j in range(8):
                t.nokta(x0 + i, y + a * i + j, S_[4] if j == 0 else (S_[2] if j < 4 else S_[1]))
    for x, u, b in ((80, 130, 44), (210, 230, 62), (330, 150, 46)):
        moloz(t, x, tb, u, b, r)
    for x in range(20, w - 20, 9):
        f = 1 - (abs(x - w / 2) / (w / 2 - 12)) ** 2.4
        kume(t, x, tb - 5 * f, 9, 3 + 7 * f, [O[0], O[1], O[2], O[3]] if r.random() < 0.7 else K[0:4], r)
        ot(t, x, tb, r.uniform(5, 11), O[0:4], r, 4, 4)
    return t


# --- Oyun düzlemi süsleri ---
def dukkan(t, r, tente, ad):
    """Yıkık dükkân cephesi; `ad` 'market' ya da 'karakol'."""
    w, h, tb = t.w, t.h, t.h - 1
    renk = [T[1], T[3], T[4], T[5], T[6]] if ad == 'market' else [S_[0], S_[1], S_[2], S_[3], S_[4]]
    g = gurultu(w, h, 14, r)
    ust, y = [], 0.0
    for x in range(w):
        f = x / w if ad == 'market' else 1 - x / w
        hedef = 24 * max(0, f - 0.6) / 0.4
        if r.random() < 0.3:
            y += (hedef - y) * 0.5 + r.uniform(-1.5, 1.5)
        ust.append(max(0, y))
    for yy in range(h):
        for x in range(w):
            if yy < ust[x]:
                continue
            k = 1 if g[yy, x] > 0.78 else (3 if g[yy, x] < 0.13 else 2)
            if yy < ust[x] + 2 or x < 2:
                k = 4
            elif x > w - 5:
                k = 1
            t.nokta(x, yy, renk[k])
    for q in range(3):                                                     # üst kat pencereleri
        px = 14 + q * 48
        if ust[min(w - 1, px + 10)] > 8:
            continue
        t.kutu(px - 1, 9, 24, 18, renk[1])
        t.kutu(px, 10, 22, 16, GO[0])
        t.kutu(px + 10, 10, 2, 16, renk[3])
        t.kutu(px - 2, 26, 26, 2, renk[4])
        if q != 1:
            t.cizgi(px - 1, 13, px + 22, 20, G[3], 3)
    t.kutu(0, 35, w, 3, renk[4])
    t.kutu(0, 38, w, 2, renk[0])
    y0 = 42
    if ad == 'market':
        # geniş vitrin: boş raflar, kırık cam
        t.kutu(8, y0, 88, tb - y0 - 5, GO[0])
        for x in range(12, 92, 27):
            for yy in (y0 + 12, y0 + 22):
                t.kutu(x, yy, 22, 1, M[1])
                for e in range(r.randint(1, 3)):
                    c = r.choice((K[2], A_[2], O[3]))
                    t.kutu(x + 2 + e * 7, yy - 5, 4, 5, c)
        for x0, s in ((8, 1), (95, -1)):                                   # cam kırıkları kenarda
            for i in range(17):
                t.kutu(x0 if s > 0 else x0 - (17 - i) // 2, y0 + i, (17 - i) // 2, 1, M[3])
        t.kutu(6, tb - 5, 92, 6, renk[3])
        t.kutu(6, tb - 5, 92, 1, renk[4])
        t.kutu(106, y0, 30, tb - y0 + 1, GO[0])                            # kapı boşluğu
        t.kutu(106, y0, 3, tb - y0 + 1, renk[4])
        t.cizgi(116, y0 + 3, 128, tb, M[2], 2)
        for x in range(2, 102):                                            # yırtık tente
            b = 11 + 2 * math.sin(x * 0.4) - (6 if 58 < x < 72 else 0)
            for yy in range(int(b)):
                t.nokta(x, y0 - 3 + yy, (tente if (x // 8) % 2 else KM[3]) if yy > 1 else KM[3])
        t.kutu(104, y0 - 3, 36, 9, tente)                                  # yazısız tabela, sepet izi
        t.cizgi(112, y0 - 1, 124, y0 - 1, KM[3])
        t.cizgi(113, y0, 115, y0 + 3, KM[3])
        t.cizgi(115, y0 + 3, 123, y0 + 3, KM[3])
    else:
        t.kutu(54, y0 - 2, 42, tb - y0 + 3, renk[4])                       # çift kanat kapı
        t.kutu(57, y0 + 1, 36, tb - y0, GO[0])
        t.kutu(57, y0 + 1, 17, tb - y0, P[1])
        t.kutu(59, y0 + 5, 13, 11, M[1])
        t.kutu(70, y0 + 20, 2, 4, M[4])
        for x0 in (10, 106):                                               # parmaklıklı pencere, kum torbası
            t.kutu(x0, y0 + 2, 32, 20, GO[0])
            for e in range(0, 32, 5):
                t.kutu(x0 + e, y0 + 2, 1, 20, M[3])
            t.kutu(x0 - 1, y0 + 22, 34, 2, renk[4])
        for x in range(0, w):                                              # lacivert yerine koyu yeşil bant: karakol
            if ust[x] < 30:
                t.kutu(x, 29, 1, 5, O[1])
        for yy in range(-9, 10):                                           # yıldız rozet
            for xx in range(-9, 10):
                a = math.atan2(yy, xx)
                if math.hypot(xx, yy) < 6.2 + 2.8 * math.cos(5 * a + math.pi / 2):
                    t.nokta(75 + xx, 32 + yy, A_[3] if xx + yy < 2 else A_[1])
        for s in range(2):
            for k in range(3 - s):
                for yy in range(7):
                    for xx in range(14):
                        if math.hypot((xx - 7) / 7.4, (yy - 3) / 3.8) < 1:
                            t.nokta(4 + s * 7 + k * 13 + xx, tb - 6 - s * 6 + yy, KM[3 if yy < 2 else (2 if yy < 4 else 1)])
        t.kutu(98, y0 - 1, 5, 4, ALARM[1])
    ayak_otu(t, r, 11, 7)


def sus_durak(t, r):
    """Camı inmiş otobüs durağı."""
    w, tb = t.w, t.h - 1
    for x in range(w):
        t.kutu(x, 3 + x * 0.06, 1, 4, M[3] if x % 19 else M[1])
        t.nokta(x, 3 + x * 0.06, M[5])
    for x in (4, w - 8):
        t.kutu(x, 7, 3, tb - 6, M[1])
        t.kutu(x, 7, 1, tb - 6, M[4])
    t.kutu(7, 10, w - 15, 1, M[2])
    for i in range(26):                                                    # kalan cam köşesi
        t.kutu(7, 11 + i, max(0, 17 - i * 0.7), 1, M[2] if i % 5 else M[3])
    t.kutu(14, tb - 13, w - 32, 3, G[3])
    t.kutu(14, tb - 10, w - 32, 1, G[1])
    for x in (18, w - 24):
        t.kutu(x, tb - 9, 2, 10, M[1])
    kutu3(t, w - 24, 14, 15, 24, M, 1)
    t.kutu(w - 22, 17, 10, 17, KM[2])
    t.kutu(w - 21, 20, 6, 6, K[2])
    ayak_otu(t, r)


def sus_levha(t, r):
    """Eğilmiş kavşak levhası."""
    for i in range(t.h):
        t.kutu(12 + i * 0.12, t.h - 1 - i, 2, 1, M[3])
        t.nokta(14 + i * 0.12, t.h - 1 - i, M[1])
    for y in range(19):
        for x in range(19):
            d = abs(x - 9) + abs(y - 9)
            if d < 10:
                t.nokta(8 + x, y, M[5] if d > 8 else (A_[2] if d > 6 or r.random() > 0.1 else P[1]))
    t.cizgi(17, 5, 17, 11, GO[1], 2)
    t.kutu(17, 13, 2, 2, GO[1])
    ot(t, 12, t.h - 1, 8, O[1:4], r, 6, 5)


def sus_moloz(t, r):
    moloz(t, t.w / 2, t.h - 1, t.w * 0.94, t.h * 0.78, r)
    ayak_otu(t, r, 9, 7)


def sus_telsiz(t, r):
    """Erdem'in telsiz köşesi: branda gerilmiş siper, masa, uzun anten."""
    w, tb = t.w, t.h - 1
    t.cizgi(16, tb, 16, 0, M[3], 1)                                        # anten
    t.cizgi(17, tb, 17, 26, M[1], 1)
    for y in (4, 12, 20):
        t.cizgi(16 - 9 + y // 3, y, 16 + 9 - y // 3, y, M[4])
    kablo(t, 16, 14, 2, tb, 4, GO[1])
    for x in range(20, w - 2):                                             # branda çatı
        y = tb - 48 + 5 * math.sin((x - 20) / (w - 22) * math.pi)
        for yy in range(6):
            t.nokta(x, y + yy, KM[3] if yy == 0 else (KM[2] if (x // 7) % 2 else KM[1]))
    for x in (22, w - 6):
        t.kutu(x, tb - 44, 2, 45, G[2])
    t.kutu(28, tb - 18, 48, 3, G[3])
    t.kutu(28, tb - 18, 48, 1, G[4])
    for x in (31, 70):
        t.kutu(x, tb - 15, 3, 16, G[1])
    kutu3(t, 34, tb - 33, 24, 15, O, 1)                                    # telsiz
    t.kutu(37, tb - 30, 9, 6, A_[4])
    t.kutu(49, tb - 30, 6, 2, M[3])
    for k in range(3):
        t.kutu(48 + k * 3, tb - 24, 2, 2, M[4])
    t.kutu(62, tb - 23, 7, 5, M[2])                                        # fener
    t.kutu(63, tb - 27, 5, 4, L_[3])
    isik(t, 65, tb - 22, 14, 12, A_[2], 0.6)
    varil(t, 78, tb, 14, [O[0], O[1], O[2], O[3]], r, 10)


# --- Kaynak yerleri ---
def otomat(t, r, i):
    """Kırık yiyecek otomatı."""
    w, tb = t.w, t.h - 1
    kutu3(t, 6, 3, 40, tb - 2, P if i < 2 else [P[0], P[0], P[1], P[2]], 2 if i < 2 else 1)
    t.kutu(10, 9, 24, tb - 22, GO[0])
    for q in range(4):
        y = 18 + q * 9
        t.kutu(10, y, 24, 1, M[3] if i < 2 else M[1])
        n = [[5, 5, 5, 4], [0, 3, 1, 0], [0, 0, 0, 0]][i][q]
        for k in range(n):
            c = (K[3], A_[4], O[4], K[4], S_[5])[(k + q * 2) % 5]
            t.kutu(11 + k * 5, y - 6, 3, 6, c)
            t.nokta(11 + k * 5, y - 6, S_[5])
    if i == 0:
        for k in range(20):
            t.nokta(12 + k // 2, 32 - k, M[4])
    else:
        for k in range(9):
            t.kutu(10, 9 + k, 9 - k, 1, M[4])
            t.kutu(34 - (9 - k), tb - 22 - k, 9 - k, 1, M[4])
    t.kutu(37, 14, 6, 9, L_[3] if i == 0 else M[1])
    t.kutu(38, 27, 4, 2, M[5])
    t.kutu(11, tb - 10, 22, 6, GO[1])
    if i == 0:                                                             # yere dökülmüş paketler
        for x, c in ((48, K[3]), (54, A_[4]), (2, K[4])):
            t.kutu(x, tb - 4, 5, 5, c)
            t.kutu(x, tb - 4, 5, 1, S_[5])
    elif i == 1:
        t.kutu(49, tb - 3, 5, 4, A_[4])
    ayak_otu(t, r, 12, 6)


def manav(t, r, i):
    """Terk edilmiş manav tezgâhı: tente, eğik kasalar."""
    w, tb = t.w, t.h - 1
    for x in (6, w - 9):
        t.kutu(x, 12, 3, tb - 11, G[1])
        t.kutu(x, 12, 1, tb - 11, G[3])
    for x in range(2, w - 2):
        for yy in range(9 + int(2 * math.sin(x * 0.45))):
            c = (K[2] if yy > 1 else K[3]) if (x // 8) % 2 else (KM[3] if yy > 1 else S_[5])
            if i == 2 and (x // 8) % 2:
                c = K[1]
            if 40 < x < 50 and yy > 4:
                continue
            t.nokta(x, 6 + yy + x * 0.03, c)
    for k in range(3):                                                     # kasalar
        x0 = 9 + k * 23
        for yy in range(9):
            for xx in range(21):
                c = G[3] if yy in (0, 4) else (G[2] if yy not in (3, 8) else GO[1])
                t.nokta(x0 + xx, tb - 24 + yy, c)
        t.kutu(x0, tb - 24, 21, 2, GO[1])
        dolu = i == 0 or (i == 1 and k == 0)
        if dolu:
            c = ((K[2], K[3], K[4]), (A_[2], A_[3], A_[4]), (O[2], O[3], O[4]))[k]
            for s in range(2):
                for q in range(5 - s):
                    for yy in range(4):
                        for xx in range(4):
                            if (xx, yy) not in ((0, 0), (3, 0), (0, 3), (3, 3)):
                                t.nokta(x0 + 1 + s * 2 + q * 4 + xx, tb - 27 - s * 3 + yy, c[2 if xx < 2 and yy < 2 else (1 if xx < 3 else 0)])
        elif i == 1 and k == 2:
            t.kutu(x0 + 4, tb - 25, 4, 3, O[3])
    t.kutu(7, tb - 15, w - 15, 2, G[3])
    for x in (12, w // 2, w - 16):
        t.kutu(x, tb - 13, 3, 14, G[1])
    if i == 0:                                                             # öndeki çuval ve kasa
        for yy in range(12):
            for xx in range(12):
                if math.hypot((xx - 6) / 6.3, (yy - 7) / 7) < 1:
                    t.nokta(20 + xx, tb - 11 + yy, KM[3 if xx < 5 else 2])
        t.kutu(24, tb - 12, 5, 3, K[4])
    ayak_otu(t, r, 10, 6)


def otobus(t, r, i):
    """Yol kenarında yanmış otobüs: söküldükçe sacı gider, iskeleti kalır."""
    w, tb = t.w, t.h - 1
    x0, x1, y0, y1 = 5, w - 6, 4, tb - 8
    renk = [P[0], P[1], P[2], P[3], P[4]]
    n = gurultu(t.w, t.h, 9, r)
    for x in range(x0, x1):
        for y in range(y0, y1):
            if (x < x0 + 3 or x > x1 - 4) and y < y0 + 3 - min(x - x0, x1 - 1 - x):
                continue
            d = y - y0
            cam_ = 9 < d < 25
            c = renk[4] if d == 0 else (renk[2] if d < 9 else (renk[3] if d == 29 else (renk[2] if d < 40 else renk[1])))
            if n[y, x] > 0.63 and not cam_:
                c = M[3] if n[y, x] > 0.75 else M[2]
            px = (x - x0 - 5) % 19
            if cam_:
                c = GO[1] if px < 15 else renk[1]
                if px in (0, 1) and d < 17 and i == 0:
                    c = M[3]
            kapi = x1 - 27 < x < x1 - 11 and d > 9
            if kapi:
                c = GO[0]
                if x in (x1 - 19, x1 - 20):
                    c = renk[1]
            if i == 1 and x0 + 24 < x < x0 + 80 and 26 < d < 47:
                c = GO[0] if px < 15 else renk[1]                          # yan sac söküldü
            if i == 2 and not kapi:
                if d > 1 and not px >= 15 and d not in (9, 25, 26):
                    if d > 38:
                        c = GO[1]
                    elif cam_ or d < 9:
                        continue
                    else:
                        c = GO[0] if d > 27 and px % 7 else renk[0]
                else:
                    c = renk[1]
            t.nokta(x, y, c)
    t.kutu(x0, y1 - 1, x1 - x0, 2, GO[1])
    if i < 2:
        t.kutu(x1 - 4, y1 - 14, 3, 4, L_[2] if i == 0 else S_[2])
        t.kutu(x1 - 10, y0 + 2, 6, 5, M[4])
    for cx in (30, w - 42):
        teker(t, cx, tb, 8, i == 2)
    if i == 0:                                                             # sökülmüş parlak saclar
        for k in range(3):
            t.cizgi(54 + k * 4, tb - 1, 60 + k * 4, tb - 24 + k * 2, M[5] if k % 2 == 0 else M[3], 2)
        t.kutu(76, tb - 5, 18, 6, M[3])
        t.kutu(76, tb - 5, 18, 1, M[5])
    if i == 1:
        t.kutu(76, tb - 3, 14, 4, M[3])
        t.kutu(76, tb - 3, 14, 1, M[5])
    ayak_otu(t, r, 7, 9, O[1:5])


def kolon_demiri(t, r, i):
    """Çöken betonarme kolon: filiz demirleri ve ezilmiş çelik kirişler."""
    w, tb = t.w, t.h - 1
    moloz(t, w / 2, tb, w * 0.9, 20 if i < 2 else 15, r, None, False)
    b = [50, 44, 26][i]
    for y in range(b):                                                     # ayakta kalan kolon
        for x in range(17):
            k = 4 if x == 0 or y == b - 1 else (3 if x < 5 else (2 if x < 13 else 1))
            if y > b - 5 + 3 * math.sin(x):
                continue
            t.nokta(16 + x, tb - 6 - y, S_[k])
    if i < 2:
        for k in range(5 if i == 0 else 2):                                # kalın filizler
            px, a = 18.0 + k * 3, -0.35 + k * 0.17
            py = tb - 3 - b
            for q in range(20 - k):
                a += 0.03 * (1 if a > 0 else -1)
                px += math.sin(a)
                py -= math.cos(a)
                t.kutu(px, py, 2, 1, P[3] if q % 4 else P[4])
        for k in range(3 if i == 0 else 1):                                # I kirişler
            xa, ya, xb, yb = 32 + k * 9, tb - 20 - k * 5, 74 + k * 2, tb - 4 - k * 9
            for q in range(xb - xa):
                y = ya + (yb - ya) * q / (xb - xa)
                for j, c in enumerate((M[5], M[4], M[2], M[2], M[3], M[1])):
                    t.nokta(xa + q, y + j, c)
            t.kutu(xb, yb, 2, 7, M[5])
    else:
        for k in range(4):
            t.kutu(19 + k * 3, tb - 6 - b - 1, 2, 3, P[2])
    for _ in range(4):
        tas(t, r.randint(8, w - 8), tb + 1, r.randint(6, 12), r.randint(4, 7), r)
    ayak_otu(t, r, 12, 6)


def ambulans(t, r, i):
    """Kapısı açık kalmış ambulans."""
    w, tb = t.w, t.h - 1
    beyaz = [S_[2], S_[3], S_[4], S_[5], S_[5]]
    for x in range(4, 74):                                                 # kasa
        for y in range(7, tb - 7):
            c = beyaz[3] if y < 9 else (beyaz[2] if y < tb - 19 else beyaz[1])
            if x < 6:
                c = beyaz[3]
            if tb - 25 < y < tb - 20:
                c = K[3] if i < 2 else K[2]
            if r.random() < 0.04:
                c = P[2] if y > 24 else beyaz[1]
            t.nokta(x, y, c)
    for x in range(74, 101):                                               # kabin
        f = (x - 74) / 27
        u = 15 + max(0, (f - 0.35) * 26)
        for y in range(int(u), tb - 7):
            c = beyaz[2] if y < tb - 19 else beyaz[1]
            if u + 2 < y < 30 and 77 < x < 95:
                c = GO[1] if i else (M[1] if (x + y) % 9 > 1 else M[3])
            if tb - 25 < y < tb - 20:
                c = K[3] if i < 2 else K[2]
            if y < u + 1:
                c = beyaz[4]
            t.nokta(x, y, c)
    t.kutu(60, 3, 14, 4, ALARM[2 if i < 2 else 0])                         # tepe lambası
    t.kutu(62, 3, 4, 2, ALARM[3 if i < 2 else 1])
    t.kutu(48, 14, 6, 14, K[3])                                            # haç
    t.kutu(44, 18, 14, 6, K[3])
    t.kutu(10, 12, 28, tb - 20, GO[0])                                     # açık yan kapı ve raflar
    for q in range(3):
        y = 20 + q * 9
        t.kutu(10, y, 28, 1, M[3])
        n = [[5, 4, 5], [2, 0, 1], [0, 0, 0]][i][q]
        for k in range(n):
            c = (S_[5], K[3], O[4], S_[5], A_[4])[(k + q) % 5]
            t.kutu(11 + k * 5, y - 6, 4, 6, c)
    for cx in (22, 86):
        teker(t, cx, tb, 8, i == 2 and cx > 50)
    if i < 2:                                                              # yere indirilmiş ilaç çantaları
        for k in range(2 if i == 0 else 1):
            x = 38 + k * 17
            kutu3(t, x, tb - 11, 15, 12, K, 2)
            t.kutu(x + 6, tb - 9, 3, 8, S_[5])
            t.kutu(x + 3, tb - 7, 9, 3, S_[5])
    ayak_otu(t, r, 9, 7)


def eczane(t, r, i):
    """Eczane vitrini: yeşil haçlı tabela, camda ilaç rafları."""
    w, tb = t.w, t.h - 1
    beton(t, 4, 10, w - 8, tb - 9, S_, 3, r, None, 0.8)
    t.kutu(4, 10, w - 8, 9, O[2])
    t.kutu(4, 10, w - 8, 1, O[4])
    t.kutu(4, 18, w - 8, 1, S_[0])
    for x, y, u, v in ((w - 20, 0, 4, 12), (w - 24, 4, 12, 4)):            # haç
        t.kutu(x, y, u, v, O[4] if i < 2 else O[2])
        t.kutu(x, y, u, 1, O[5] if i < 2 else O[3])
    t.kutu(9, 22, 48, tb - 30, GO[0])
    for q in range(3):
        y = 32 + q * 10
        t.kutu(9, y, 48, 1, M[4])
        n = [[8, 8, 7], [5, 0, 2], [0, 0, 0]][i][q]
        for k in range(n):
            hh = r.choice((5, 6, 7))
            t.kutu(11 + k * 6, y - hh, 4, hh, (S_[5], O[4], K[3], A_[4], S_[5])[(k + 2 * q) % 5])
            t.kutu(11 + k * 6, y - hh, 4, 1, S_[3])
    if i == 0:
        for k in range(24):
            t.nokta(14 + k // 2, 46 - k, S_[5])
            t.nokta(18 + k // 2, 46 - k, S_[4])
    else:
        for k in range(8):                                                 # kırık cam uçları
            t.kutu(9, tb - 9 - k, 8 - k, 1, M[4])
            t.kutu(57 - (8 - k), 22 + k, 8 - k, 1, M[4])
    t.kutu(7, tb - 8, 52, 3, S_[4])
    kutu3(t, 62, 23, 19, tb - 22, G, 1)                                    # kapı
    t.kutu(65, 27, 13, 17, GO[0] if i else M[1])
    t.kutu(77, tb - 20, 2, 4, M[5])
    if i < 2:
        kutu3(t, 24, tb - 9, 16, 10, S_, 4)
        t.kutu(30, tb - 7, 4, 7, O[3])
        t.kutu(28, tb - 5, 8, 3, O[3])
    ayak_otu(t, r, 14, 5)


def ekip_araci(t, r, i):
    """Terk edilmiş ekip aracı: bagajında mermi kutuları."""
    tb = t.h - 1
    renk = [S_[1], S_[2], S_[4], S_[5], S_[5]]
    araba_govde(t, 5, tb, 88, renk, r, M[1], i > 0, True, i == 2)
    for x in range(8, 72):                                                 # koyu yeşil yan bant
        for y in (13, 14, 15):
            if t.dolu(x, tb - y) and not (i == 2 and 53 <= x < 70):
                t.nokta(x, tb - y, O[1])
    t.kutu(43, tb - 35, 20, 3, ALARM[1])                                   # tepe lambası
    t.kutu(43, tb - 35, 9, 3, ALARM[2] if i < 2 else ALARM[0])
    if i < 2:
        t.kutu(44, tb - 35, 4, 1, ALARM[3])
    t.cizgi(76, tb - 20, 90, tb - 37, renk[2], 3)                          # açık bagaj kapağı
    t.cizgi(76, tb - 20, 90, tb - 37, renk[4])
    if i < 2:                                                              # bagajda sandıklar
        kutu3(t, 74, tb - 22, 16, 10, O, 2)
        for k in range(5 if i == 0 else 3):
            t.kutu(75 + k * 3, tb - 25, 2, 4, A_[4])
            t.nokta(75 + k * 3, tb - 26, P[4])
    for cx in (22, 76):
        teker(t, cx, tb, 8, i == 2 and cx < 50)
    if i == 0:
        kutu3(t, 90, tb - 9, 17, 10, O, 2)
        t.kutu(93, tb - 6, 9, 3, A_[4])
        for k in range(5):
            t.kutu(91 + k * 3, tb - 11, 2, 3, A_[4])
    ayak_otu(t, r, 8, 7)


def pompa(t, r, i):
    """Eski yakıt pompası, tabelası ve bidonlar."""
    w, tb = t.w, t.h - 1
    t.kutu(4, tb - 3, w - 8, 4, S_[3])
    t.kutu(4, tb - 3, w - 8, 1, S_[4])
    for k, x in enumerate((9, 37)):
        ren = [K[0], K[1], K[2], K[3], K[4]] if i < 2 else [K[0], K[0], K[1], K[2], K[2]]
        kutu3(t, x, 12, 19, tb - 15, ren, 2)
        t.kutu(x + 1, 8, 17, 4, M[4])
        t.kutu(x + 3, 16, 12, 9, S_[5] if i < 2 else S_[2])
        t.kutu(x + 5, 18, 8, 2, GO[1])
        t.kutu(x + 5, 22, 5, 1, GO[1])
        t.kutu(x + 3, 30, 12, 7, ren[0])
        if i == 2 and k == 0:                                              # kapağı sökülmüş
            t.kutu(x + 2, 28, 14, tb - 34, GO[0])
            t.cizgi(x + 5, 30, x + 9, tb - 8, M[2])
        kablo(t, x + 18, 20, x + 21, 34, 0, GO[0], 2)                      # hortum
        kablo(t, x + 21, 34, x + 17, 40, 7, GO[0], 1)
        t.kutu(x + 17, 17, 4, 6, M[2])
    n = [3, 1, 0][i]
    for k in range(n):                                                     # bidonlar
        x = 62 + (k % 2) * 13
        y = tb - 13 - (k // 2) * 14
        kutu3(t, x, y, 11, 14, [P[1], K[2], K[3], K[4], A_[4]], 1)
        t.kutu(x + 2, y - 2, 4, 2, M[4])
        t.cizgi(x + 2, y + 4, x + 8, y + 10, P[1])
        t.cizgi(x + 8, y + 4, x + 2, y + 10, P[1])
    if i == 2:
        t.kutu(64, tb - 5, 13, 6, P[1])
        t.kutu(64, tb - 5, 13, 1, P[2])
    ayak_otu(t, r, 13, 6)


def tanker(t, r, i):
    """Yolda kalmış küçük yakıt tankeri: vanası boşaltıldıkça sönen gövde, altındaki bidonlar."""
    w, tb = t.w, t.h - 1
    renk = [P[1], K[2], K[3], K[4], A_[4]] if i == 0 else ([P[0], P[1], K[2], K[3], K[3]] if i == 1 else [P[0], P[0], P[1], P[1], P[2]])
    for x in range(4, 74):                                                 # depo
        e = min(1.0, math.sqrt(max(0.0, 1 - max(0.0, (abs(x - 39) - 30) / 6) ** 2)))
        for y in range(28):
            f = (y - 14) / 14
            if abs(f) > e:
                continue
            k = 4 if f < -0.72 else (3 if f < -0.35 else (2 if f < 0.25 else (1 if f < 0.7 else 0)))
            c = renk[k]
            if x % 22 in (4, 5):
                c = renk[max(0, k - 1)]
            if -0.15 < f < 0.2:
                c = S_[4] if i < 2 else S_[2]
            t.nokta(x, tb - 40 + y, c)
    t.kutu(28, tb - 43, 18, 3, M[3])
    t.kutu(4, tb - 12, 94, 4, M[1])
    t.kutu(4, tb - 12, 94, 1, M[3])
    for x in range(77, 101):                                               # kabin
        u = 8 + max(0, x - 92) * 1.5
        for y in range(int(u) + 6, tb - 7):
            c = [S_[4], S_[3], S_[3], S_[2]][min(3, (x - 77) // 6)] if i < 2 else S_[2]
            if u + 9 < y < 28 and 80 < x < 97:
                c = GO[1]
            if y < u + 7:
                c = S_[5]
            t.nokta(x, y, c)
    for cx in (20, 40, 88):
        teker(t, cx, tb, 7, i == 2 and cx != 40)
    t.kutu(60, tb - 13, 5, 6, M[4])                                        # vana
    for k in range([2, 1, 0][i]):
        x = 52 + k * 13
        kutu3(t, x, tb - 12, 11, 13, [P[1], K[2], K[3], K[4], A_[4]], 2)
        t.kutu(x + 2, tb - 14, 4, 2, M[5])
        t.kutu(x + 2, tb - 8, 6, 2, S_[5])
    ayak_otu(t, r, 9, 7)


URET = {
    'uzak': uzak, 'kuleler': kuleler, 'sokak': sokak, 'yakin': yakin,
    'zemin': zemin, 'zemin_ot': zemin_ot, 'on_plan': on_plan, 'gecis': gecis,
    'sus_market': lambda: tek(150, 88, lambda t, r: dukkan(t, r, K[2], 'market'), 821),
    'sus_karakol': lambda: tek(150, 84, lambda t, r: dukkan(t, r, O[2], 'karakol'), 822),
    'sus_durak': lambda: tek(86, 52, sus_durak, 823), 'sus_levha': lambda: tek(32, 60, sus_levha, 824),
    'sus_moloz_a': lambda: tek(104, 34, sus_moloz, 825), 'sus_moloz_b': lambda: tek(62, 22, sus_moloz, 826),
    'sus_telsiz': lambda: tek(92, 96, sus_telsiz, 827), 'sus_masa': lambda: tek(46, 38, masa, 828),
    'kaynak_yiyecek_a': lambda: uc_kare(60, 58, otomat, 841), 'kaynak_yiyecek_b': lambda: uc_kare(84, 50, manav, 842),
    'kaynak_metal_a': lambda: uc_kare(148, 60, otobus, 843), 'kaynak_metal_b': lambda: uc_kare(86, 76, kolon_demiri, 844),
    'kaynak_ilac_a': lambda: uc_kare(104, 50, ambulans, 845), 'kaynak_ilac_b': lambda: uc_kare(86, 66, eczane, 846),
    'kaynak_mermi_a': lambda: uc_kare(110, 40, ekip_araci, 847), 'kaynak_mermi_b': lambda: uc_kare(80, 40, siper, 848),
    'kaynak_yakit_a': lambda: uc_kare(88, 52, pompa, 849), 'kaynak_yakit_b': lambda: uc_kare(104, 46, tanker, 850),
    'kaynak_odul_yiyecek': lambda: uc_kare(52, 38, el_arabasi('yiyecek'), 861),
    'kaynak_odul_mermi': lambda: uc_kare(52, 38, el_arabasi('mermi'), 862),
    'kaynak_odul_ilac': lambda: uc_kare(52, 38, el_arabasi('ilac'), 863),
    'kaynak_odul_yakit': lambda: uc_kare(52, 38, el_arabasi('yakit'), 864),
}

if __name__ == '__main__':
    calistir('sehir', URET)
