#!/usr/bin/env python3
"""Son Sığınak'ın özgün çizimleri: çamlı dağ, sırtta ışıklı büyük kapı, fenerli yol, sera ve nöbet yerleri.
Kullanım: python3 tools/art/ortam/siginak.py [ad ...]     (adsız: hepsi)"""
import math
import random

from baslangic import sus_cali
from ortam_cizim import (BAYER, W, Tuval, agac, cali, calistir, cam, gurultu, kume, ot, rgb, sirt_cizgisi, tas, tek, uc_kare)
from yapi import (A_, ALARM, G, GO, K, KM, L_, M, O, P, S_, T, ayak_otu, beton, el_arabasi, isik, kablo, kutu3, masa, varil)
from yeralti import siper

# Bölgenin tek ek dizisi: dağın çamı (otun daha koyu ve soğuk kardeşi).
C = [rgb(c) for c in ('#20241d', '#2e3428', '#414735', '#5b5f46')]


# --- Derinlik katmanları ---
def uzak():
    """Sisli yüksek dağlar: kayalık yüzler, tepede açık kaya."""
    r = random.Random(901)
    h = 214
    t = Tuval(W, h, True)
    n = gurultu(W, h, 30, r, True)
    y1 = sirt_cizgisi(W, 74, 46, r, [(1, 0.5), (2, 0.45), (3, 0.30), (5, 0.14), (9, 0.10), (17, 0.06), (31, 0.03)])
    y2 = sirt_cizgisi(W, 132, 24, r, [(1, 0.5), (3, 0.5), (5, 0.3), (12, 0.10), (23, 0.05)])
    for x in range(W):
        for y in range(int(y1[x]), h):
            d = y - y1[x]
            v = n[y, (x - int(d * 0.8)) % W] * 0.7 + 0.3 * n[(y * 2) % h, (x + int(d * 0.5)) % W] + (BAYER[y % 4, x % 4] - 0.5) * 0.12
            k = 4 if v > 0.68 and d < 74 else (3 if v > 0.42 else 2)
            t.nokta(x, y, S_[k] if d > 1 else S_[4])
        for y in range(int(y2[x] - 2 - 4 * abs(math.sin(x * 1.1)) * r.random()), h):
            t.nokta(x, y, C[2] if y - y2[x] < 10 + 26 * BAYER[y % 4, x % 4] else S_[2])
    return t


def kapi():
    """Orta uzak: çamlı sırt ve yamaca gömülü büyük sığınak kapısı; kapının ışığı yola iner."""
    r = random.Random(902)
    h = 236
    t = Tuval(W, h, True)
    cx, tab = 742, 176                                                     # kapının ekseni ve eşiği
    y0 = sirt_cizgisi(W, 128, 15, r, [(1, 0.5), (2, 0.4), (3, 0.3), (7, 0.08)])
    for i in range(-230, 231):                                             # kapıyı taşıyan kaya omuz
        f = max(0.0, 1 - (abs(i) / 230) ** 2.2)
        x = (cx + i) % W
        y0[x] = y0[x] * (1 - f) + (44 + 16 * (i / 230) ** 2 + 4 * math.sin(i * 0.13)) * f
    n = gurultu(W, h, 22, r, True)
    n2 = gurultu(W, h, 7, r, True)
    for x in range(W):
        i = (x - cx + W // 2) % W - W // 2
        for y in range(int(y0[x]), h):
            kaya = abs(i) < 188 + 34 * n2[y, x] and y < tab + 22
            v = 0.6 * n[y, x] + 0.4 * n2[y, x] + (0.10 if i < 0 else -0.08) + (BAYER[y % 4, x % 4] - 0.5) * 0.10
            if kaya:
                c = S_[4] if v > 0.72 else (S_[3] if v > 0.50 else (S_[2] if v > 0.34 else S_[1]))
                if y - y0[x] < 2:
                    c = S_[4]
            else:
                c = C[2] if v > 0.5 else C[1]
            t.nokta(x, y, c)
    # çamlar (kapının önü açık kalır)
    xs = list(range(0, W, 7))
    r.shuffle(xs)
    for x in xs:
        i = (x - cx + W // 2) % W - W // 2
        if abs(i) < 104:
            continue
        ust = int(y0[x])
        kat = 1 if abs(i) < 210 else r.choice((1, 2, 2, 3))
        for _ in range(kat):
            by = ust + r.randint(6, 26) if kat > 1 or abs(i) > 210 else tab + r.randint(8, 30)
            cam(t, x + r.randint(-3, 3), by, r.randint(24, 50), [C[0], C[1], C[2]], r, 0.21)
    # beton kapı ağzı: kademeli çerçeve
    for k, (g, b, ton) in enumerate(((84, 112, 3), (74, 102, 2), (66, 94, 4))):
        for y in range(b):
            kes = max(0, 20 - y) * 0.9                                     # köşeleri kırık yamuk
            for x in range(int(-g + kes), int(g - kes)):
                q = ton
                if y < 2 or x < -g + kes + 2:
                    q = min(5, ton + 1)
                elif x > g - kes - 4:
                    q = ton - 1
                elif (y % 24 == 0 or (x + 200) % 34 == 0) and k == 0:
                    q = ton - 1
                t.nokta(cx + x, tab - b + y, S_[q])
    isik(t, cx, tab - 40, 98, 74, A_[2], 0.40)
    # iki kanat aralık: ortadan sıcak ışık taşar
    for y in range(86):
        kes = max(0, 16 - y) * 0.9
        for x in range(int(-58 + kes), int(58 - kes)):
            ac = 17
            if abs(x) < ac:
                f = abs(x) / ac
                c = L_[3] if f < 0.45 + 0.4 * BAYER[y % 4, x % 4] else L_[2]
                if y < 10:
                    c = L_[2]
            else:
                c = M[2] if x < 0 else M[1]
                a = (abs(x) - ac) % 21
                if a == 0:
                    c = M[0]
                elif a == 1:
                    c = M[3]
                if y in (26, 27, 58, 59):
                    c = M[1] if y % 2 else M[3]
                if abs(x) < ac + 3:
                    c = L_[1]                                              # kanat kenarına vuran ışık
                elif 34 < y < 42 and (x + y) // 6 % 2:
                    c = A_[2]
            t.nokta(cx + x, tab - 86 + y, c)
    for x in (-6, 5):                                                      # kapıda bekleyen iki kişi
        t.kutu(cx + x, tab - 11, 4, 8, GO[1])
        t.kutu(cx + x + 1, tab - 14, 3, 3, GO[1])
        t.kutu(cx + x, tab - 3, 1, 3, GO[1])
        t.kutu(cx + x + 3, tab - 3, 1, 3, GO[1])
    for y in range(tab, h):                                                # ışığın düştüğü yol
        f = (y - tab) / (h - tab)
        g = 21 + 62 * f
        yx = cx - 26 * f * f
        for x in range(int(-g - 9), int(g + 9)):
            c = T[5] if abs(x) < g else T[4]
            if (1 - abs(x) / (g + 9)) * (1.25 - f) > BAYER[y % 4, x % 4] * 0.9 + 0.12:
                c = A_[3] if f < 0.45 else A_[2]
            t.nokta(yx + x, y, c)
    for s in (-1, 1):                                                      # kapı fenerleri, bayrak direği
        x = cx + s * 92
        t.kutu(x, tab - 46, 2, 48, M[1])
        t.kutu(x - 2, tab - 51, 6, 6, L_[3])
        isik(t, x + 1, tab - 48, 15, 15, L_[1], 0.7, False)
        t.kutu(x - 2, tab - 51, 6, 6, L_[3])
    t.kutu(cx - 118, tab - 120, 2, 122, M[2])
    for x in range(30):
        for y in range(15):
            t.nokta(cx - 116 + x, tab - 119 + y + round(2 * math.sin(x * 0.35)), K[3] if 5 <= y < 10 else KM[3])
    for q in (0, 1):                                                       # üstteki gözetleme yarıkları
        t.kutu(cx - 34 + q * 44, tab - 104, 24, 4, GO[0])
        t.kutu(cx - 30 + q * 44, tab - 103, 10, 2, L_[2])
    # yolun iki yanındaki çamlar dibi kapatır
    for x in range(0, W, 9):
        i = (x - cx + 26 + W // 2) % W - W // 2
        if abs(i) > 100:
            cam(t, x + r.randint(-3, 3), h + r.randint(0, 6), r.randint(28, 50), [C[0], C[0], C[1]], r, 0.24)
    return t


def orman():
    """Orta: seyrek yüksek çamlar, kaya kütleleri, dikenli tel ve projektör kulesi."""
    r = random.Random(903)
    h = 236
    t = Tuval(W, h, True)
    tb = h - 18
    for x, b, e in ((36, 160, .17), (70, 128, .2), (104, 96, .2), (292, 176, .16), (262, 122, .2), (586, 104, .2), (694, 172, .165),
                    (728, 118, .2), (760, 90, .2), (946, 158, .17), (984, 112, .2), (1010, 84, .2)):
        cam(t, x, tb + 4, b, [C[0], C[1], C[2]], r, e)
    for x, w_, hh in ((200, 96, 46), (420, 74, 34), (612, 84, 40), (850, 110, 52)):
        tas(t, x, tb + 6, w_, hh, r)
        tas(t, x + w_ * 0.45, tb + 6, w_ // 2, hh // 2, r)
        kume(t, x - 8, tb + 6 - hh, w_ * 0.24, 3, [C[1], C[2], C[3]], r)
        cam(t, x + 10, tb + 6 - hh + 6, 48, [C[0], C[1], C[2]], r, 0.2)
    # projektör kulesi (kapının önünü kapatmayacak yerde, seyrek)
    x0 = 648
    for s in (-1, 1):
        t.cizgi(x0 + s * 15, tb + 4, x0 + s * 10, tb - 92, GO[1], 3)
    for k in range(6):
        t.cizgi(x0 - 14 + k, tb - k * 16, x0 + 13 - k, tb - 14 - k * 16, G[0])
        t.cizgi(x0 + 14 - k, tb - k * 16, x0 - 13 + k, tb - 14 - k * 16, G[0])
    kutu3(t, x0 - 15, tb - 112, 31, 21, G, 1)
    t.kutu(x0 - 11, tb - 108, 22, 9, GO[0])
    t.kutu(x0 - 18, tb - 116, 37, 4, G[3])
    t.kutu(x0 - 23, tb - 108, 8, 8, M[1])                                  # projektör kulübenin yanına bağlı
    t.kutu(x0 - 22, tb - 107, 7, 2, M[2])
    t.cizgi(x0 - 19, tb - 100, x0 - 14, tb - 95, M[1], 2)
    t.kutu(x0 - 24, tb - 107, 1, 6, L_[1])
    # direkli dikenli tel
    for x in range(0, W, 46):
        e = 2 * math.sin(x)
        t.cizgi(x, tb + 6, x + e, tb - 30, G[1], 2)
        t.cizgi(x + e, tb - 30, x + e - 5, tb - 36, G[1])
    for y in (-28, -19, -10):
        for x in range(W):
            t.nokta(x, tb + y + round(1.5 * math.sin(x * math.tau / 46)), M[1])
            if x % 9 == 0:
                t.nokta(x, tb + y - 1 + round(1.5 * math.sin(x * math.tau / 46)), M[2])
    for x in range(0, W, 7):
        z = r.random()
        pal = [C[0], C[1], C[2], C[3]] if z < 0.72 else ([K[0], K[1], K[2], K[3]] if z < 0.84 else [O[0], O[1], O[2], O[3]])
        kume(t, x, tb + r.uniform(5, 12), 10, r.uniform(6, 11), pal, r)
    for x in range(W):
        for y in range(tb + 9, h):
            if not t.dolu(x, y):
                t.nokta(x, y, C[0])
    return t


def yakin():
    """Yakın: üç iri çam gövdesi, kaya, taş bariyer ve eski yön direği; çoğu boş."""
    r = random.Random(904)
    h = 262
    t = Tuval(W, h, True)
    tb = h - 8

    def iri_cam(x, k, b):
        for i in range(b):
            g = k * (1 - 0.35 * i / b)
            for j in range(int(g)):
                q = j / g
                c = G[3] if q < 0.16 else (G[2] if q < 0.45 else (G[1] if q < 0.82 else G[0]))
                if r.random() < 0.13:
                    c = G[1]
                t.nokta(x - g / 2 + j + 2 * math.sin(i * 0.02), tb - i, c)
        for q in range(9):                                                 # sarkık iğne dallar: tacı ekranın üstüne çıkar
            y, s = tb - b + 6 + q * 13, 1 if q % 2 else -1
            u = 14 + q * 4.2 + r.uniform(-5, 6)
            for i in range(int(u)):
                f = i / u
                X, Y = x + s * i, y + 5 * f * f * u / 16
                t.nokta(X, Y, G[1])
                if i > 2:
                    kume(t, X, Y + 2, 4, 4 + 4 * (1 - f), [C[0], C[1], C[2], C[3]] if q % 3 else [C[0], C[1], C[1], C[2]], r, 0.25)
        for s in (-1, 1):
            for i in range(int(k)):
                t.nokta(x + s * (k / 2 + i), tb - max(0, (k * 0.4 - i)), G[1 if s > 0 else 2])
    iri_cam(540, 13, 226)
    iri_cam(600, 8, 172)
    iri_cam(872, 12, 214)
    for x, b in ((388, 18), (424, 18), (460, 18), (936, 18), (972, 18)):   # beton engeller
        for y in range(b):
            g = 14 - 8 * (y / b) ** 0.6
            for xx in range(int(-g), int(g)):
                t.nokta(x + xx, tb - y, S_[4] if y == b - 1 else (S_[3] if xx < -g + 3 else (S_[2] if xx < g - 4 else S_[1])))
        for xx in range(-7, 8):
            for y in (8, 9, 10):
                if (xx + y) // 3 % 2:
                    t.nokta(x + xx, tb - y, A_[2])
    # yön direği: yukarıyı gösteren ok
    x0 = 762
    t.kutu(x0, tb - 72, 4, 73, G[1])
    t.kutu(x0, tb - 72, 1, 73, G[3])
    for y, s, c in ((-68, 1, KM), (-54, 1, KM)):
        for x in range(34):
            for yy in range(9):
                if x > 28 and abs(yy - 4) > 34 - x:
                    continue
                t.nokta(x0 - 6 + x, tb + y + yy - x * 0.12, c[3] if yy == 0 else (c[2] if x % 13 else c[1]))
        t.cizgi(x0 + 2, tb + y + 4, x0 + 16, tb + y + 2, K[1], 2)
    tas(t, 268, tb + 3, 66, 34, r)
    tas(t, 306, tb + 3, 40, 18, r)
    tas(t, 984, tb + 3, 54, 26, r)
    for x, w_, hh, pal in ((40, 60, 20, [C[0], C[1], C[2], O[3]]), (236, 60, 22, O[:5]), (340, 46, 16, K[:5]), (520, 60, 20, [C[0], C[1], C[2], O[3]]),
                           (668, 56, 20, O[:5]), (828, 60, 20, [C[0], C[1], C[2], O[3]]), (1006, 50, 18, A_[:4])):
        cali(t, x, tb + 2, w_, hh, pal, r)
    for x in range(0, W, 3):
        if r.random() < 0.75:
            ot(t, x, tb + 3, r.uniform(5, 12), [C[0], C[1], O[1], O[2], O[3]], r, 4, 4)
    for x in range(W):
        for y in range(tb + 1, h):
            t.nokta(x, y, C[0])
    return t


# --- Zemin ve ön plan ---
def zemin():
    """Taş döşeli dağ yolu: iri düz taşlar, aralarında iğne yaprak; altında kayalı toprak."""
    r = random.Random(906)
    h = 120
    t = Tuval(W, h, True)
    ust = gurultu(W, 2, 36, r, True)[0]
    n1 = gurultu(W, h, 22, r, True)
    for x in range(W):
        y0 = round(3 - 3.0 * max(0.0, ust[x] - 0.15))
        for y in range(y0, h):
            d = y - y0
            v = 4.3 - d / 9.5 + (n1[y, x] - 0.5) * 1.6 + (BAYER[y % 4, x % 4] - 0.5) * 0.55
            if d < 2:
                v = 4.8 + (ust[x] - 0.5)
            t.nokta(x, y, T[max(0, min(5, int(v)))])
    for a, b in ((30, 300), (420, 640), (770, 930)):                       # döşeme taşları
        x = a
        while x < b:
            w_ = r.randint(9, 24)
            for y in range(3, 9):
                for xx in range(w_):
                    if (y in (3, 8) and xx in (0, w_ - 1)):
                        continue
                    t.nokta(x + xx, y, S_[4] if y == 3 else (S_[3] if y < 6 and xx < w_ - 2 else S_[2]))
            x += w_ + r.choice((1, 2, 2, 8))
    for _ in range(300):                                                   # çam iğnesi ve yaprak
        x, y = r.randrange(W), int(abs(r.gauss(0, 7))) + 3
        c = r.choice((G[3], G[2], A_[2], O[3], K[2]))
        t.nokta(x, y, c)
        t.nokta(x + 1, y + r.choice((0, 0, 1)), c)
    for _ in range(40):                                                    # gömülü kaya
        x, y, w_ = r.randrange(W), r.randint(20, 72), r.randint(6, 20)
        hh = max(3, int(w_ * 0.55))
        for yy in range(hh):
            g = w_ * (0.6 + 0.4 * math.sin(math.pi * (yy + 0.6) / hh))
            for xx in range(int(g)):
                t.nokta(x - g / 2 + xx, y + yy, S_[3 if y < 34 else 2] if yy == 0 else (S_[2 if y < 34 else 1] if yy < hh * 0.6 else S_[0]))
    for _ in range(12):                                                    # kök
        x, y, a = r.randrange(W), r.randint(12, 22), r.choice((-1, 1))
        for i in range(r.randint(24, 56)):
            x += a if r.random() < 0.8 else 0
            y += 1 if r.random() < 0.4 else 0
            t.nokta(x, y, T[4] if y < 30 else T[3])
            t.nokta(x, y + 1, T[1])
    return t


def zemin_ot():
    r = random.Random(907)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 58, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.38) * 0.75:
            ot(t, x, 11, r.uniform(3, 8), [C[1], C[2], O[2], O[3], O[4]], r, 3, 2)
        if yog[x] > 0.52 and r.random() < 0.6:
            t.nokta(x, 11, C[2])
            t.nokta(x, 12, C[1])
    for _ in range(20):
        x, w_ = r.randrange(W), r.randint(3, 6)
        t.kutu(x, 10, w_, 2, S_[2])
        t.kutu(x, 10, w_ - 1, 1, S_[4])
    return t


def on_plan():
    """Koyu ön plan: kaya omuzları, genç çam uçları, eğrelti."""
    r = random.Random(908)
    h = 128
    t = Tuval(W, h, True)
    y0 = sirt_cizgisi(W, 93, 6, r, [(1, 0.7), (3, 0.5), (5, 0.3)])
    for x0, u, b in ((190, 80, 25), (806, 62, 24)):
        for i in range(-u, u):
            y0[(x0 + i) % W] -= b * (1 - (abs(i) / u) ** 2)
    for x in range(W):
        for y in range(int(y0[x]), h):
            t.nokta(x, y, GO[1] if y - y0[x] < 3 + 6 * BAYER[y % 4, x % 4] else GO[0])
    for x0, k in ((150, 1.0), (222, 0.7), (806, 0.9)):                     # kayalar
        w_, hh = int(54 * k), int(27 * k)
        for yy in range(hh):
            g = w_ * (0.5 + 0.5 * math.sqrt(yy / hh))
            for xx in range(int(g)):
                q = xx / g
                t.nokta(x0 - g / 2 + xx, y0[x0] + 6 - hh + yy, GO[2] if yy < 2 or q < 0.1 else (GO[1] if q < 0.45 else GO[0]))
    for x, b in ((104, 30), (258, 34), (762, 32), (858, 26)):
        cam(t, x, int(y0[x]) + 5, b, [GO[0], GO[1], GO[1]], r, 0.26)
    for x in range(0, W, 2):
        k = 0.5 + 0.5 * math.sin(math.tau * 2 * x / W + 2.0) * math.sin(math.tau * 5 * x / W)
        ot(t, x, int(y0[x]) + 2, r.uniform(4, 9) + 11 * max(0, k - 0.55), [GO[0], GO[1], GO[1], GO[2]], r, 3, 3)
    return t


def kaya(t, x, taban, w, h, r):
    """Köşeli kaya: düz yüzler, çatlak, tepesinde yosun; dibi otun içinde kaybolur."""
    n = 7
    ust = [(x - w / 2, 0.0)] + [(x - w / 2 + w * (i + r.uniform(0.2, 0.7)) / n, h * (1 - abs((i + 0.5) / n - 0.45) ** 1.6 * 2.6) * r.uniform(0.82, 1.0)) for i in range(n)] + [(x + w / 2, 0.0)]
    for (x0, h0), (x1, h1) in zip(ust, ust[1:]):
        yuz = 3 if h1 > h0 + 3 else (2 if h1 > h0 - 6 else 1)              # sola bakan yüz ışıkta
        for xx in range(round(x0), round(x1)):
            b = h0 + (h1 - h0) * (xx - x0) / max(1, x1 - x0)
            for y in range(int(b)):
                f = y / max(1, h)
                k = yuz - (1 if f < 0.42 + 0.10 * math.sin(xx * 0.21 + x) else 0) - (1 if f < 0.16 else 0)
                if y >= b - 2:
                    k = min(4, yuz + 1)
                t.nokta(xx, taban - y, S_[max(0, k)])
    for _ in range(3):                                                     # çatlak
        cx, cy = x + r.uniform(-0.28, 0.28) * w, h * r.uniform(0.45, 0.72)
        for _ in range(int(h * 0.38)):
            if t.dolu(cx, taban - cy):
                t.nokta(cx, taban - cy, S_[0])
            cx += r.choice((-1, 0, 0, 1))
            cy -= 1


def gecis():
    """Bölge sınırı: dağın eteği; kaya kütleleri, sık çam."""
    r = random.Random(909)
    w, h = 420, 226
    t = Tuval(w, h)
    tb = h - 3

    def zarf(x):
        return max(0.0, 1 - (abs(x - w / 2) / (w / 2 - 14)) ** 2.4)
    xs = list(range(36, w - 36, 12))
    r.shuffle(xs)
    for x in xs:
        cam(t, x, tb, (118 + 84 * r.random()) * (0.40 + 0.60 * zarf(x)), [C[0], C[0], C[1]], r, 0.2)
    for x, w_, hh in ((118, 92, 74), (176, 60, 48), (282, 104, 68), (236, 54, 40), (344, 58, 38), (66, 54, 32)):  # kırıklı kaya öbeği
        kaya(t, x, tb, w_, hh, r)
    xs = list(range(30, w - 30, 31))
    r.shuffle(xs)
    for x in xs:
        cam(t, x + r.randint(-5, 5), tb, (34 + 58 * r.random()) * (0.45 + 0.55 * zarf(x)), [C[0], C[1], C[2]], r, 0.23)
    for x in range(18, w - 16, 10):
        z = r.random()
        pal = [C[0], C[1], C[2], C[3]] if z < 0.6 else (K[:4] if z < 0.76 else O[:4])
        kume(t, x, tb - 5, 11, 4 + 9 * zarf(x), pal, r)
        ot(t, x, tb, r.uniform(5, 12), [C[0], C[1], O[1], O[2]], r, 4, 4)
    return t


# --- Oyun düzlemi süsleri ---
def sus_giris(t, r):
    """Yayın odası: kayaya gömülü beton giriş, ışıklı kapı, çatıda telsiz direği."""
    w, h, tb = t.w, t.h, t.h - 1
    n = gurultu(w, h, 16, r)
    for x in range(w):                                                     # arkasındaki kaya
        f = max(0.0, 1 - (abs(x - w * 0.52) / (w * 0.5)) ** 2.3)
        b = 92 * f * (0.86 + 0.14 * math.sin(x * 0.09))
        for y in range(int(b)):
            v = n[h - 1 - y, x] + (BAYER[y % 4, x % 4] - 0.5) * 0.14 + (0.1 if x < w * 0.4 else -0.05)
            t.nokta(x, tb - y, S_[4] if y > b - 3 else (S_[3] if v > 0.64 else (S_[2] if v > 0.38 else S_[1])))
    for i in range(96):                                                    # çapraz bağlı direk
        x = 46
        t.nokta(x, tb - 74 - i, M[2])
        t.nokta(x + 6 - i // 24, tb - 74 - i, M[1])
        if i % 8 < 7:
            t.nokta(x + (i % 8) * (6 - i // 24) / 7, tb - 74 - i, M[1])
    for y, u in ((-166, 7), (-154, 10), (-142, 13)):
        t.cizgi(48 - u, tb + y, 48 + u, tb + y, M[3])
        t.kutu(48 - u, tb + y - 2, 1, 5, M[3])
        t.kutu(48 + u, tb + y - 2, 1, 5, M[3])
    t.kutu(46, tb - 173, 4, 4, ALARM[3])
    kablo(t, 48, tb - 150, 8, tb - 30, 6, GO[1])
    kablo(t, 48, tb - 150, 124, tb - 62, 8, GO[1])
    for xx in range(-11, 12):                                              # çanak
        for yy in range(-11, 12):
            d = math.hypot(xx, yy * 1.25 + xx * 0.25)
            if d < 11:
                t.nokta(104 + xx, tb - 86 + yy, M[5] if d > 9.4 else (M[4] if xx < 0 else M[3]))
    t.cizgi(104, tb - 86, 92, tb - 94, M[1], 2)
    t.kutu(102, tb - 76, 5, 12, M[1])
    beton(t, 26, tb - 66, 90, 67, S_, 3, r, (30, 22), 0.6)
    beton(t, 20, tb - 72, 102, 9, S_, 4, r, None, 0.3)
    t.kutu(20, tb - 63, 102, 2, S_[1])
    t.kutu(54, tb - 47, 36, 48, S_[1])                                     # kapı
    t.kutu(57, tb - 44, 30, 45, M[1])
    for y in range(44):                                                    # aralıktan taşan ışık
        g = 13
        for x in range(g):
            t.nokta(57 + x, tb - 44 + y, L_[3] if x < 7 + 4 * BAYER[y % 4, x % 4] else L_[2])
    for y in (10, 26):
        t.kutu(70, tb - 44 + y, 17, 2, M[3])
    t.kutu(70, tb - 44, 2, 45, L_[1])
    t.kutu(83, tb - 24, 2, 5, M[4])
    isik(t, 63, tb - 22, 30, 34, A_[3], 0.42)
    for y in range(44):
        for x in range(13):
            t.nokta(57 + x, tb - 44 + y, L_[3] if x < 7 + 4 * BAYER[y % 4, x % 4] else L_[2])
    t.kutu(66, tb - 57, 12, 6, ALARM[1])                                   # yayın lambası
    t.kutu(68, tb - 56, 8, 3, ALARM[3])
    t.kutu(32, tb - 50, 14, 11, GO[0])                                     # pencere
    t.kutu(33, tb - 49, 12, 9, L_[1])
    t.kutu(38, tb - 49, 2, 9, S_[1])
    for x in range(4, w - 4, 7):
        ot(t, x, tb, r.uniform(5, 10), [C[1], C[2], O[2], O[3]], r, 4, 4)
    for x in (12, 128, 138):
        kume(t, x, tb - 5, 9, 7, [C[0], C[1], C[2], C[3]], r)


def sus_ambar(t, r):
    """Sığınak ambarı: kütük duvarlı depo, açık kapıdan görünen raflar, kapı feneri."""
    w, h, tb = t.w, t.h, t.h - 1
    for y in range(26, h):
        for x in range(8, w - 8):
            s = (y - 26) % 7
            c = G[3] if s == 0 else (G[2] if s < 4 else (G[1] if s < 6 else G[0]))
            if r.random() < 0.05:
                c = G[1]
            t.nokta(x, y, c)
    for x in (8, w - 13):
        t.kutu(x, 26, 5, h - 26, G[2])
        t.kutu(x, 26, 1, h - 26, G[4])
    for y in range(24):                                                    # alçak eğimli çatı: yosunlu tahta
        g = (w / 2 - 12) + y * 0.55
        for x in range(int(w / 2 - g), int(w / 2 + g)):
            c = G[1] if y % 6 == 5 else (G[2] if (x + y // 6 * 5) % 13 else G[0])
            if y == 0:
                c = G[4]
            if math.sin(x * 0.11 + y * 0.2) + r.random() > 1.35:
                c = C[2] if r.random() < 0.6 else C[3]
            t.nokta(x, 4 + y, c)
    t.kutu(2, 27, w - 4, 2, G[0])
    t.kutu(34, 36, 46, h - 36, G[0])                                       # kapı boşluğu
    t.kutu(37, 39, 40, h - 39, GO[0])
    for q in range(3):
        y = 48 + q * 10
        t.kutu(37, y, 40, 1, G[3])
        for k in range(5):
            if r.random() < 0.8:
                hh = r.randint(4, 7)
                t.kutu(39 + k * 8, y - hh, 6, hh, r.choice((KM[2], O[2], K[2], S_[4], A_[2])))
    isik(t, 57, 40, 22, 0, A_[1], 0.6, True, 34)
    t.kutu(80, 36, 22, h - 36, G[2])                                       # açık kanat
    for x in range(80, 102, 5):
        t.kutu(x, 36, 1, h - 36, G[0])
    t.cizgi(81, h - 4, 100, 40, G[3], 2)
    t.kutu(26, 38, 4, 1, M[2])                                             # fener
    t.kutu(25, 39, 5, 7, L_[3])
    t.kutu(25, 39, 5, 1, M[1])
    isik(t, 27, 43, 14, 14, A_[2], 0.6)
    t.kutu(25, 40, 5, 6, L_[3])
    ayak_otu(t, r, 9, 8, [C[1], C[2], O[2], O[3]])


def sus_cadir(t, r):
    """Sığınmacı çadırları: yamalı branda, ip, çamaşır."""
    w, tb = t.w, t.h - 1
    for cx, g, b, pal in ((34, 30, 38, KM), (84, 25, 31, [O[1], O[2], O[3], O[4]])):
        for y in range(b):
            f = y / b
            for x in range(int(-g * f), int(g * f) + 1):
                c = pal[2] if x < -g * f * 0.2 else pal[1]
                if x < -g * f + 2:
                    c = pal[3]
                if abs(x) < (y - b * 0.32) * 0.30:
                    c = GO[0]
                    if y > b * 0.6 and abs(x) < 3:
                        c = L_[1] if cx < 50 else GO[1]
                if (x, y) in ((-12, b - 12),):
                    c = K[2]
                t.nokta(cx + x, tb - b + y, c)
        t.cizgi(cx, tb - b - 5, cx, tb - b, G[2])
        t.kutu(cx - g * 0.62, tb - 12, 8, 7, K[1])
        t.cizgi(cx - 3, tb - b + 2, cx - g - 4, tb, G[3])
        t.cizgi(cx + 3, tb - b + 2, cx + g + 4, tb, G[1])
    kablo(t, 34, tb - 42, 84, tb - 35, 5, GO[1])
    for x, c in ((48, S_[4]), (58, K[2]), (67, KM[2])):
        t.kutu(x, tb - 33, 7, 9, c)
        t.kutu(x, tb - 33, 2, 9, KM[3])
    ayak_otu(t, r, 9, 7, [C[1], C[2], O[2], O[3]])


def sus_lab(t, r):
    """Prototip masası: branda altında taşınabilir soğutucu, ışıklı tüp."""
    w, tb = t.w, t.h - 1
    for x in range(2, w - 2):
        y = 6 + 6 * math.sin(x / w * math.pi)
        for yy in range(6):
            t.nokta(x, y + yy, S_[5] if yy == 0 else (S_[4] if (x // 9) % 2 else S_[3]))
    for x in (4, w - 7):
        t.kutu(x, 7, 2, tb - 6, M[2])
        t.kutu(x, 7, 1, tb - 6, M[4])
    t.kutu(9, tb - 18, w - 20, 3, M[4])
    t.kutu(9, tb - 15, w - 20, 2, M[1])
    for x in (12, w - 17):
        t.kutu(x, tb - 13, 2, 14, M[2])
    kutu3(t, 15, tb - 34, 21, 16, S_, 4)
    t.kutu(18, tb - 31, 15, 10, O[4])
    t.kutu(18, tb - 31, 15, 3, O[5])
    for x in (20, 24, 28):
        t.kutu(x, tb - 29, 2, 7, S_[5])
    isik(t, 26, tb - 22, 24, 16, O[4], 0.4)
    t.kutu(44, tb - 27, 3, 9, M[3])
    t.cizgi(45, tb - 27, 52, tb - 24, M[4], 2)
    t.kutu(57, tb - 22, 9, 4, S_[5])
    t.kutu(16, tb - 9, 18, 9, G[2])
    t.kutu(16, tb - 9, 18, 1, G[4])


def sus_bayrak(t, r):
    """Umut direği: elde dikilmiş uzun bayrak, dibinde mumlar ve fotoğraflar."""
    tb = t.h - 1
    t.kutu(8, 2, 2, tb - 1, G[2])
    t.kutu(8, 2, 1, tb - 1, G[4])
    for y in range(44):
        for x in range(17):
            if y > 38 and (x // 4) % 2:
                continue
            X = 10 + x + math.sin(y * 0.2) * x / 9
            c = K[3] if 10 < y < 22 else (A_[3] if 24 < y < 27 else KM[2 if x > 12 else 3])
            t.nokta(X, 5 + y, c)
    for x, b in ((1, 4), (14, 6), (18, 3), (23, 5)):
        t.kutu(x, tb - b, 2, b + 1, S_[5])
        t.nokta(x, tb - b - 1, L_[3])
        t.nokta(x, tb - b - 2, L_[2])
    for x, y in ((4, 6), (27, 5)):
        t.kutu(x, tb - y, 5, 6, G[3])
        t.kutu(x + 1, tb - y + 1, 3, 4, S_[4])


def sus_taslar(t, r):
    tas(t, 15, t.h, 26, 15, r)
    tas(t, 36, t.h, 15, 8, r)
    kume(t, 11, t.h - 15, 6, 2, [C[1], C[2], C[3]], r)
    for x in (4, 26, 44):
        ot(t, x, t.h - 1, 8, [C[1], C[2], O[2], O[3]], r, 5, 4)


def sus_cam(t, r):
    cam(t, 13, t.h - 1, t.h - 4, [C[0], C[1], C[2]], r, 0.24)
    cam(t, 28, t.h - 1, int(t.h * 0.6), [C[1], C[2], C[3]], r, 0.26)
    ot(t, 20, t.h - 1, 7, [C[1], C[2], O[2]], r, 8, 14)


# --- Kaynak yerleri ---
def sera(t, r, i):
    """Naylon sera: sıra sıra sebze; toplandıkça toprak kalır."""
    w, tb = t.w, t.h - 1
    for x in range(4, w - 4):
        f = (x - 4) / (w - 9)
        y0 = 4 + 8 * abs(2 * f - 1) ** 2.2
        for y in range(int(y0), tb - 9):
            if (x + y) % 2 == 0 and y > y0 + 1:
                c = M[4] if (x - y) % 31 < 6 else None
                if c is None or i == 2 and (x - y) % 31 > 2:
                    continue
                t.nokta(x, y, c)
        t.nokta(x, int(y0), S_[5] if i < 2 else S_[3])
        t.nokta(x, int(y0) + 1, M[3])
    for k in range(5):
        x = 4 + k * (w - 11) // 4
        f = (x - 4) / (w - 9)
        t.kutu(x, 4 + 8 * abs(2 * f - 1) ** 2.2, 2, tb, G[3] if k in (0, 4) else M[2])
    for x in range(6, w - 6):                                              # yükseltilmiş yatak
        t.kutu(x, tb - 11, 1, 3, T[2] if r.random() < 0.7 else T[3])
        t.kutu(x, tb - 8, 1, 9, G[3] if x % 19 < 1 else G[2])
    t.kutu(6, tb - 8, w - 12, 1, G[4])
    t.kutu(6, tb - 4, w - 12, 1, G[0])
    n = 9
    for k in range(n):
        x = 12 + k * (w - 24) / (n - 1)
        dolu = i == 0 or (i == 1 and k in (0, 1, 2))
        if dolu:
            b = r.uniform(18, 25)
            t.cizgi(x, tb - 11, x, tb - 11 - b, G[3])
            kume(t, x, tb - 12 - b * 0.55, 5, b * 0.5, [O[1], O[2], O[3], O[4]], r, 0.15)
            for q in range(4):
                xx, yy = x + r.randint(-4, 3), tb - 15 - r.random() * b * 0.75
                t.kutu(xx, yy, 3, 3, (K[3], K[3], A_[3])[k % 3])
                t.nokta(xx, yy, (K[5], K[5], A_[5])[k % 3])
        elif i == 1:
            kume(t, x, tb - 14, 4, 3, [O[1], O[2], O[3]], r)
            t.cizgi(x, tb - 11, x, tb - 24, G[2])
        else:
            t.cizgi(x, tb - 11, x + r.randint(-2, 2), tb - 11 - r.randint(3, 11), G[2])


def elma(t, r, i):
    """Bakımlı elma ağacı ve altındaki kasalar."""
    w, tb = t.w, t.h - 1
    renk = [O[0], O[1], O[2], O[3], O[4]] if i < 2 else [G[1], O[1], O[2]]
    agac(t, w // 2 - 6, tb, t.h * 0.86, 8, r, renk, [0.95, 0.75, 0.22][i])
    q = random.Random(44)
    k = 0
    for _ in range(4000):
        if k >= [26, 9, 0][i]:
            break
        x, y = q.randrange(8, w - 8), q.randrange(4, int(t.h * 0.66))
        if t.dolu(x, y) and t.dolu(x + 2, y + 1) and t.dolu(x - 1, y + 2):
            t.kutu(x, y, 3, 3, K[3] if q.random() < 0.7 else K[2])
            t.nokta(x, y, K[5])
            t.nokta(x + 2, y + 2, K[1])
            k += 1
    for s in range([2, 1, 1][i]):                                          # kasalar
        x0, y0 = w - 36 + s * 3, tb - 10 - s * 11
        for yy in range(10):
            for xx in range(22):
                t.nokta(x0 + xx, y0 + 1 + yy, G[4] if yy in (0, 5) else (G[3] if yy not in (4, 9) else GO[1]))
        if i < 2:
            for e in range(5):
                t.kutu(x0 + 1 + e * 4, y0 - 2, 4, 3, K[3])
                t.nokta(x0 + 1 + e * 4, y0 - 2, K[5])
        else:
            t.kutu(x0 + 1, y0 + 1, 20, 3, GO[0])
    t.cizgi(8, tb, 20, tb - 44, G[4], 2)                                   # merdiven
    t.cizgi(18, tb, 28, tb - 42, G[3], 2)
    for k in range(6):
        t.cizgi(10 + k * 2, tb - 6 - k * 7, 20 + k * 1.6, tb - 6 - k * 7, G[3])
    ayak_otu(t, r, 9, 7, [C[1], C[2], O[2], O[3]])


def revir(t, r, i):
    """Sahra reviri: haçlı çadır, önünde ilaç sandıkları."""
    w, tb = t.w, t.h - 1
    pal = [S_[2], S_[3], S_[4], S_[5]] if i < 2 else [S_[1], S_[2], S_[3], S_[4]]
    for y in range(8, tb + 1):
        f = min(1.0, (y - 8) / 20)
        x0, x1 = 6 + 14 * (1 - f), w - 8 - 14 * (1 - f)
        for x in range(int(x0), int(x1)):
            c = pal[2] if y > 28 else (pal[3] if x < w * 0.45 else pal[2])
            if y == 28 or x > x1 - 4:
                c = pal[1]
            if (x - 6) % 25 == 0 and y > 28:
                c = pal[1]
            if x < x0 + 2 or y < 10:
                c = pal[3]
            t.nokta(x, y, c)
    t.kutu(20, 14, 5, 13, K[3] if i < 2 else K[2])
    t.kutu(16, 18, 13, 5, K[3] if i < 2 else K[2])
    for y in range(26, tb + 1):                                            # açık giriş
        g = min(17, 5 + (y - 26) * 0.8)
        for x in range(int(-g), int(g)):
            t.nokta(52 + x, y, GO[0])
        t.kutu(52 - g - 2, y, 3, 1, pal[3])
        t.kutu(52 + g, y, 2, 1, pal[1])
    if i < 2:                                                              # içeride raf ve lamba
        t.kutu(50, 28, 4, 4, L_[3])
        isik(t, 52, 33, 15, 0, A_[1], 0.7, True, 26)
        t.kutu(39, 45, 26, 1, M[4])
        for k in range([6, 2][i]):
            t.kutu(40 + k * 4, 39, 3, 6, (S_[5], O[4], K[3])[k % 3])
    for k in range([3, 1, 0][i]):                                          # sandıklar
        x, y = ((70, 0), (87, 0), (78, 13))[k]
        kutu3(t, x, tb - 12 - y, 16, 13, S_, 4)
        t.kutu(x + 6, tb - 10 - y, 4, 9, K[3])
        t.kutu(x + 3, tb - 8 - y, 10, 4, K[3])
    if i == 2:
        kutu3(t, 72, tb - 5, 17, 6, S_, 3)
        t.kutu(74, tb - 5, 13, 3, GO[0])
    ayak_otu(t, r, 10, 7, [C[1], C[2], O[2], O[3]])


def sifa_tezgahi(t, r, i):
    """Şifalı ot kurutma tezgâhı: asılı demetler, kavanozlar."""
    w, tb = t.w, t.h - 1
    for x in (6, w - 9):
        t.kutu(x, 4, 3, tb - 3, G[2])
        t.kutu(x, 4, 1, tb - 3, G[4])
    t.kutu(3, 6, w - 6, 2, G[3])
    t.kutu(3, 24, w - 6, 1, G[1])
    n = 8
    for k in range(n):
        x = 13 + k * (w - 26) / (n - 1)
        if i == 0 or (i == 1 and k in (0, 2, 3)):
            t.nokta(x, 8, A_[3])
            kume(t, x, 14, 3.2, 6, [O[2], O[3], O[4], O[5]] if k % 3 else [K[2], K[3], K[4]], r)
        else:
            t.cizgi(x, 8, x, 10, A_[2])
    t.kutu(5, tb - 19, w - 10, 3, G[3])
    t.kutu(5, tb - 19, w - 10, 1, G[4])
    t.kutu(9, tb - 6, w - 18, 2, G[1])
    for x in (9, w - 13):
        t.kutu(x, tb - 16, 3, 17, G[1])
    for k in range([7, 3, 0][i]):
        x = 11 + k * 8
        t.kutu(x, tb - 27, 6, 8, (O[4], A_[4], S_[5])[k % 3])
        t.kutu(x, tb - 27, 1, 8, S_[5])
        t.kutu(x, tb - 28, 6, 2, (K[2], M[3])[k % 2])
    if i == 1:
        t.kutu(44, tb - 21, 6, 2, S_[4])
    if i < 2:
        kutu3(t, 20, tb - 15, 17, 9, S_, 4)
        t.kutu(27, tb - 14, 3, 7, K[3])
        t.kutu(25, tb - 12, 7, 3, K[3])
    ayak_otu(t, r, 11, 7, [C[1], C[2], O[2], O[3]])


def nobet_kulubesi(t, r, i):
    """Nöbet kulübesi: içindeki askıda tüfek ve şarjörler, yanında açık mermi sandığı."""
    w, tb = t.w, t.h - 1
    for y in range(12, tb + 1):
        for x in range(8, 48):
            s = (x - 8) % 7
            t.nokta(x, y, G[3] if s == 0 else (G[2] if s < 5 else G[1]))
    for y in range(9):                                                     # sac çatı
        for x in range(3, 54):
            t.nokta(x, 5 + y - (x - 3) * 0.06, M[4] if y == 0 else (P[2] if (x + y * 5) % 17 < 4 else (M[2] if x % 4 else M[1])))
    t.kutu(13, 18, 30, tb - 17, GO[0])
    t.kutu(13, 18, 30, 1, G[4])
    if i < 2:
        for k in range(4 if i == 0 else 1):                                # askıda tüfek
            x = 17 + k * 7
            t.kutu(x, 21, 1, 11, M[4])
            t.kutu(x - 1, 31, 3, 8, M[3])
            t.kutu(x - 1, 38, 3, 7, G[3])
        for k in range(8 if i == 0 else 3):                                # fişeklik
            t.kutu(15 + k * 3, tb - 11, 2, 5, A_[4])
            t.nokta(15 + k * 3, tb - 12, P[4])
        t.kutu(13, tb - 7, 30, 2, G[3])
    else:
        t.kutu(13, tb - 7, 30, 2, G[1])
        for k in range(4):
            t.kutu(17 + k * 7, 24, 2, 1, M[2])
    t.kutu(5, 16, 5, 7, L_[3] if i < 2 else M[1])                          # fener
    t.kutu(5, 16, 5, 1, M[1])
    if i < 2:                                                              # sandık
        for k in range(2 if i == 0 else 1):
            kutu3(t, 50 + k * 4, tb - 11 - k * 12, 22, 12, O, 2)
            t.kutu(54 + k * 4, tb - 7 - k * 12, 13, 4, A_[4])
        y = tb - 13 - (12 if i == 0 else 0)
        for k in range(6):
            t.kutu(53 + k * 3 + (4 if i == 0 else 0), y - 1, 2, 3, A_[4])
            t.nokta(53 + k * 3 + (4 if i == 0 else 0), y - 2, P[4])
    else:
        kutu3(t, 51, tb - 8, 22, 9, [O[0], O[1], O[2]], 1)
        t.kutu(53, tb - 8, 18, 4, GO[0])
    ayak_otu(t, r, 9, 7, [C[1], C[2], O[2], O[3]])


URET = {
    'uzak': uzak, 'kapi': kapi, 'orman': orman, 'yakin': yakin,
    'zemin': zemin, 'zemin_ot': zemin_ot, 'on_plan': on_plan, 'gecis': gecis,
    'sus_giris': lambda: tek(146, 178, sus_giris, 921), 'sus_ambar': lambda: tek(116, 78, sus_ambar, 922),
    'sus_cadir': lambda: tek(118, 48, sus_cadir, 923), 'sus_lab': lambda: tek(74, 48, sus_lab, 924),
    'sus_bayrak': lambda: tek(34, 82, sus_bayrak, 925), 'sus_taslar': lambda: tek(50, 20, sus_taslar, 926),
    'sus_cam': lambda: tek(42, 58, sus_cam, 927), 'sus_masa': lambda: tek(46, 38, masa, 928),
    'sus_cali': lambda: sus_cali([C[0], C[1], C[2], O[3], O[4]], 44, 26, 930),
    'kaynak_yiyecek_a': lambda: uc_kare(100, 50, sera, 941), 'kaynak_yiyecek_b': lambda: uc_kare(108, 92, elma, 942),
    'kaynak_ilac_a': lambda: uc_kare(108, 58, revir, 943), 'kaynak_ilac_b': lambda: uc_kare(76, 54, sifa_tezgahi, 944),
    'kaynak_mermi_a': lambda: uc_kare(80, 60, nobet_kulubesi, 945), 'kaynak_mermi_b': lambda: uc_kare(80, 40, siper, 946),
    'kaynak_odul_yiyecek': lambda: uc_kare(52, 38, el_arabasi('yiyecek'), 951),
    'kaynak_odul_mermi': lambda: uc_kare(52, 38, el_arabasi('mermi'), 952),
    'kaynak_odul_ilac': lambda: uc_kare(52, 38, el_arabasi('ilac'), 953),
}

if __name__ == '__main__':
    calistir('siginak', URET)
