#!/usr/bin/env python3
"""Sanayi bölgesinin ("Paslı fabrika") özgün çizimleri.
Kullanım: python3 tools/art/ortam/sanayi.py [ad ...]     (adsız: hepsi)
Yazdığı yer: assets/environment/sanayi/ortam/*.png; adlar `data/ambience/sanayi/ortam.tres` ile eşleşir."""
import math
import random

from ortam_cizim import (AILE, BAYER, W, Tuval, agac, cali, calistir, cam, dal, gurultu, kume, ot, rgb, sirt_cizgisi, tas,
                         tek, uc_kare)
from yapi_cizim import (GO, akinti, dip_otu, kaplama, on_plan, ot_kusagi, panel, paslandir, pencere, sarmasik, silindir,
                        sinir_dip, sinir_zarfi, sirtlar, tekerlek, ton, tugla, ufuk_dolgu, varil, varil_yatik, zemin, zemin_ot)

G, K, A_, O, T, S_, M, P, KM, L = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'kumas', 'lamba'))
KO = [A_[0], O[2], O[3], O[4], O[5]]                                        # kurumuş ot
D = [rgb(c) for c in ('#33292a', '#54423a', '#7a5f4c', '#9d8063', '#bda37f')]  # kirli sac: pas ile metal arası
SR = [A_[0], A_[1], A_[2], A_[3], A_[4]]                                    # solmuş makine sarısı


# --- Yapılar ---
def silo(t, x, taban, w, b, r, renk=D, ayakli=False):
    """Kubbeli, çemberli paslı silo."""
    alt = 26 if ayakli else 0
    if ayakli:
        for q in (0, w // 2 - 1, w - 3):
            t.kutu(x + q, taban - alt - 4, 3, alt + 4, renk[1])
            t.kutu(x + q, taban - alt - 4, 1, alt + 4, renk[2])
        for k in range(12):                                                # huni
            t.kutu(x + k * w // 28, taban - alt + k, w - 2 * (k * w // 28), 1, renk[1])
    silindir(t, x, taban - b, w, b - alt, renk, False, 17)
    kb = max(5, w // 5)
    for k in range(kb):
        g = int(w / 2 * math.sqrt(1 - (k / kb) ** 2))
        for q in range(-g, g):
            t.nokta(x + w // 2 + q, taban - b - k, ton(renk, max(0, min(1, 0.72 - 0.42 * (q + g) / (2 * g + 1))), x + q, k))
    t.kutu(x + w // 2 - 3, taban - b - kb - 4, 6, 5, renk[1])
    paslandir(t, x, taban - b - kb, w, b, r, 0.6, olcek=13)
    akinti(t, x, taban - b, w, b * 0.6, r, w // 4, [P[1], P[2], renk[1]], (10, 40))
    for k in range(alt, b, 5):                                             # merdiven
        t.kutu(x + w - 8, taban - k, 4, 1, renk[0])
    t.kutu(x + w - 9, taban - b, 1, b - alt, renk[1])
    t.kutu(x + w - 4, taban - b, 1, b - alt, renk[1])


def baca(t, x, taban, w, b, r, renk=None):
    """Yukarı daralan tuğla baca; tepesi kararmış, çemberli."""
    renk = renk or [P[0], P[1], S_[1], S_[2], S_[3]]
    for k in range(b):
        g = w * (1 - 0.34 * k / b)
        for q in range(int(g)):
            v = max(0.0, 1 - abs(q / g - 0.28) / (0.3 if q / g < 0.28 else 0.74)) * 0.8
            if k > b - 16:
                v *= 0.45
            if k % 26 == 0:
                v += 0.25
            t.nokta(x + (w - g) / 2 + q, taban - k, ton(renk, max(0, min(1, v)), x + q, k))
    g = w * 0.66 + 4
    t.kutu(x + (w - g) / 2, taban - b - 3, g, 4, renk[1])
    t.kutu(x + (w - g) / 2, taban - b - 3, g, 1, renk[3])


def testere_cati(t, x, taban, w, h, dis, r):
    """Testere dişi çatılı fabrika holü: tuğla duvar, kırık camlı bant, paslı oluk."""
    tugla(t, x, taban, lambda q: h, w, r, [P[1], P[0], S_[1], P[1], S_[2]], S_[0])
    n = w // dis
    for i in range(n):
        x0 = x + i * dis
        for q in range(dis):
            b = int(26 * (1 - q / dis)) + 2
            for k in range(b):
                c = D[2] if k == b - 1 else (D[1] if (q + k // 9) % 7 else D[0])
                if q < 4:
                    c = M[1] if k % 6 else D[1]                            # dik cam yüzü
                t.nokta(x0 + q, taban - h - k, c)
            t.nokta(x0 + q, taban - h - b, D[3])
    t.kutu(x - 2, taban - h - 1, w + 4, 3, D[2])
    t.kutu(x - 2, taban - h + 2, w + 4, 1, D[0])
    for q in range(10, w - 22, 30):
        pencere(t, x + q, taban - h + 14, 20, 20, r, [S_[0], S_[1], S_[3]])
        for k in (6, 13):
            t.kutu(x + q, taban - h + 14 + k, 20, 1, S_[1])
        akinti(t, x + q, taban - h + 36, 20, 14, r, 3, [S_[0], P[1]], (5, 14))


def boru_hatti(t, x0, x1, y, kal, r, renk=D, ayak=None, adim=64):
    silindir(t, x0, y, x1 - x0, kal, renk, True)
    for q in range(x0 + 12, x1, adim // 2):                                # flanş
        t.kutu(q, y - 1, 4, kal + 2, renk[2])
        t.kutu(q, y - 1, 4, 1, renk[4])
        t.kutu(q + 3, y - 1, 1, kal + 2, renk[0])
    if ayak:
        for q in range(x0 + 26, x1, adim):
            t.kutu(q, y + kal, 3, ayak - y - kal, renk[1])
            t.kutu(q, y + kal, 1, ayak - y - kal, renk[2])
            t.kutu(q - 3, y + kal, 9, 2, renk[2])
    paslandir(t, x0, y, x1 - x0, kal, r, 0.58, olcek=9)
    akinti(t, x0, y, x1 - x0, kal, r, (x1 - x0) // 9, [P[1], P[2]], (3, kal))


def konteyner(t, x, taban, w, h, renk, r, kapi=False):
    panel(t, x, taban - h, w, h, renk, 5, 0.6)
    for k in (0, h - 3):
        t.kutu(x, taban - h + k, w, 3, renk[2])
        t.kutu(x, taban - h + k, w, 1, renk[-1])
        t.kutu(x, taban - h + k + 2, w, 1, renk[0])
    for q in (0, w - 3):
        t.kutu(x + q, taban - h, 3, h, renk[1])
        t.kutu(x + q, taban - h, 1, h, renk[3])
    if kapi:
        for q in (w // 2 - 1, w // 4, 3 * w // 4):
            t.kutu(x + q, taban - h + 3, 1, h - 6, renk[4 if q != w // 2 - 1 else 0])
    paslandir(t, x, taban - h, w, h, r, 0.58, olcek=12)
    akinti(t, x, taban - h, w, h, r, w // 7, [P[1], P[2]], (6, 22))


# --- Arka plan katmanları ---
def uzak():
    def on(t, r, y1, y2):
        for x, w, b in ((96, 9, 74), (118, 9, 62), (560, 10, 82), (582, 7, 54), (880, 8, 66)):   # uzak bacalar
            for k in range(b):
                g = w * (1 - 0.3 * k / b)
                t.kutu(x + (w - g) / 2, y2[x] + 6 - k, g, 1, S_[2] if k < b - 5 else S_[1])
        for x, w, b in ((140, 70, 22), (600, 90, 28), (830, 44, 20)):
            t.kutu(x, y2[x] - b, w, b + 14, S_[2])
            for q in range(0, w, 15):
                for k in range(8):
                    t.kutu(x + q, y2[x] - b - 8 + k, 2 + k * 1.6, 1, S_[2])
        x = 330                                                            # soğutma kulesi
        for k in range(58):
            g = 17 + 9 * ((k - 38) / 38) ** 2
            t.kutu(x - g, y2[x] + 8 - k, g * 2, 1, S_[2] if k < 56 else S_[1])
            t.kutu(x - g, y2[x] + 8 - k, g * 0.6, 1, S_[3])
    return sirtlar(511, on, 70, 116)


def bacalar():
    """Orta uzak: fabrika silueti; testere çatılar, üç baca, vinç, elektrik direği, kuru ağaçlık."""
    r = random.Random(523)
    h = 170
    t = Tuval(W, h, True)
    y0 = sirt_cizgisi(W, 122, 6, r, [(1, 0.5), (3, 0.5), (4, 0.4)])
    for x, w, b in ((210, 13, 112), (236, 12, 96), (700, 14, 116)):
        baca(t, x, int(y0[x]) + 10, w, b, r, [P[0], P[0], P[1], S_[2], S_[3]])
    for x, w, b, dis in ((120, 170, 34, 34), (620, 150, 40, 30)):
        by = int(y0[x + w // 2]) + 12
        t.kutu(x, by - b, w, b, P[0])
        for q in range(w):
            k = int(15 * (1 - (q % dis) / dis)) + 1
            t.kutu(x + q, by - b - k, 1, k, S_[1] if q % dis > 2 else M[1])
            t.nokta(x + q, by - b - k, S_[2])
        for q in range(6, w - 8, 14):
            t.kutu(x + q, by - b + 9, 8, 8, GO[2])
            t.kutu(x + q, by - b + 9, 4, 4, S_[1])
    x = 424                                                                # köprülü vinç
    by = int(y0[x]) + 10
    for q in (0, 6, 98, 104):
        t.kutu(x + q, by - 74, 2, 74, G[1])
    for k in range(0, 66, 12):
        for q in (0, 98):
            t.cizgi(x + q, by - k, x + q + 7, by - k - 12, G[1])
    t.kutu(x - 14, by - 80, 142, 5, G[1])
    t.kutu(x - 14, by - 80, 142, 1, G[3])
    t.kutu(x + 40, by - 76, 12, 7, G[2])
    t.kutu(x + 45, by - 69, 1, 26, G[1])
    for q, b in ((330, 40), (352, 48), (374, 34)):                         # uzak silolar
        silindir(t, q, int(y0[q]) + 8 - b, 19, b, D[:4])
        t.kutu(q + 3, int(y0[q]) + 6 - b, 13, 2, D[2])
    yog = gurultu(W, 2, 60, r, True)[0]
    for x in range(0, W, 12):
        b = 18 + 32 * yog[x] + r.uniform(-6, 8)
        by = int(y0[x]) + 14
        z = r.random()
        if z < 0.25:
            cam(t, x, by, b * 1.1, [O[0], O[1], O[2]], r, 0.22)
        elif z < 0.55:
            kume(t, x, by - b * 0.5, b * 0.26, b * 0.3, r.choice(([A_[0], A_[1], A_[2]], [K[0], K[1], K[2]], [O[1], O[2], O[3]])), r)
        else:
            dal(t, x, by, r.uniform(-0.05, 0.05), b * 0.42, 2, [G[1], G[1], G[2], G[2]], r, [], ince=0.7)
    ufuk_dolgu(t, y0, [O[1], O[2]])
    return t


def fabrika():
    """Orta: iri silolar, testere çatılı hol, tuğla baca, aralarında çıplak ve kızıl ağaçlar."""
    r = random.Random(537)
    h = 230
    t = Tuval(W, h, True)
    taban = h - 26
    dip = [G[0], O[0], O[1], A_[0]]
    for x in range(0, W, 9):
        kume(t, x, taban - r.uniform(1, 6), 11, r.uniform(7, 13), dip, r)
    for x, b, k, y in ((336, 138, 6, None), (396, 120, 5, K), (930, 150, 7, None), (988, 116, 5, A_)):
        agac(t, x, taban + 4, b, k, r, y[:5] if y else None, 0.7)
    baca(t, 640, taban + 6, 24, 190, r)
    testere_cati(t, 470, taban + 6, 240, 74, 40, r)
    t.kutu(560, taban - 40, 40, 46, GO[1])                                 # hol kapısı
    for q in range(0, 40, 5):
        t.kutu(560 + q, taban - 40, 3, r.randint(8, 22), D[1])
    t.kutu(557, taban - 43, 46, 3, D[3])
    silo(t, 80, taban + 6, 54, 138, r)
    silo(t, 140, taban + 6, 54, 128, r, [D[0], D[1], D[1], D[2], D[3]])
    silo(t, 204, taban + 6, 40, 104, r, D, True)
    boru_hatti(t, 104, 226, taban - 146, 5, r, D)                          # silo üstü köprü
    t.kutu(100, taban - 152, 130, 1, D[1])
    for q in range(100, 231, 10):
        t.kutu(q, taban - 152, 1, 7, D[1])
    silo(t, 790, taban + 6, 46, 84, r)
    boru_hatti(t, 706, 800, taban - 44, 7, r, D, taban + 6)
    for x in range(0, W, 7):
        z = r.random()
        pal = [G[0], O[0], O[1], O[2], O[3]] if z < 0.7 else ([A_[0], A_[1], A_[2]] if z < 0.88 else K[:4])
        kume(t, x, taban + r.uniform(7, 14), 10, r.uniform(5, 9), pal, r)
    for x in range(W):
        for y in range(taban + 10, h):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
    return t


def borular():
    """Oyun düzleminin hemen arkası: ayaklar üstünde boru hattı, yıkık tuğla duvar, konteyner, çıplak ağaç, uzun kuru ot."""
    r = random.Random(552)
    h = 250
    t = Tuval(W, h, True)
    taban = h - 10
    agac(t, 500, taban, 176, 9, random.Random(4), None, 0)
    agac(t, 966, taban, 168, 9, random.Random(12), K[:5], 0.7)
    boru_hatti(t, 70, 372, taban - 62, 11, r, D, taban, 74)
    silindir(t, 361, taban - 62, 11, 62, D)                                # dirsek: yere iner
    t.kutu(359, taban - 40, 15, 3, D[2])
    boru_hatti(t, 70, 250, taban - 44, 6, r, [D[0], P[0], P[1], P[2], P[3]])
    for yy in range(-7, 8):                                                # vana çarkı
        for xx in range(-7, 8):
            d = math.hypot(xx, yy)
            if 5 < d < 7.3 or (d < 5 and (abs(xx) < 1 or abs(yy) < 1)):
                t.nokta(292 + xx, taban - 74 + yy, K[1] if xx < 2 else K[0])
    t.kutu(291, taban - 67, 2, 6, M[1])
    def ust(q):
        return 46 - 20 * max(0, 0.3 - q / 150) / 0.3 - 30 * max(0, q / 150 - 0.62) / 0.38 + 3 * math.sin(q * 0.5) + (q % 9 > 4) * 3
    tugla(t, 580, taban, ust, 150, r, None, None)
    t.kutu(630, taban - 34, 22, 16, GO[1])
    t.kutu(628, taban - 18, 26, 2, S_[3])
    konteyner(t, 786, taban, 104, 44, [P[0], P[1], P[2], P[3], P[4]], r)
    sarmasik(t, 584, taban - 46, 140, 40, r, [O[0], O[1], O[2], A_[1]], 9)
    for x, w_, hh, pal in ((40, 60, 18, KO[:4]), (210, 66, 16, O[:5]), (430, 74, 22, A_[:4]), (560, 48, 20, O[:5]),
                           (740, 60, 22, K[:5]), (910, 54, 18, O[:5]), (1004, 54, 20, KO[:4])):
        cali(t, x, taban + 2, w_, hh, pal, r)
    for x in range(0, W, 4):
        if r.random() < 0.6:
            ot(t, x, taban + 3, r.uniform(11, 24), [O[1], O[2], O[3], O[4], A_[1]], r, 3, 4)
    ot_kusagi(t, taban, r, [O[0], O[1], A_[0], O[2], O[3]])
    return t


# --- Zemin ve ön plan ---
def zemin_():
    def ust(t, r, yuz):
        kaplama(t, r, yuz, ((20, 370), (520, 700), (790, 960)), [S_[0], T[1], S_[1], S_[1], S_[2]], 6)
        for x0, u in ((90, 34), (250, 22), (590, 40), (850, 26)):          # yağ lekesi
            for i in range(u):
                k = int(4 * math.sin(math.pi * i / u)) + 1
                t.kutu(x0 + i, yuz[x0 + i] + 1, 1, k, GO[1])
        for i in range(380, 516):                                          # gömülü ray
            y = yuz[i]
            t.nokta(i, y, M[3] if i % 23 else P[2])
            t.nokta(i, y + 1, P[1])
            if (i - 380) % 11 < 5:
                t.kutu(i, y + 2, 1, 3, G[1])
    return zemin(571, ust)


def on_plan_():
    g = GO
    def cark(t, r, x, y0):                                                 # yarısı toprağa gömülü iki dişli çark
        for dx, rr in ((-14, 25), (25, 16)):
            cy = int(y0[(x + dx) % W]) + 2
            for yy in range(-rr - 4, rr):
                for xx in range(-rr - 4, rr + 5):
                    d = math.hypot(xx, yy)
                    a = math.atan2(yy, xx)
                    dis = rr + (3.4 if (a * (rr // 2) / math.tau) % 1 < 0.5 else 0)
                    if d > dis or rr * 0.3 < d < rr * 0.7 and (a * 5 / math.tau) % 1 > 0.32:
                        continue
                    t.nokta(x + dx + xx, cy + yy, g[2] if d > dis - 1.6 and xx + yy < 0 else g[1])
    def otlar(t, r, x, y0):
        for q in range(-48, 49, 4):
            ot(t, x + q, int(y0[(x + q) % W]) + 3, 20 + 16 * (1 - (q / 50) ** 2) * r.random(), [g[0], g[1], g[1], g[2]], r, 3, 4)
    return on_plan(581, ((170, 54, otlar), (640, 40, cark)))


# --- Bölge sınırı ---
def gecis():
    """Yol kapatan konteyner yığını; arkasında çamlar ve kızıl ağaç, dibinde kuru ot."""
    r = random.Random(591)
    w, h = 420, 226
    t = Tuval(w, h)
    taban = h - 3
    xs = list(range(34, w - 34, 15))
    r.shuffle(xs)
    for x in xs:
        cam(t, x, taban, (100 + 78 * r.random()) * (0.42 + 0.58 * sinir_zarfi(w, x)), [O[0], O[0], O[1]], r, 0.2)
    for x, b, k, y in ((84, 140, 7, None), (346, 156, 8, K), (216, 182, 8, None)):
        agac(t, x, taban, b, k, r, y[:5] if y else None, 0.75)
    H_ = [rgb(c) for c in ('#2a2c1f', '#3d4230', '#565b3f', '#737557', '#939271')]
    konteyner(t, 82, taban, 112, 46, [P[0], P[1], P[2], P[3], P[4]], r)
    konteyner(t, 200, taban, 112, 46, H_, r, True)
    konteyner(t, 142, taban - 46, 108, 44, D, r)
    sarmasik(t, 90, taban - 90, 220, 80, r, [O[0], O[1], O[2], A_[1]], 16)
    sinir_dip(t, r, ([G[0], O[0], O[1], O[2]], KO[:4], K[:4]), taban)
    return t


# --- Süsler ---
def sus_boru(t, r):
    """Yere sökülmüş iki boru parçası (donuk pas)."""
    h = t.h
    for x, y, w, k in ((4, h - 10, 46, 10), (14, h - 17, 30, 8)):
        silindir(t, x, y, w, k, [P[0], P[0], P[1], D[2]], True)
        for yy in range(k):
            for xx in range(-2, 3):
                if math.hypot(xx / 2.6, (yy - k / 2 + 0.5) / (k / 2)) < 1:
                    t.nokta(x + xx, y + yy, GO[1] if abs(xx) < 2 and 0 < yy < k - 1 else D[2])
    dip_otu(t, r, KO, 6)


def sus_lastik(t, r):
    """Üst üste ve yanda dik duran eski lastikler."""
    h = t.h
    for k, (x, y) in enumerate(((3, h - 7), (5, h - 13), (3, h - 19))):
        for yy in range(7):
            for xx in range(22):
                if yy in (0, 6) and xx in (0, 1, 20, 21):
                    continue
                c = S_[0] if yy < 2 else (GO[2] if yy < 4 else GO[1])
                if xx % 4 == 0 and 1 < yy < 5:
                    c = GO[0]
                t.nokta(x + xx, y + yy, c)
    for yy in range(-10, 11):
        for xx in range(-10, 11):
            d = math.hypot(xx, yy)
            if 5 < d < 10.4:
                t.nokta(37 + xx, h - 11 + yy, GO[0] if d > 9.5 else (S_[0] if xx + yy < -4 else GO[2]))
    dip_otu(t, r, KO, 6, (5, 12))


def sus_pano(t, r):
    """Kapağı sarkan elektrik panosu ve kopuk kablolar."""
    h = t.h
    panel(t, 5, h - 38, 24, 36, [M[0], M[1], M[1], M[2], M[3]], 0, 0.6)
    t.kutu(8, h - 34, 18, 27, GO[1])
    for k in (30, 23, 16):
        t.kutu(10, h - k, 14, 1, M[1])
        for q in (11, 16, 21):
            t.kutu(q, h - k - 3, 2, 3, S_[2] if q != 16 else K[1])
    for k in range(27):
        t.kutu(28 + k * 0.12, h - 33 + k, 9, 1, M[2] if k else M[4])
    t.cizgi(13, h - 10, 18, h - 2, GO[0])
    t.cizgi(20, h - 14, 24, h - 3, K[1])
    paslandir(t, 4, h - 38, 36, 38, r, 0.6)
    dip_otu(t, r, KO, 6)


def sus_duvar(t, r):
    """Yıkık fabrika duvarı: yarım pencere, düşmüş tuğlalar."""
    def ust(q):
        return max(4, 52 - 0.62 * max(0, q - 22) + 3 * math.sin(q * 0.6) + (q // 4 % 2) * 3 - 16 * max(0, 1 - q / 7))
    tugla(t, 3, t.h, ust, 74, r)
    t.kutu(16, t.h - 40, 15, 18, GO[1])
    t.kutu(14, t.h - 22, 19, 2, S_[3])
    t.cizgi(16, t.h - 40, 24, t.h - 32, M[2])
    for x in range(56, 84, 6):
        t.kutu(x, t.h - 3 - (x % 5 == 0) * 3, 5, 3, r.choice((P[1], S_[2], S_[1])))
    sarmasik(t, 4, t.h - 50, 40, 46, r, [O[0], O[1], O[2], A_[1]], 5)
    dip_otu(t, r, KO, 6)


def sus_vagon(t, r):
    """Kısa ray üstünde boş maden vagonu."""
    h = t.h
    t.kutu(2, h - 3, 60, 1, M[2])
    t.kutu(2, h - 2, 60, 1, P[1])
    for x in range(5, 60, 9):
        t.kutu(x, h - 1, 5, 1, G[1])
    for k in range(21):
        g = 17 + k * 0.42
        for xx in range(int(-g), int(g)):
            v = 0.6 - 0.32 * (xx + g) / (2 * g) - 0.2 * (1 - k / 21)
            t.nokta(32 + xx, h - 9 - k, ton(D, max(0, min(1, v)), xx + 40, k) if k < 19 else D[4 if xx < 6 else 3])
    for x in (22, 32, 42):
        t.kutu(x, h - 28, 2, 19, D[1])
    paslandir(t, 4, h - 32, 58, 24, r, 0.56)
    for x in (21, 43):
        tekerlek(t, x, h - 7, 4)
    kume(t, 26, h - 31, 9, 3, [O[1], O[2], O[3]], r)
    dip_otu(t, r, KO, 7)


def sus_kuru_ot(t, r):
    ot(t, 16, t.h - 1, 24, [O[1], O[2], O[3], O[4], A_[1]], r, 16, 11)
    ot(t, 16, t.h - 1, 12, [O[1], A_[1]], r, 8, 12)


def sus_tumsek(t, r):
    """Otlu toprak set (servis tünelinin ağzı buna gömülüdür)."""
    w, h = t.w, t.h
    n = gurultu(w, h, 12, r)
    for x in range(2, w - 2):
        f = (x - w / 2) / (w / 2 - 2)
        b = (h - 9) * (1 - abs(f) ** 2.1) ** 0.8 + 3 * math.sin(x * 0.25) * (1 - abs(f))
        for k in range(int(b)):
            t.nokta(x, h - 1 - k, ton(T[1:6], max(0, min(1, 0.5 + 0.3 * k / h - 0.18 * f + (n[k, x] - 0.5) * 0.5)), x, k))
        if x % 2 == 0 and b > 2:
            ot(t, x, h - int(b), r.uniform(4, 9), KO, r, 3, 3)
    for x, y in ((16, 6), (74, 9), (88, 5)):
        tas(t, x, h - y, 9, 5, r)
    dip_otu(t, r, KO, 6)


# --- Kaynak yerleri ---
def forklift(t, r, i):
    """Terk edilmiş forklift: çatalında sac balyası; söküldükçe direği, kaputu gider."""
    tb = t.h - 1
    renk = SR if i < 2 else [P[0], P[1], P[1], P[2], P[3]]
    for x in range(8, 50):                                                 # gövde
        ust = 24 if x < 24 else (17 if x < 38 else 21)
        if i == 2 and x < 24:
            ust = 12
        for k in range(6, ust):
            v = 0.72 - 0.3 * (x - 8) / 42 - (0.25 if k < 10 else 0) + (0.2 if k == ust - 1 else 0)
            t.nokta(x, tb - k, ton(renk, max(0, min(1, v)), x, k))
    if i < 2:
        for k in range(9, 22, 3):                                          # karşı ağırlık ızgarası
            t.kutu(11, tb - k, 9, 1, GO[1])
    else:
        t.kutu(10, tb - 14, 13, 5, GO[1])
        t.kutu(13, tb - 17, 6, 6, M[1])
    for x in (20, 46):                                                     # koruma kafesi
        t.kutu(x, tb - 47, 2, 28, M[1])
        t.kutu(x, tb - 47, 1, 28, M[2])
    t.kutu(17, tb - 49, 34, 3, renk[1])
    t.kutu(17, tb - 49, 34, 1, renk[4])
    t.kutu(26, tb - 24, 10, 3, GO[1])                                      # koltuk, direksiyon
    t.kutu(24, tb - 33, 3, 10, GO[1])
    t.cizgi(40, tb - 21, 37, tb - 28, M[1], 2)
    if i < 2:                                                              # asansör direği ve çatal
        for x in (53, 58):
            t.kutu(x, tb - 50, 2, 48, M[2])
            t.kutu(x, tb - 50, 1, 48, M[4])
        for k in (50, 34, 18):
            t.kutu(53, tb - k, 7, 2, M[1])
        y = 9
        t.kutu(60, tb - y - 12, 2, 13, M[3])
        t.kutu(60, tb - y, 34, 2, M[3])
        t.kutu(60, tb - y + 1, 34, 1, M[1])
        for s in range((4, 2)[i]):                                         # parlak sac balyaları
            panel(t, 64, tb - y - 6 - s * 6, 28 - (s % 2) * 2, 6, M[1:6], 0, 0.8)
            t.kutu(74, tb - y - 6 - s * 6, 2, 6, M[1])
    else:
        t.kutu(53, tb - 20, 2, 19, P[2])
        t.kutu(58, tb - 15, 2, 14, P[2])
    paslandir(t, 8, tb - 50, 54, 48, r, 0.64 if i < 2 else 0.56)
    tekerlek(t, 17, tb - 6, 6, True, i < 2)
    tekerlek(t, 44, tb - 7, 7)
    dip_otu(t, r, KO, 7, (4, 10))


def boru_istifi(t, r, i):
    """Kazıklı sehpada parlak boru ve profil istifi."""
    tb = t.h - 1
    sira = ((0, 6), (1, 5), (2, 4), (3, 2)) if i == 0 else (((0, 3), (1, 1)) if i == 1 else ())
    for s, n in sira:                                                      # yandan boru: açık üst kenar, kesik uç
        y = tb - 9 - s * 7
        x0 = 9 + s * 3
        w = 74 - s * 5 - (i == 1) * 12
        silindir(t, x0, y, w, 7, M[1:6], True)
        for q in range(2):
            t.kutu(x0 - 1 + q, y + 1, 1, 5, M[4] if q == 0 else GO[1])
        if s % 2:
            t.kutu(x0 + w // 2, y, 5, 7, P[2])
    if i == 0:
        t.cizgi(62, tb, 84, tb - 26, M[4], 3)                              # dayalı köşebent
        t.cizgi(62, tb + 1, 84, tb - 24, M[2], 1)
    for x in (18, 66):                                                     # kazıklar
        t.kutu(x, tb - 36, 3, 37, P[2])
        t.kutu(x, tb - 36, 1, 37, P[3])
        t.kutu(x + 2, tb - 36, 1, 37, P[0])
    t.kutu(12, tb - 2, 62, 3, P[1])
    t.kutu(12, tb - 2, 62, 1, P[3])
    if i == 2:
        t.cizgi(30, tb - 3, 58, tb - 5, P[2], 2)
    paslandir(t, 6, tb - 36, 80, 36, r, 0.72)
    dip_otu(t, r, KO, 7, (3, 8))


def palet(t, x, taban, w):
    """Tek palet (yandan): açık tahta, takozlar."""
    t.kutu(x, taban - 6, w, 2, G[4])
    t.kutu(x, taban - 5, w, 1, G[3])
    t.kutu(x, taban - 1, w, 1, G[3])
    for q in (0, w // 2 - 3, w - 6):
        t.kutu(x + q, taban - 4, 6, 3, G[2])
        t.kutu(x + q, taban - 4, 1, 3, G[4])
    for q in range(6, w, 7):
        t.nokta(x + q, taban - 6, G[2])


def palet_istifi(t, r, i):
    """Üst üste paletler; yanında dik duran bir palet."""
    tb = t.h
    q = random.Random(3)
    n = (7, 3, 0)[i]
    for s in range(n):
        palet(t, 6 + q.randint(-2, 2), tb - s * 6, 42)
    if i < 2:                                                              # yaslanmış palet (önden)
        for k in range(28):
            x = 58 + round((28 - k) * 0.22)
            for xx in range(0, 24):
                if xx % 5 < 4 or k in (3, 4, 13, 14, 23, 24):
                    c = G[4] if xx % 5 == 0 else (G[3] if xx % 5 < 3 else G[2])
                    if k in (3, 13, 23) and xx % 5 == 4:
                        c = G[1]
                    t.nokta(x + xx, tb - 1 - k, c)
    if i == 0:
        t.cizgi(14, tb - 45, 40, tb - 44, G[4], 2)
    if i == 2:                                                             # ezik son palet ve kıymık
        solgun = [S_[1], S_[1], S_[2], S_[2], S_[3]]                       # çürümüş, griye dönmüş tahta
        t.kutu(6, tb - 7, 40, 2, solgun[2])
        t.kutu(6, tb - 7, 26, 1, solgun[4])
        for x in (6, 23, 40):
            t.kutu(x, tb - 5, 6, 5, solgun[0])
        t.kutu(6, tb - 2, 40, 1, solgun[2])
        for x, u in ((62, 20), (67, 13), (73, 23), (79, 9)):               # yaslanmış paletin kalan çıtaları
            t.kutu(x, tb - u, 3, u, solgun[2])
            t.kutu(x, tb - u, 1, u, solgun[3])
        t.kutu(60, tb - 6, 24, 2, solgun[0])
        for _ in range(16):
            t.nokta(r.randint(6, t.w - 8), tb - 1 - r.randint(0, 1), r.choice((G[4], G[3])))
    dip_otu(t, r, KO, 8, (3, 8))


def makaralar(t, r, i):
    """Ahşap kablo makaraları: parçalandıkça tahtası azalır."""
    tb = t.h - 1
    def makara(cx, rr, kirik=False):
        cy = tb - rr
        for yy in range(-rr, rr + 1):
            for xx in range(-rr, rr + 1):
                d = math.hypot(xx, yy)
                if d > rr + 0.3 or (kirik and xx > 2 and yy < 4 and (xx + yy) % 23 > 3):
                    continue
                q = (xx + rr) % 7
                c = G[3] if q else G[1]
                if q == 1:
                    c = G[4]
                if d > rr - 1.6:
                    c = G[4] if xx + yy < 0 else G[2]
                if d < rr * 0.34:
                    c = G[2] if d > rr * 0.26 else (GO[1] if d < rr * 0.14 else G[3])
                t.nokta(cx + xx, cy + yy, c)
        for a in (0.6, 2.2, 3.8, 5.4):                                     # cıvatalar
            if not kirik:
                t.kutu(cx + round(math.cos(a) * rr * 0.66), cy + round(math.sin(a) * rr * 0.66), 2, 2, M[1])
    if i == 0:
        makara(18, 17)
        makara(68, 13)
        for x in range(37, 55):                                            # yatık küçük makara
            for k in range(20):
                ic = 3 < k < 16
                if ic and not 40 <= x < 52:
                    continue
                c = G[4] if k in (3, 19) else (G[3] if not ic else (GO[1] if k % 3 == 0 else S_[0]))
                t.nokta(x, tb - k, c)
    elif i == 1:
        makara(20, 17, True)
        makara(68, 13)
    else:
        for x, a in ((10, 0.3), (24, -0.15), (60, 0.2)):
            for k in range(18):
                t.kutu(x + k, tb - 2 - k * a if a > 0 else tb - 5 - k * a, 1, 2, G[2 if k % 6 else 1])
        t.kutu(40, tb - 5, 8, 6, G[1])
    if i:
        for _ in range(14):
            t.nokta(r.randint(6, t.w - 8), tb - r.randint(0, 1), r.choice((G[4], G[3], A_[3])))
    dip_otu(t, r, KO, 8, (3, 8))


YT = [P[1], P[2], P[3], P[4], A_[3]]


def yatik_tank(t, r, i):
    """Beşik üstünde yatık yakıt tankı: yandaki seviye camı boşaldıkça söner."""
    tb = t.h - 1
    renk = D if i < 2 else [D[0], D[0], D[1], D[2], D[3]]
    silindir(t, 10, tb - 40, 82, 30, renk, True, 0)
    for q in range(4):
        t.kutu(9 - q, tb - 38 + q * 3, 1, 26 - q * 6, renk[3])
        t.kutu(92 + q, tb - 38 + q * 3, 1, 26 - q * 6, renk[0])
    for q in (32, 62):
        t.kutu(q, tb - 40, 1, 30, renk[1])
    for x in (20, 72):                                                     # beton beşik
        for k in range(14):
            g = 8 - (k > 8) * 2
            t.kutu(x - g, tb - k, g * 2, 1, S_[2] if k < 13 else S_[4])
            t.kutu(x - g, tb - k, 2, 1, S_[3])
    t.kutu(42, tb - 45, 12, 5, renk[2])
    t.kutu(42, tb - 45, 12, 1, renk[4])
    t.kutu(60, tb - 49, 2, 9, M[1])
    if i < 2:                                                              # uyarı kuşağı
        for q in range(82):
            if q not in (22, 52):
                t.kutu(10 + q, tb - 29, 1, 5, YT[3 if (q // 7) % 2 else 2] if q % 37 > 1 else renk[1])
    paslandir(t, 6, tb - 44, 90, 36, r, 0.62 if i < 2 else 0.5)
    akinti(t, 10, tb - 34, 82, 24, r, 9, [P[1], P[0]], (6, 16))
    t.kutu(46, tb - 11, 4, 6, M[2])                                        # musluk
    t.kutu(43, tb - 7, 10, 2, K[2] if i < 2 else P[1])
    t.kutu(82, tb - 34, 4, 22, M[1])                                       # seviye camı
    dolu = (18, 8, 0)[i]
    t.kutu(83, tb - 32, 2, 18, GO[1])
    t.kutu(83, tb - 14 - dolu, 2, dolu, L[1])
    if i == 0:
        varil(t, 32, tb + 1, YT, r, 11, 15, 0.72)
        t.kutu(56, tb - 9, 9, 10, YT[2])
        t.kutu(56, tb - 9, 9, 1, YT[4])
        t.kutu(58, tb - 11, 4, 2, YT[1])
    elif i == 1:
        t.kutu(56, tb - 9, 9, 10, YT[2])
        t.kutu(56, tb - 9, 9, 1, YT[4])
        t.kutu(58, tb - 11, 4, 2, YT[1])
    if i == 2:
        t.kutu(24, tb - 30, 14, 12, GO[1])
        t.kutu(24, tb - 30, 14, 1, renk[4])
    dip_otu(t, r, KO, 7, (4, 10))


def varil_istifi(t, r, i):
    """El pompalı yakıt varilleri; boşaldıkça devrilir."""
    tb = t.h
    eski = [P[0], P[0], P[1], P[2], D[3]]
    if i == 0:
        for x in (6, 20, 34, 48):
            varil(t, x, tb, YT, r, 13, 20, 0.86)
        for x in (13, 41):
            varil(t, x, tb - 20, YT, r, 13, 18, 0.86)
        px = 53
    elif i == 1:
        varil(t, 48, tb, YT, r, 13, 20, 0.86)
        varil(t, 34, tb, YT, r, 13, 20, 0.86)
        varil_yatik(t, 6, tb, eski, r)
        px = 53
    else:
        varil_yatik(t, 4, tb, eski, r)
        varil_yatik(t, 36, tb, eski, r)
        for x in range(24, 58):
            if r.random() < 0.8:
                t.nokta(x, tb - 1, GO[1])
        px = None
    if px:                                                                 # el pompası
        t.kutu(px, tb - 32, 2, 12, M[3])
        t.kutu(px - 2, tb - 34, 6, 3, M[2])
        t.cizgi(px + 3, tb - 33, px + 10, tb - 40, M[4], 2)
        t.cizgi(px + 3, tb - 32, px + 11, tb - 28, GO[1], 2)
        t.kutu(px + 11, tb - 28, 2, 14, GO[1])
    dip_otu(t, r, KO, 7, (3, 9))


URET = {
    'uzak': uzak, 'bacalar': bacalar, 'fabrika': fabrika, 'borular': borular, 'gecis': gecis,
    'zemin': zemin_, 'zemin_ot': lambda: zemin_ot(572, KO, [A_[1], A_[2], K[2], K[3]], 0.9), 'on_plan': on_plan_,
    'sus_boru': lambda: tek(56, 20, sus_boru, 51), 'sus_lastik': lambda: tek(52, 26, sus_lastik, 52), 'sus_pano': lambda: tek(42, 40, sus_pano, 53),
    'sus_duvar': lambda: tek(86, 58, sus_duvar, 54), 'sus_vagon': lambda: tek(64, 34, sus_vagon, 55), 'sus_kuru_ot': lambda: tek(34, 26, sus_kuru_ot, 56),
    'sus_tumsek': lambda: tek(104, 58, sus_tumsek, 57),
    'kaynak_metal_a': lambda: uc_kare(98, 54, forklift, 511), 'kaynak_metal_b': lambda: uc_kare(90, 40, boru_istifi, 512),
    'kaynak_odun_a': lambda: uc_kare(90, 50, palet_istifi, 513), 'kaynak_odun_b': lambda: uc_kare(86, 38, makaralar, 514),
    'kaynak_yakit_a': lambda: uc_kare(102, 52, yatik_tank, 515), 'kaynak_yakit_b': lambda: uc_kare(72, 44, varil_istifi, 516),
}

if __name__ == '__main__':
    calistir('sanayi', URET)
