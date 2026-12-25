#!/usr/bin/env python3
"""Bölge ortamının özgün çizimleri (bugün yalnız `baslangic`: "Orman kenarı").
Kullanım: python3 tools/art/gen_ortam.py [ad ...]     (adsız: hepsi)
Yazdığı yer: assets/environment/baslangic/ortam/*.png. Belirlenimci: aynı kod aynı baytları verir.
Katman adları `data/ambience/baslangic.tres` ile eşleşir. Renkler `ortam_cizim.AILE`."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortam_cizim import AILE, BAYER, Tuval, agac, cali, cam, dal, gurultu, kume, ot, tas  # noqa: E402

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
CIKTI = os.path.join(KOK, 'assets', 'environment', 'baslangic', 'ortam')
W = 1024
G, K, A_, O, T, S_, M, P = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas'))


def sirt_cizgisi(w, taban, genlik, r, dalgalar):
    f = [(k, r.uniform(0, math.tau), g) for k, g in dalgalar]
    return [taban + genlik * sum(g * math.sin(math.tau * k * x / w + p) for k, p, g in f) for x in range(w)]


# --- Arka plan katmanları (yatayda dikişsiz) ---
def uzak():
    """Sisli iki sırt; öndekinin tepesinde uzak ağaç dokusu."""
    r = random.Random(11)
    h = 170
    t = Tuval(W, h, True)
    y1 = sirt_cizgisi(W, 62, 30, r, [(1, 0.6), (2, 0.5), (3, 0.35), (7, 0.08), (13, 0.04)])
    y2 = sirt_cizgisi(W, 108, 20, r, [(2, 0.6), (3, 0.5), (5, 0.3), (11, 0.08)])
    for x in range(W):
        for y in range(int(y1[x]), h):
            t.nokta(x, y, S_[3] if y - y1[x] > 10 + 26 * BAYER[y % 4, x % 4] else S_[2])
    for x in range(0, W):
        d = 2 + 3 * abs(math.sin(x * 0.9)) * r.random() + (3 if r.random() < 0.12 else 0)
        for y in range(int(y2[x] - d), h):
            t.nokta(x, y, S_[2] if y - y2[x] > 8 + 30 * BAYER[y % 4, x % 4] else O[1])
    return t


def orman_uzak():
    """Orta uzak: çam ve çıplak ağaç tepeleri, tek tük elektrik direği ve teli."""
    r = random.Random(23)
    h = 170
    t = Tuval(W, h, True)
    y0 = sirt_cizgisi(W, 118, 12, r, [(1, 0.5), (3, 0.5), (4, 0.4)])
    # Elektrik hattı: üç kafes direk, sarkan tel
    direk = [(150, 96), (520, 104), (830, 92)]
    tepe = []
    for x, b in direk:
        by = int(y0[x]) + 6
        for i in range(b):
            f = i / b
            g = round(1 + f * 6)
            t.nokta(x - g, by - b + i, G[1])
            t.nokta(x + g, by - b + i, G[1])
            if i % 9 < 9:
                k = (i % 9) / 9
                t.nokta(round(x - g + 2 * g * k), by - b + i, G[1])
        for dy, u in ((8, 13), (20, 17)):
            t.cizgi(x - u, by - b + dy, x + u, by - b + dy, G[1])
            t.nokta(x - u, by - b + dy + 1, G[1])
            t.nokta(x + u, by - b + dy + 1, G[1])
        tepe.append((x, by - b + 8))
    for i in range(3):
        (xa, ya), (xb, yb) = tepe[i], tepe[(i + 1) % 3]
        if xb < xa:
            xb += W
        for x in range(xa, xb):
            f = (x - xa) / (xb - xa)
            t.nokta(x, round(ya + (yb - ya) * f + 26 * 4 * f * (1 - f)), G[1])
    # Ağaçlar: kümeler hâlinde yükselen siluet
    yog = gurultu(W, 2, 70, r, True)[0]
    xs = []
    x = 0
    while x < W:
        xs.append(x)
        x += r.randint(5, 12)
    r.shuffle(xs)
    for x in xs:
        b = 24 + 44 * yog[x] + r.uniform(-8, 10)
        by = int(y0[x]) + 14
        z = r.random()
        if z < 0.45:
            cam(t, x, by, b * 1.1, [O[0], O[1], O[2]], r, 0.24)
        elif z < 0.72:
            kume(t, x, by - b * 0.55, b * 0.24, b * 0.34, r.choice(([K[1], K[2], K[3]], [A_[0], A_[1], A_[2]], [K[0], K[1], K[2]])), r)
            t.cizgi(x, by, x, by - b * 0.4, G[1])
        else:
            u = []
            dal(t, x, by, r.uniform(-0.05, 0.05), b * 0.42, 2, [G[1], G[1], G[2], G[2]], r, u, ince=0.7)
    for x in range(W):
        yy = y0[x] + 6 + 3 * math.sin(x * 0.21) * math.sin(x * 0.07)
        for y in range(int(yy), h):
            t.nokta(x, y, O[1] if (y - yy) > 14 * BAYER[y % 4, x % 4] + 3 else O[2])
    return t


def orman_orta():
    """Orta orman: çıplak ve kızıl yapraklı gövdeler, altında sık çalı."""
    r = random.Random(37)
    h = 230
    t = Tuval(W, h, True)
    taban = h - 26
    # dip çalılık (arka sıra)
    for x in range(0, W, 9):
        kume(t, x, taban - r.uniform(2, 9), 11, r.uniform(9, 17), [G[0], O[0], O[1], O[2]], r)
    yerler = [(40, 150, 7, K), (92, 105, 4, None), (246, 120, 5, None), (300, 150, 6, A_), (344, 104, 4, K),
              (520, 128, 5, None), (566, 158, 7, K), (716, 168, 8, None), (770, 118, 5, K), (926, 160, 7, A_), (980, 110, 4, None)]
    for x, b, k, y in yerler:
        agac(t, x, taban + 4, b, k, r, y[:5] if y else None, 0.72)
    for x in range(0, W, 7):
        z = r.random()
        pal = [G[0], O[0], O[1], O[2], O[3]] if z < 0.62 else ([K[0], K[1], K[2], K[3]] if z < 0.86 else [A_[0], A_[1], A_[2]])
        kume(t, x, taban + r.uniform(4, 12), 10, r.uniform(7, 13), pal, r)
    for x in range(W):
        for y in range(taban + 10, h):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
    return t


def orman_yakin():
    """Oyun düzleminin hemen arkası: az sayıda iri gövde, yıkık çit, eğik direk, otluk."""
    r = random.Random(52)
    h = 250
    t = Tuval(W, h, True)
    taban = h - 10
    agaclar = [(70, 186, 11, K, 0.75), (118, 120, 5, None, 0), (520, 190, 10, None, 0), (566, 120, 5, A_, 0.7)]
    for x, b, k, y, s in agaclar:
        agac(t, x, taban, b, k, r, y[:5] if y else None, s)
    # telefon direği: eğik, telleri kopuk
    for i in range(150):
        x = 800 + i * 0.07
        for j, c in enumerate((G[2], G[1], G[0])):
            t.nokta(x + j, taban - i, c)
    t.cizgi(795, taban - 138, 826, taban - 142, G[1], 2)
    t.cizgi(799, taban - 126, 822, taban - 129, G[1], 2)
    for x in (796, 803, 818, 825):
        t.kutu(x, taban - 144, 2, 3, S_[2])
    # kopuk tel: kesintisiz iner, ucu otların arasında yere değer
    onceki = (826, taban - 140)
    for k in range(1, 15):
        f = k / 14
        yeni = (826 + 24 * f ** 0.7, taban - 140 + 139 * f)
        t.cizgi(*onceki, *yeni, G[0])
        onceki = yeni
    t.cizgi(*onceki, onceki[0] + 9, onceki[1], G[0])
    # yıkık tahta çit parçaları
    for bas, son in ((210, 330), (505, 585), (842, 900)):
        x = bas
        while x < son:
            b = r.randint(20, 30)
            if r.random() < 0.14:
                x += 7
                continue
            e = r.choice((0, 0, 0, 0.12, -0.1))
            for i in range(b):
                for j in range(4):
                    t.nokta(x + j + i * e, taban - i, G[2] if j == 0 else (G[1] if j < 3 else G[0]))
            x += 6
        t.cizgi(bas - 2, taban - 17, son, taban - 16 + r.randint(-1, 1), G[1], 2)
        t.cizgi(bas - 2, taban - 8, son, taban - 7, G[1], 2)
    # otluk ve çalılar: zemine kesintisiz bağ
    for x, w_, hh, pal in ((30, 60, 22, O[:5]), (170, 70, 24, K[:5]), (360, 80, 26, O[:5]), (460, 54, 18, A_[:4]), (600, 64, 20, O[:5]),
                           (735, 76, 26, K[:5]), (880, 60, 18, O[:5]), (975, 72, 24, A_[:4])):
        cali(t, x, taban + 2, w_, hh, pal, r)
    for x in range(0, W, 3):
        if r.random() < 0.8:
            ot(t, x, taban + 3, r.uniform(5, 13), [O[0], O[1], O[1], O[2], O[3]], r, 4, 4)
    for x in range(W):
        for y in range(taban + 1, h):
            t.nokta(x, y, O[0])
    return t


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


# --- Zemin ---
def zemin():
    """Dünyayla kayan sakin zemin: çiğnenmiş yol, altında bantlar hâlinde koyulaşan toprak."""
    r = random.Random(71)
    h = 120
    t = Tuval(W, h, True)
    ust = gurultu(W, 2, 38, r, True)[0]
    n1 = gurultu(W, h, 22, r, True)
    n2 = gurultu(W, h, 5, r, True)
    for x in range(W):
        # yüzey kabartısı: 0..3 px'lik yumuşak tümsekler (doku `ground_rise` kadar yukarıdan çizilir)
        y0 = round(3 - 3.4 * max(0.0, ust[x] - 0.12))
        for y in range(y0, h):
            d = y - y0
            # derinlik 0..1 bantları; sınırlar gürültüyle dalgalı, 4x4 düzenli geçişli
            v = 4.6 - d / 9.0 + (n1[y, x] - 0.5) * 1.6 + (BAYER[y % 4, x % 4] - 0.5) * 0.55
            if d < 2:
                v = 5.0 + (ust[x] - 0.5)
            k = max(0, min(5, int(v)))
            t.nokta(x, y, T[k])
    # yol izleri: yatay kısa çizgiler (tekerlek ve ayak)
    for _ in range(150):
        x, y, u = r.randrange(W), r.randint(4, 15), r.randint(5, 22)
        c = T[r.choice((3, 5, 5))]
        for i in range(u):
            if r.random() < 0.85:
                t.nokta(x + i, y, c)
    for _ in range(46):
        x, y = r.randrange(W), r.randint(5, 34)
        w_ = r.randint(2, 5)
        t.kutu(x, y, w_, max(1, w_ // 2), T[4 if y < 18 else 3])
        t.cizgi(x, y + max(1, w_ // 2), x + w_, y + max(1, w_ // 2), T[1])
    # toprağın içi: kök, gömülü taş ve soluk damar (dibi boş kara bant kalmasın)
    for _ in range(15):
        x, y, a = r.randrange(W), r.randint(12, 24), r.choice((-1, 1))
        for i in range(r.randint(26, 60)):
            x += a if r.random() < 0.8 else 0
            y += 1 if r.random() < 0.42 else 0
            t.nokta(x, y, T[4] if y < 30 else T[3])
            t.nokta(x, y + 1, T[1])
            if r.random() < 0.06:
                for k in range(r.randint(4, 10)):
                    t.nokta(x - a * k * 0.4, y + k, T[3])
    for _ in range(34):
        x, y, w_ = r.randrange(W), r.randint(20, 66), r.randint(4, 11)
        hh = max(2, w_ // 2)
        for yy in range(hh):
            g = w_ * (0.6 + 0.4 * math.sin(math.pi * (yy + 0.6) / hh))
            for xx in range(int(g)):
                t.nokta(x - g / 2 + xx, y + yy, S_[2] if yy == 0 and y < 44 else (S_[1] if yy < hh * 0.6 else S_[0]))
    # dökülmüş yapraklar
    for _ in range(170):
        x, y = r.randrange(W), int(abs(r.gauss(0, 7))) + 4
        t.nokta(x, y, r.choice((K[2], K[3], A_[2], A_[3], K[1])))
        if r.random() < 0.5:
            t.nokta(x + 1, y, r.choice((K[2], K[1], A_[1])))
    return t


def zemin_ot():
    """Zeminin üst kenarını örten seyrek ot ve yaprak; ayakların önünde durur (en çok 7 px)."""
    r = random.Random(72)
    h = 16
    t = Tuval(W, h, True)
    yog = gurultu(W, 2, 60, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.36) * 0.75:
            ot(t, x, 11, r.uniform(3, 8), [O[1], O[2], O[2], O[3], O[4]], r, 3, 2)
    for x in range(W):
        if yog[x] > 0.5 and r.random() < 0.7:
            t.nokta(x, 11, O[2])
            t.nokta(x, 12, O[1])
    for _ in range(26):
        x = r.randrange(W)
        kume(t, x, 11, r.uniform(3, 7), 2, K[1:5], r)
    return t


# --- Ön plan ---
def on_plan():
    """Ekranın altını toplayan koyu toprak kabartısı ve otlar; birkaç yerde zemin çizgisini aşan küme (bel hizası)."""
    r = random.Random(81)
    h = 128
    t = Tuval(W, h, True)
    g = AILE['golge']
    y0 = sirt_cizgisi(W, 92, 6, r, [(1, 0.7), (3, 0.5), (5, 0.3)])
    # kümeler: (x, yarı genişlik, tür)
    kumeler = ((150, 46, 'ot'), (690, 58, 'cit'))
    for x, u, _ in kumeler:
        for i in range(-u - 26, u + 27):
            f = max(0.0, 1 - (abs(i) / (u + 26)) ** 2)
            y0[(x + i) % W] -= 26 * f ** 1.3
    for x in range(W):
        for y in range(int(y0[x]), h):
            t.nokta(x, y, g[1] if y - y0[x] < 3 + 6 * BAYER[y % 4, x % 4] else g[0])
    for x in range(0, W, 2):
        k = 0.5 + 0.5 * math.sin(math.tau * 2 * x / W + 1.0) * math.sin(math.tau * 5 * x / W)
        ot(t, x, int(y0[x]) + 2, r.uniform(4, 9) + 12 * max(0, k - 0.55), [g[0], g[1], g[1], g[2]], r, 3, 3)
    for x, u, tur in kumeler:
        if tur == 'cit':                                                  # devrik çit ucu
            for dx, b, e in ((-24, 34, -0.10), (-6, 40, 0.05), (14, 30, 0.22)):
                yb = int(y0[(x + dx) % W]) + 4
                for i in range(b):
                    for j in range(5):
                        if i > b - 3 and j in (0, 4):
                            continue
                        t.nokta(x + dx + j + i * e, yb - i, g[2] if j == 0 else (g[1] if j < 3 else g[0]))
            for q in (0, 1, 2):
                t.cizgi(x - 34, y0[x] - 14 + q, x + 34, y0[x] - 20 + q, g[2] if q == 0 else g[0])
        for i in range(-u, u + 1, 3):
            f = 1 - (abs(i) / (u + 1)) ** 2
            ot(t, x + i, int(y0[(x + i) % W]) + 2, 8 + 20 * f * r.uniform(0.6, 1.0), [g[0], g[1], g[1], g[2]], r, 2, 3)
    # eğreltiler
    for x in (120, 178, 420, 655, 726, 930):
        for a in (-1.2, -0.75, -0.35, 0.15, 0.6, 1.05):
            u = r.randint(22, 34)
            px, py = float(x), float(y0[x] + 3)
            ac = a * 0.6
            for i in range(u):
                ac += a * 0.045
                px += math.sin(ac)
                py -= math.cos(ac)
                t.nokta(px, py, g[1])
                if i > 5 and i % 3 == 0:
                    for q in range(1, max(2, int(6 * (1 - i / u)) + 1)):
                        t.nokta(px - q * math.cos(ac), py - q * 0.5, g[1])
                        t.nokta(px + q * math.cos(ac), py + q * 0.2, g[1])
    return t


# --- Bölge sınırı ---
def gecis():
    """Komşu bölgeyle sınırı örten sık koru: çamlar, kalın gövdeler, dipte geçit vermez çalı (tek parça, aynalanır)."""
    r = random.Random(91)
    w, h = 420, 226
    t = Tuval(w, h)
    taban = h - 3
    def yer(x):                                                            # kenarlara doğru alçalan zarf
        return max(0.0, 1 - (abs(x - w / 2) / (w / 2 - 14)) ** 2.4)
    xs = list(range(34, w - 34, 13))
    r.shuffle(xs)
    for x in xs:
        cam(t, x, taban, (110 + 84 * r.random()) * (0.42 + 0.58 * yer(x)), [O[0], O[0], O[1]], r, 0.2)
    xs = list(range(44, w - 44, 21))
    r.shuffle(xs)
    for x in xs:
        cam(t, x + r.randint(-5, 5), taban, (84 + 70 * r.random()) * (0.42 + 0.58 * yer(x)), [O[0], O[1], O[2]], r, 0.23)
    for x, b, k, y in ((96, 150, 7, K), (178, 176, 9, None), (262, 168, 8, A_), (334, 140, 7, K)):
        agac(t, x, taban, b, k, r, y[:5] if y else None, 0.75)
    for x in range(26, w - 20, 12):
        z = r.random()
        pal = [G[0], O[0], O[1], O[2]] if z < 0.6 else (K[:4] if z < 0.85 else A_[:4])
        hh = (20 + 26 * r.random()) * (0.45 + 0.55 * yer(x))
        kume(t, x, taban - hh * 0.45, 13, hh * 0.55, pal, r)
        kume(t, x + 5, taban - hh * 0.2, 12, hh * 0.35, [O[0], O[1], O[2]], r)
    for x in range(14, w - 14):
        for y in range(int(taban - 12 * min(1.0, yer(x) * 3)), taban):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
        if x % 3 == 0:
            ot(t, x, taban, r.uniform(5, 13), O[0:4], r, 4, 4)
    return t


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


# --- Oyun düzlemi süsleri ---
def sus_cit():
    """Yerleşimin arkasını bağlayan yama işi çit: kalas, sac levha, çuval bezi (dikişsiz 256 px)."""
    r = random.Random(61)
    w, h = 256, 44
    t = Tuval(w, h, True)
    x = 0
    KM = AILE['kumas']
    while x < w:
        z = r.random()
        if z < 0.68 or x > w - 26:
            b = r.randint(28, 36)
            g = min(r.choice((5, 6, 6, 7)), w - x)
            ton = r.choice((0, 0, 1))
            for i in range(b):
                for j in range(g):
                    c = G[2 + ton] if j == 0 else (G[1 + ton] if j < g - 1 else G[0])
                    if r.random() < 0.05:
                        c = G[1]
                    if i > b - 3 and (j == 0 or j == g - 1):
                        continue
                    t.nokta(x + j, h - 1 - i, c)
            x += g
        elif z < 0.88:
            g = r.randint(18, 24)
            b = r.randint(26, 32)
            for i in range(b):
                for j in range(g):
                    c = M[2] if j % 4 == 0 else (M[1] if j % 4 < 3 else M[0])
                    if i > b - 2:
                        c = M[3]
                    if gur(r) and r.random() < 0.10:
                        c = P[1]
                    t.nokta(x + j, h - 1 - i, c)
            for _ in range(3):
                kume(t, x + r.randint(3, g - 3), h - r.randint(4, b), 3, 3, P[0:3], r)
            x += g
        else:
            g = 20
            for i in range(27):
                for j in range(g):
                    t.nokta(x + j, h - 1 - i + round(2 * math.sin(j / g * math.pi)), KM[1] if (j // 3) % 2 else KM[0])
            x += g
    for y in (13, 27):
        for xx in range(w):
            t.nokta(xx, h - y, G[3] if r.random() < 0.9 else G[2])
            t.nokta(xx, h - y + 1, G[1])
    return t


def gur(_r):
    return True


def tek(w, h, f, tohum):
    t = Tuval(w, h)
    f(t, random.Random(tohum))
    return t


def sus_cali(renk, w, h, tohum):
    return tek(w, h, lambda t, r: (cali(t, w / 2, h, w * 0.92, h * 0.8, renk, r), ot(t, w * 0.2, h - 1, 9, O[1:4], r, 5, 5), ot(t, w * 0.8, h - 1, 8, O[1:4], r, 5, 5)), tohum)


def sus_ot(t, r):
    ot(t, 12, t.h - 1, 15, O[1:5], r, 12, 8)


def sus_kutuk(t, r):
    """Yosunlu kütük."""
    y = t.h - 9
    for x in range(2, 44):
        for j in range(8):
            c = [G[3], G[2], G[2], G[1], G[1], G[1], G[0], G[0]][j]
            if r.random() < 0.12:
                c = G[1]
            t.nokta(x, y + j + (1 if x > 34 else 0), c)
    for yy in range(8):
        for xx in range(5):
            if (xx - 2) ** 2 / 6 + (yy - 3.5) ** 2 / 15 < 1:
                t.nokta(42 + xx, y + yy + 1, G[4] if (xx + yy) % 3 else G[2])
    kume(t, 14, y + 1, 9, 3, O[1:5], r)
    ot(t, 6, t.h - 1, 8, O[1:4], r, 6, 5)
    ot(t, 30, t.h - 1, 6, O[1:4], r, 5, 6)


def sus_taslar(t, r):
    tas(t, 11, t.h, 18, 10, r)
    tas(t, 25, t.h, 11, 6, r)
    ot(t, 18, t.h - 1, 8, O[1:4], r, 5, 4)
    kume(t, 8, t.h - 10, 4, 2, O[1:4], r)


def sus_yikinti(t, r):
    """Yıkık tuğla köşe: çöken duvar, pencere boşluğu, sarmaşık."""
    w, h = t.w, t.h
    ust = [0] * w
    for x in range(w):
        f = x / w
        ust[x] = int(h * (0.10 + 0.72 * max(0, f - 0.12) ** 0.8) + 3 * math.sin(x * 0.7) * r.random())
    for y in range(h):
        for x in range(4, w - 2):
            if y < ust[x] or (24 <= x < 37 and 20 <= y < 40):
                continue
            s = y // 5
            hx = (x + (4 if s % 2 else 0)) % 9
            if y % 5 == 4 or hx == 8:
                c = S_[0]
            else:
                c = [P[1], S_[2], S_[2], P[0], S_[1]][(s * 7 + (x + (4 if s % 2 else 0)) // 9 * 3) % 5]
                if y % 5 == 0 and hx < 7:
                    c = S_[3] if c in (S_[2], S_[1]) else P[2]
            t.nokta(x, y, c)
    t.cizgi(22, 41, 38, 41, S_[3], 2)
    t.cizgi(24, 18, 37, 18, G[2], 2)
    for x, y, rr in ((8, 16, 6), (12, 30, 7), (7, 44, 7), (18, 52, 7), (44, 50, 6)):
        kume(t, x, y, rr, rr, [O[0], O[1], O[2], K[2], O[3]], r)
    for x in range(w - 24, w, 6):
        tas(t, x, h, r.randint(5, 10), r.randint(3, 6), r)
    for x in range(4, w, 9):
        ot(t, x, h - 1, 8, O[1:4], r, 4, 4)


def sus_fici(t, r):
    """Pas tutmuş iki varil ve lastik."""
    for bx, b in ((3, 21), (17, 17)):
        for i in range(b):
            for j in range(12):
                c = [M[3], M[2], M[2], M[2], M[1], M[1], M[1], M[1], M[1], M[0], M[0], M[0]][j]
                if i in (0, b // 2, b - 1):
                    c = M[3] if j < 6 else M[1]
                elif r.random() < 0.18:
                    c = P[1] if j < 7 else P[0]
                t.nokta(bx + j, t.h - 1 - i, c)
    for yy in range(12):
        for xx in range(14):
            d = math.hypot(xx - 6.5, yy - 5.5)
            if 2.6 < d < 6.6:
                t.nokta(31 + xx, t.h - 12 + yy, S_[1] if d > 5 and xx < 7 else S_[0])
    ot(t, 30, t.h - 1, 7, O[1:4], r, 5, 5)


def sus_tabela(t, r):
    """Paslanmış yol tabelası (yazısız, ok izi)."""
    h = t.h
    t.kutu(13, 14, 2, h - 14, M[2])
    t.kutu(14, 14, 1, h - 14, M[0])
    for yy in range(16):
        for xx in range(27):
            c = M[4] if yy in (0, 15) or xx in (0, 26) else AILE['ot'][1]
            if r.random() < 0.12:
                c = P[1]
            t.nokta(xx, yy + round(xx * 0.1), c)
    t.cizgi(6, 9, 19, 10, M[4], 2)
    t.cizgi(16, 6, 20, 10, M[4])
    t.cizgi(16, 14, 20, 11, M[4])
    ot(t, 14, h - 1, 9, O[1:4], r, 7, 5)


def sus_yer():
    """Bina önü zemin lekesi: çiğnenmiş koyu toprak, saman, birkaç kalas (dikişsiz 128 px)."""
    r = random.Random(66)
    t = Tuval(128, 14, True)
    n = gurultu(128, 14, 14, r, True)
    for x in range(128):
        for y in range(14):
            v = n[y, x] + 0.42 - y / 16
            if y < 2 or v > BAYER[y % 4, x % 4] * 0.55 + 0.32:
                t.nokta(x, y, T[1] if y < 2 else T[2])
    for _ in range(26):
        x, y = r.randrange(128), r.randint(2, 9)
        t.cizgi(x, y, x + r.randint(2, 5), y + r.choice((0, 0, 1)), AILE['amber'][r.choice((1, 2))])
    return t


# --- Kaynak yerleri: yan yana üç kare (dolu, yarı, boş) ---
def uc_kare(w, h, f, tohum, pay=5):
    """`pay`: iki yanda taşan ot ve yaprak için boşluk; çizimler `w` genişliğe göre yerleşir."""
    en = w + pay * 2
    t = Tuval(en * 3, h)
    for i in range(3):
        k = Kaydir(w, h, pay)
        f(k, random.Random(tohum), i)
        for y, x in zip(*k.g.a[..., 3].nonzero()):
            t.a[y, i * en + x] = k.g.a[y, x]
    return t


class Kaydir(Tuval):
    """Çizimi `pay` px içeriden yazan tuval: w dışına taşan ot kesilmez."""

    def __init__(self, w, h, pay):
        super().__init__(w, h)
        self.pay = pay
        self.g = Tuval(w + pay * 2, h)
        self.a = self.g.a[:, pay:pay + w]                                  # doğrudan erişim aynı belleği görür

    def nokta(self, x, y, c):
        self.g.nokta(int(x) + self.pay, y, c)

    def dolu(self, x, y):
        return self.g.dolu(int(x) + self.pay, y)


def kesik(t, x, y, w):
    """Testere izi: açık renkli kesit."""
    for j in range(w):
        t.nokta(x + j, y, G[4])
        t.nokta(x + j, y + 1, G[3])


def odun_kuru(tohum, yaprak):
    def f(t, r, i):
        cx, tb = t.w // 2, t.h - 1
        if i == 0:
            agac(t, cx, tb, t.h * 0.78, 9, r, yaprak, 0.5)
            kertik(t, cx, tb - 15)
            yigin(t, cx + 17, tb, 1)
        elif i == 1:
            b = int(t.h * 0.42)
            u = []
            dal(t, cx, tb, 0.02, b, 9, G, r, u, derin=6, ince=0.75)
            tepe = [x for x in range(t.w) if t.dolu(x, tb - b + 3)]
            kesik(t, min(tepe), tb - b - 1, len(tepe))
            for s, yy, uz in ((-1, b * 0.62, 13), (1, b * 0.8, 10)):
                px, py = cx + s * 3, tb - yy
                for k in range(uz):
                    t.kutu(round(px + s * k), round(py - k * 0.6), 2, 2, G[2 if s < 0 else 1])
                t.kutu(round(px + s * uz), round(py - uz * 0.6), 2, 2, G[4])
            yigin(t, cx + 16, tb, 2)
        else:
            for yy in range(11):
                g = 9 + (yy > 7) * 2 + (yy > 9) * 2
                for j in range(g):
                    c = G[3] if j < 2 else (G[2] if j < g * 0.55 else (G[1] if j < g - 2 else G[0]))
                    t.nokta(cx - g // 2 + j, tb - 10 + yy, c)
            for j in range(9):
                t.nokta(cx - 4 + j, tb - 11, G[4])
                t.nokta(cx - 4 + j, tb - 10, G[4] if j % 3 else G[3])
            for _ in range(12):
                t.nokta(cx + r.randint(-16, 18), tb - r.randint(0, 1), r.choice((G[4], G[3], A_[3])))
        ot(t, cx - 9, tb, 8, O[1:4], r, 6, 5)
        ot(t, cx + 9, tb, 6, O[1:4], r, 5, 4)
    return f


def kertik(t, cx, y):
    """Odunluk ağacın işareti: soyulmuş kabuk ve balta kertiği (süs ağaçlarında yoktur)."""
    for yy in range(-9, 8):
        for xx in range(-3, 3):
            if t.dolu(cx + xx, y + yy) and abs(yy) < 9 - (xx + 3) * 0.8:
                t.nokta(cx + xx, y + yy, G[4] if xx < 0 else G[3])
    for k in range(5):                                                     # kertik: soldan giren kama
        for yy in range(-(3 - k * 2 // 3), 3 - k * 2 // 3 + 1):
            t.nokta(cx - 5 + k, y + yy, AILE['amber'][4] if yy <= 0 else AILE['amber'][3])
    for k in range(4):
        t.nokta(cx - 5 + k, y + 3 - k // 2, G[0])


def devrik(t, r, i):
    """Devrik ağaç: kökü havada, dalları budanmış; kesildikçe kısalır, sonunda kök yumrusu kalır. Bina önünde de durur."""
    w, tb = t.w, t.h - 1
    kx = w - 13
    son = [7, 34, kx - 6][i]                                               # gövdenin sol ucu
    for x in range(son, kx):
        f = (kx - x) / (kx - 7)
        k = 11 - 3.5 * f
        ust = tb - 2 - k - 1.5 * math.sin(f * 2.4)
        for y in range(int(k) + 1):
            g = y / k
            c = G[4] if g < 0.12 else (G[3] if g < 0.34 else (G[2] if g < 0.62 else (G[1] if g < 0.88 else G[0])))
            if r.random() < 0.10 and 0.12 < g < 0.88:
                c = G[1]
            t.nokta(x, ust + y, c)
    if i < 2:                                                              # kesit
        k = 11 - 3.5 * (kx - son) / (kx - 7)
        cy = tb - 2 - k / 2 - 1.5 * math.sin((kx - son) / (kx - 7) * 2.4)
        for yy in range(-6, 7):
            for xx in range(-3, 4):
                d = math.hypot(xx / 2.9, yy / (k / 2 + 0.4))
                if d < 1.05:
                    t.nokta(son + xx, cy + yy, G[1] if d > 0.84 else (A_[4] if d > 0.5 else (G[4] if d > 0.25 else A_[4])))
    # kök yumrusu ve kökler
    for yy in range(-13, 1):
        for xx in range(-7, 9):
            if math.hypot(xx / 8, (yy + 6) / 7.4) < 1 + r.uniform(-0.12, 0.1):
                t.nokta(kx + xx, tb + yy, T[4] if yy < -9 else (T[3] if xx < 2 else T[2]))
    for a, u in ((-0.7, 11), (-0.15, 14), (0.35, 13), (0.85, 11), (1.3, 9)):
        px, py, q = float(kx + 1), float(tb - 8), a
        for k in range(u):
            q += 0.05 * (1 if a > 0 else -1)
            px += math.sin(q)
            py -= math.cos(q)
            t.kutu(px, py, 2 if k < u * 0.5 else 1, 1, G[2 if a < 0.3 else 1])
    if i == 0:                                                             # budanmış dallar, tek tük yaprak
        for bx, u in ((22, 12), (38, 15), (54, 9)):
            for k in range(u):
                t.kutu(bx - k * 0.45, tb - 12 - k * 0.8, 2, 2, G[2 if k % 4 else 1])
        kume(t, 17, tb - 20, 6, 4, K[1:5], r)
        kume(t, 31, tb - 23, 5, 4, K[1:6], r)
    if i < 2:                                                              # saplı balta
        bx = son + 17
        t.cizgi(bx, tb - 12, bx + 10, tb - 23, A_[3], 2)
        t.kutu(bx - 3, tb - 14, 6, 3, M[4])
        t.kutu(bx - 3, tb - 12, 6, 1, M[2])
    if i == 1:
        yigin(t, 12, tb, 2)
    if i == 2:
        for _ in range(16):
            t.nokta(r.randint(10, kx - 6), tb - r.randint(0, 1), r.choice((G[4], G[3], A_[3])))
    for x in range(6, w - 4, 9):
        ot(t, x, tb, r.uniform(4, 8), O[1:5], r, 3, 3)


def hurda_romork(t, r, i):
    """Tek dingilli römork: radyatör, boru ve sac yüklü; boşaldıkça yükü gider, sonunda çıplak şasi."""
    w, tb = t.w, t.h - 1
    if i < 2:                                                              # yük
        for x in range(16, 30):                                            # radyatör
            for y in range(13):
                t.nokta(x, tb - 28 + y + (i == 1) * 0, M[4] if y == 0 else (M[1] if x % 3 == 2 else M[3 if x % 3 == 0 else 2]))
        if i == 0:
            for x in range(33, 45):                                        # beyaz eşya
                for y in range(16):
                    c = M[5] if y == 0 or x == 33 else (M[4] if x < 41 else M[3])
                    if y == 6:
                        c = M[2]
                    if r.random() < 0.08:
                        c = P[3]
                    t.nokta(x, tb - 31 + y, c)
            t.kutu(35, tb - 28, 4, 1, M[1])
        for k, c in ((0, P[3]), (3, M[3]), (6, P[2])) if i == 0 else ((0, P[3]),):  # borular
            t.cizgi(30 + k, tb - 16, 60 + k * 0.5, tb - 27 - k * 0.6, c, 2)
        if i == 0:
            t.cizgi(12, tb - 17, 6, tb - 31, M[2], 3)
            t.cizgi(12, tb - 17, 6, tb - 31, M[4], 1)
    for x in range(10, 58):                                                # kasa
        for y in range(8):
            c = P[4] if y == 0 else (P[2] if y < 6 else P[1])
            if x % 12 in (0, 1):
                c = P[1] if y else P[3]
            if i == 2 and 1 < y < 6 and x % 12 > 2:
                continue
            if r.random() < 0.09:
                c = M[2]
            t.nokta(x, tb - 17 + y, c)
    t.cizgi(58, tb - 11, 74, tb - 4, M[2], 2)                              # çeki oku
    t.cizgi(72, tb - 3, 72, tb, M[1], 2)
    for yy in range(-7, 8):
        for xx in range(-7, 8):
            d = math.hypot(xx, yy)
            if d < 7.5:
                c = AILE['golge'][0] if d > 6.5 else (S_[0] if d > 3.8 else (M[3] if d > 1.6 else M[1]))
                if i == 2 and d > 3.8:
                    c = AILE['golge'][1] if d < 6.5 else AILE['golge'][0]
                t.nokta(33 + xx, tb - 6 + yy, c)
    for x in range(4, w - 3, 6):
        ot(t, x, tb, r.uniform(4, 9), O[1:5], r, 3, 4)
    kume(t, 12, tb - 3, 6, 4, O[:5], r)


def yigin(t, x, tb, sira):
    """Kesilmiş kısa kütükler (uçtan görünen halkalar)."""
    for s in range(sira):
        for k in range(sira - s + 1):
            bx, by = x + k * 7 + s * 3 - 6, tb - 6 - s * 5
            for yy in range(6):
                for xx in range(7):
                    d = math.hypot((xx - 3) / 3.4, (yy - 2.5) / 2.9)
                    if d < 1.05:
                        t.nokta(bx + xx, by + yy, G[0] if d > 0.82 else (G[4] if d > 0.35 else G[3]))


def hurda_araba(t, r, i):
    """Otların arasında çürüyen binek araç; söküldükçe kapısı, kaputu, camı gider."""
    tb = t.h - 1
    w = 84
    # gövde profili (x: 0..w)
    def ust(x):
        if x < 6:
            return 15 + x // 2
        if x < 24:
            return 19 + (x - 6) // 9
        if x < 34:
            return 21 + (x - 24) * 1.15
        if x < 57:
            return 32.5 + (0.5 if x < 50 else 0)
        if x < 69:
            return 32 - (x - 57) * 0.95
        if x < 80:
            return 20
        return 17
    ana = [P[1], P[2], P[3], P[2]]
    for x in range(w):
        u = ust(x)
        for y in range(6, int(u)):
            cam_ = y > 21 and 27 < x < 66 and y < u - 2
            c = P[2] if y > 17 else (P[2] if y > 11 else P[1])
            if y >= u - 1.6:
                c = P[4]
            elif y == 17:
                c = P[3]
            elif y < 9:
                c = P[0]
            if cam_:
                c = AILE['golge'][1] if (i or x > 46) else M[1]
                if x in (45, 46):
                    c = P[1]
                if i == 0 and x < 45 and (x + y) % 11 < 2:
                    c = M[3]
            if x in (44, 63) and 8 < y < 20:
                c = P[0]
            if i >= 1 and 45 <= x < 63 and 8 < y < 21:
                c = AILE['golge'][0] if y > 11 else AILE['golge'][2]      # kapı söküldü
            if i >= 1 and x < 23 and y > 15:
                continue                                                   # kaput söküldü
            if i >= 2 and (y > 21 or (x < 27 and y > 11) or (x > 66 and y > 13)):
                if not (y > 21 and x in (28, 29, 45, 46, 64, 65)) and not (y > u - 1.6 and 28 <= x <= 65):
                    continue
            if i >= 2 and 27 <= x < 66 and 9 < y <= 21 and x not in (27, 28, 44, 45, 64, 65):
                c = AILE['golge'][1]
            t.nokta(4 + x, tb - y, c)
    if i == 1:
        for x in range(6, 22):                                             # motor bloğu
            t.nokta(4 + x, tb - 16, M[2])
            t.nokta(4 + x, tb - 17 - (x % 5 > 2), M[1])
    # paslanma lekeleri
    n = gurultu(t.w, t.h, 7, r)
    for y in range(t.h):
        for x in range(t.w):
            if t.a[y, x, 3] and tuple(int(v) for v in t.a[y, x, :3]) == P[2] and n[y, x] > 0.56:
                t.nokta(x, y, M[2] if n[y, x] < 0.7 else M[3])
    if i < 2:
        t.kutu(4, tb - 15, 2, 3, AILE['lamba'][1] if i == 0 else S_[1])
    # tekerlek: önde lastik, arkada jant
    for k, (cx, lastik) in enumerate(((20, i == 0), (71, i < 2))):
        for yy in range(-8, 9):
            for xx in range(-8, 9):
                d = math.hypot(xx, yy)
                if d < 8.6 and yy < 8:
                    if d > 7.4:
                        c = AILE['golge'][0]
                    elif lastik:
                        c = S_[0] if d > 4.4 else (M[2] if d > 2 else M[1])
                    else:
                        c = AILE['golge'][0] if d > 3.4 else P[1]
                    t.nokta(4 + cx + xx, tb - 7 + yy, c)
    # otlar gövdeyi yere bağlar
    for x in range(2, t.w - 1, 5):
        ot(t, x, tb, r.uniform(5, 11), O[1:5], r, 4, 4)
    kume(t, 88, tb - 5, 8, 6, O[:5], r)
    kume(t, 5, tb - 3, 6, 4, K[1:5], r)


def hurda_direk(t, r, i):
    """Eğik elektrik direği ve trafosu; söküldükçe kolları ve trafosu gider."""
    tb = t.h - 1
    boy = [118, 118, 46][i]
    x0 = 30
    e = 0.055
    for k in range(boy):
        x = x0 + k * e
        for j, c in enumerate((G[3], G[2], G[2], G[1], G[0])):
            if r.random() < 0.06:
                c = G[1]
            t.nokta(x + j, tb - k, c)
    if i == 2:
        for j in range(5):
            for q in range(r.randint(1, 6)):
                t.nokta(x0 + boy * e + j, tb - boy - q, G[r.choice((2, 3))])
        # yere düşmüş üst parça
        for k in range(30):
            t.kutu(6 + k, tb - 4 + round(k * -0.04), 1, 4, G[2] if k % 5 else G[1])
    else:
        ty = tb - 104
        cx = x0 + 104 * e + 2
        t.cizgi(cx - 20, ty + 2, cx + 20, ty - 2, G[1], 3)
        t.cizgi(cx - 20, ty + 2, cx + 20, ty - 2, G[3], 1)
        if i == 0:
            t.cizgi(cx - 15, ty + 14, cx + 15, ty + 11, G[1], 3)
            t.cizgi(cx - 15, ty + 14, cx + 15, ty + 11, G[3], 1)
            for yy in range(20):                                          # trafo kutusu
                for xx in range(13):
                    c = M[3] if xx < 2 or yy == 0 else (M[2] if xx < 7 else M[1])
                    if xx % 4 == 3:
                        c = M[1]
                    if r.random() < 0.10:
                        c = P[2]
                    t.nokta(cx + 4 + xx, ty + 20 + yy, c)
            t.kutu(cx + 6, ty + 17, 2, 3, S_[3])
            t.kutu(cx + 12, ty + 17, 2, 3, S_[3])
        for q in ((-18, 0), (-8, 0), (9, 0), (17, 0)) if i == 0 else ((9, 0),):
            t.kutu(cx + q[0], ty - 4 - round(q[0] * 0.1), 2, 4, S_[3])
        for k in range(60 if i == 0 else 34):                             # kopuk tel
            t.nokta(cx - 19 - 0.004 * k * k, ty + 3 + k, G[0])
    # hurda parçaları dipte
    if i < 2:
        for xx in range(16):
            t.kutu(38 + xx, tb - 4 - (xx % 7 > 3) * 2, 1, 5, M[2] if xx % 3 else P[2])
        t.cizgi(36, tb - 1, 52, tb - 9, M[3], 1)
    if i == 0:
        t.cizgi(44, tb, 57, tb - 11, P[2], 2)
    for x in range(8, t.w - 6, 7):
        ot(t, x, tb, 8, O[1:5], r, 4, 4)


def bogurtlen(t, r, i):
    """Yayılan böğürtlen çalısı: dolu, seyrelmiş, yemişsiz."""
    w, h = t.w, t.h
    renk = [O[0], O[1], O[2], O[3], O[4]] if i < 2 else [O[0], O[1], O[1], O[2], O[3]]
    cali(t, w / 2, h, w * 0.9, h * (0.82 if i < 2 else 0.66), renk, r)
    for s in (-1, 1, -1, 1):                                              # kavisli sürgünler
        px, py, a = w / 2 + s * r.uniform(4, 14), h - 12.0, s * 0.3
        for k in range(24):
            a += s * 0.075
            px += math.sin(a)
            py -= math.cos(a)
            t.nokta(px, py, K[1] if k % 4 else K[2])
    B = AILE['bogurtlen']
    n = [22, 8, 0][i]
    q = random.Random(9)
    k = 0
    while k < n:
        x, y = q.randrange(4, w - 4), q.randrange(4, h - 3)
        if not t.dolu(x, y) or not t.dolu(x + 1, y + 1):
            continue
        t.kutu(x, y, 2, 2, B[2] if q.random() < 0.65 else B[1])
        t.nokta(x, y, B[3])
        t.nokta(x + 1, y + 1, B[0])
        k += 1


def bostan(t, r, i):
    """Yabani bal kabağı bostanı: sürünen yapraklar, eğik sırık."""
    w, h = t.w, t.h
    t.cizgi(w - 14, h - 1, w - 11, 2, G[2], 2)
    t.cizgi(w - 20, h - 21, w - 4, h - 23, G[1], 2)
    for x in range(3, w - 3, 5):
        kume(t, x, h - 5 - r.uniform(0, 3), 5, 4.5, O[:5] if i < 2 else [O[0], O[1], O[2], A_[1]], r)
    kume(t, w - 13, h - 20, 6, 8, O[:5], r)
    kume(t, w - 11, h - 28, 4, 4, O[1:5], r)
    yer = [(12, 9), (27, 11), (43, 9), (54, 7)][:[4, 2, 0][i]]
    for x, d in yer:
        for yy in range(d):
            for xx in range(int(d * 1.35)):
                e = math.hypot((xx - d * 0.675) / (d * 0.675), (yy - d * 0.5) / (d * 0.5))
                if e < 1.02:
                    k = 4 if (xx < d * 0.5 and yy < d * 0.45) else (3 if xx < d * 0.85 else 2)
                    if xx % 4 == 3:
                        k -= 1
                    t.nokta(x - d * 0.6 + xx, h - d - 1 + yy, K[max(1, k)])
        t.kutu(x, h - d - 3, 2, 2, O[3])
    for x in range(2, w - 2, 8):
        ot(t, x, h - 1, 6, O[1:4], r, 3, 3)


URET = {
    'uzak': uzak, 'orman_uzak': orman_uzak, 'orman_orta': orman_orta, 'orman_yakin': orman_yakin, 'bulut': bulut,
    'bulut_alcak': bulut_alcak, 'gecis': gecis, 'isik_yer': isik_yer,
    'zemin': zemin, 'zemin_ot': zemin_ot, 'on_plan': on_plan,
    'sus_cit': sus_cit, 'sus_yer': sus_yer,
    'sus_cali_a': lambda: sus_cali(O[:5], 46, 28, 3), 'sus_cali_b': lambda: sus_cali(K[:5], 38, 26, 4),
    'sus_cali_c': lambda: sus_cali(A_[:5], 30, 20, 6),
    'sus_ot': lambda: tek(26, 18, sus_ot, 5), 'sus_kutuk': lambda: tek(50, 18, sus_kutuk, 7),
    'sus_taslar': lambda: tek(34, 16, sus_taslar, 8), 'sus_yikinti': lambda: tek(66, 62, sus_yikinti, 9),
    'sus_fici': lambda: tek(48, 24, sus_fici, 10), 'sus_tabela': lambda: tek(28, 46, sus_tabela, 12),
    'kaynak_odun_a': lambda: uc_kare(148, 124, odun_kuru(3, K[1:6]), 101),
    'kaynak_odun_b': lambda: uc_kare(116, 116, odun_kuru(4, None), 105),
    'kaynak_odun_c': lambda: uc_kare(84, 34, devrik, 103),
    'kaynak_metal_c': lambda: uc_kare(80, 36, hurda_romork, 113),
    'kaynak_metal_a': lambda: uc_kare(100, 42, hurda_araba, 111),
    'kaynak_metal_b': lambda: uc_kare(72, 126, hurda_direk, 112),
    'kaynak_yiyecek_a': lambda: uc_kare(56, 36, bogurtlen, 121),
    'kaynak_yiyecek_b': lambda: uc_kare(66, 38, bostan, 122),
}

if __name__ == '__main__':
    os.makedirs(CIKTI, exist_ok=True)
    for ad in (sys.argv[1:] or URET):
        cizim = URET[ad]()
        if ad.startswith('kaynak_'):                                       # kare sınırında kesilen dal, yaprak olmasın
            en = cizim.w // 3
            for k in range(3):
                for x in (k * en, (k + 1) * en - 1):
                    dolu = int((cizim.a[:, x, 3] > 0).sum())
                    assert dolu == 0, f'{ad}: kare {k}, sütun {x - k * en} dolu ({dolu} px); kareyi genişlet'
        cizim.yaz(os.path.join(CIKTI, ad + '.png'))
        print(ad)
