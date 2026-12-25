#!/usr/bin/env python3
"""Hastane bölgesinin ("Karantina bahçesi") özgün çizimleri.
Kullanım: python3 tools/art/ortam/hastane.py [ad ...]     (adsız: hepsi)
Yazdığı yer: assets/environment/hastane/ortam/*.png; adlar `data/ambience/hastane/ortam.tres` ile eşleşir."""
import math
import os
import random

import numpy as np
from PIL import Image

from ortam_cizim import (AILE, BAYER, W, Tuval, agac, cali, calistir, cam, dal, gurultu, kume, ot, rgb, sirt_cizgisi, tas,
                         tek, uc_kare)
from yapi_cizim import (GO, akinti, dip_otu, kaplama, on_plan, ot_kusagi, panel, paslandir, pencere, sarmasik, silindir,
                        sinir_dip, sinir_zarfi, sirtlar, siva, tekerlek, ton, tugla, ufuk_dolgu, zemin, zemin_ot)

G, K, A_, O, T, S_, M, P, KM, L = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'kumas', 'lamba'))
V = [rgb(c) for c in ('#47473f', '#67675b', '#8a8a7a', '#aeac98', '#d0ccb4')]   # solmuş sıva ve çadır bezi
C = [rgb(c) for c in ('#2b3a39', '#42585a', '#64807c', '#90a69c')]              # solmuş hastane yeşili (küçük ayrıntı)
ELMA = [K[0], rgb('#8f2d28'), rgb('#b8402f'), rgb('#e07a48')]          # olgun meyve kızılı


def arti(t, x, y, b, c):
    """Sade artı işareti."""
    u = b // 3
    t.kutu(x + u, y, b - 2 * u, b, c)
    t.kutu(x, y + u, b, b - 2 * u, c)


# --- Yapılar ---
def blok(t, x, taban, w, kat, r, kat_b=30, cokuk=None):
    """Düz çatılı hastane kanadı: kat silmeleri, sıra pencereler; `cokuk` (x0, derinlik) çöken köşe."""
    b = kat * kat_b + 14
    def ust(xx):
        if cokuk and xx > cokuk[0]:
            f = (xx - cokuk[0]) / (w - cokuk[0])
            return b - cokuk[1] * (0.35 + 0.65 * f) - 5 * math.sin(xx * 0.55) * math.sin(xx * 0.21)
        return b
    siva(t, x, taban, ust, w, r, V, 0.78, [P[1], S_[2], S_[1]])
    for k in range(kat):
        y = taban - 12 - (k + 1) * kat_b + 6
        for q in range(10, w - 16, 22):
            if cokuk and q + 14 > cokuk[0] and k == kat - 1:
                continue
            pencere(t, x + q, y, 12, 17, r, [V[0], V[1], V[4]])
            akinti(t, x + q, y + 19, 12, 8, r, 2, [V[1], S_[1]], (3, 8))
        yy = taban - 6 - (k + 1) * kat_b
        for q in range(w):
            if t.dolu(x + q, yy):
                t.nokta(x + q, yy, V[4])
                t.nokta(x + q, yy + 1, V[1])
    son = int(cokuk[0]) if cokuk else w
    t.kutu(x - 3, taban - b - 3, son + 3, 4, V[3])
    t.kutu(x - 3, taban - b - 3, son + 3, 1, V[4])
    t.kutu(x - 3, taban - b + 1, son + 3, 1, V[0])
    return b


def karantina_cadiri(t, x, taban, w, h, r, kapi=True):
    """Kaburgalı beyaz karantina çadırı: soluk bez, yırtık şeritler, plastik kapı."""
    for xx in range(w):
        f = (xx - w / 2 + 0.5) / (w / 2)
        b = h * (1 - abs(f) ** 3.2) ** 0.55
        for k in range(int(b)):
            v = 0.86 - 0.24 * (f + 1) / 2 - 0.34 * (1 - k / h) ** 1.6
            if xx % 18 == 0:
                v += 0.12
            elif xx % 18 == 17:
                v -= 0.2
            if k > b - 2:
                v = 1
            t.nokta(x + xx, taban - 1 - k, ton(V, max(0, min(1, v)), x + xx, k))
    akinti(t, x, taban - h, w, h, r, w // 8, [V[1], O[2], V[2]], (6, 20))
    if kapi:
        kx = x + w // 2 - 9
        t.kutu(kx - 2, taban - 32, 22, 32, V[1])
        t.kutu(kx, taban - 30, 18, 30, GO[1])
        for q in range(0, 18, 3):
            u = r.randint(12, 29)
            t.kutu(kx + q, taban - 30, 2, u, C[1 if q % 2 else 2])
    arti(t, x + int(w * 0.18), taban - int(h * 0.62), 9, C[1])


def parmaklik(t, x0, x1, taban, h, r, eksik=0.06):
    """Bahçe parmaklığı: ince dikey çubuklar, iki kuşak, taş ayaklar."""
    for x in range(x0, x1, 5):
        if r.random() < eksik:
            continue
        for k in range(4, h):
            t.nokta(x, taban - k, M[1])
        t.nokta(x, taban - h, M[2])
        t.kutu(x - 1, taban - h + 2, 3, 1, M[1])
    for k in (9, h - 7):
        t.kutu(x0, taban - k, x1 - x0, 1, M[2])
        t.kutu(x0, taban - k + 1, x1 - x0, 1, M[0])
    for x in range(x0, x1 + 1, 82):
        ayak(t, x - 5, taban, h + 3, r)


def ayak(t, x, taban, h, r, w=11):
    for k in range(h):
        for q in range(w):
            c = ton(S_[:5], max(0, min(1, 0.72 - 0.4 * q / w + r.uniform(-0.05, 0.05))), x + q, k)
            if k % 9 == 8:
                c = S_[1]
            t.nokta(x + q, taban - k, c)
    t.kutu(x - 1, taban - h - 1, w + 2, 3, S_[4])
    t.kutu(x - 1, taban - h + 2, w + 2, 1, S_[1])


def park_lambasi(t, x, taban, b):
    t.kutu(x, taban - b, 2, b, M[1])
    t.kutu(x, taban - b, 1, b, M[2])
    t.kutu(x - 1, taban - 8, 4, 8, M[1])
    for k in range(9):
        t.nokta(x + 1 + k, taban - b - round(4 * math.sin(k / 9 * math.pi)), M[1])
    t.kutu(x + 7, taban - b, 7, 2, M[2])
    t.kutu(x + 8, taban - b + 2, 5, 5, S_[3])


# --- Arka plan katmanları ---
def uzak():
    def on(t, r, y1, y2):
        for x, w, b in ((120, 26, 20), (150, 16, 30), (172, 34, 16), (640, 20, 24), (666, 30, 15), (704, 14, 34)):  # uzak kasaba blokları
            t.kutu(x, y2[x] - b, w, b + 10, S_[2])
            t.kutu(x, y2[x] - b, w, 1, S_[3])
            for q in range(3, w - 3, 5):
                for k in range(4, b - 2, 6):
                    t.kutu(x + q, y2[x] - b + k, 2, 2, S_[1])
        t.kutu(720, y2[720] - 46, 1, 14, S_[2])
    return sirtlar(411, on, 64, 112)


def semt():
    """Orta uzak: ağaçlı semt; kiremit çatılar, su kulesi, uzak hastane kanadı."""
    r = random.Random(423)
    h = 170
    t = Tuval(W, h, True)
    y0 = sirt_cizgisi(W, 120, 9, r, [(1, 0.5), (3, 0.5), (4, 0.4)])
    yog = gurultu(W, 2, 70, r, True)[0]
    def agaclar(xs, k):
        for x in xs:
            b = (24 + 40 * yog[x] + r.uniform(-8, 8)) * k
            by = int(y0[x]) + 14
            z = r.random()
            if z < 0.3:
                cam(t, x, by, b * 1.15, [O[0], O[1], O[2]], r, 0.22)
            elif z < 0.75:
                kume(t, x, by - b * 0.55, b * 0.28, b * 0.36, r.choice(([O[1], O[2], O[3]], [A_[0], A_[1], A_[2]], [O[1], O[2], O[3]], [K[0], K[1], K[2]])), r)
                t.cizgi(x, by, x, by - b * 0.4, G[1])
            else:
                dal(t, x, by, r.uniform(-0.05, 0.05), b * 0.42, 2, [G[1], G[1], G[2], G[2]], r, [], ince=0.7)
    agaclar([x for x in range(0, W, 11)], 1.0)
    for x, w, b in ((70, 44, 26), (128, 36, 32), (560, 40, 28), (612, 52, 24), (880, 38, 30)):      # evler
        by = int(y0[x + w // 2]) + 10
        t.kutu(x, by - b, w, b, V[1])
        t.kutu(x, by - b, 3, b, V[2])
        for k in range(14):
            t.kutu(x - 3 + k, by - b - k, w + 6 - 2 * k, 1, P[1] if k < 12 else P[2])
        for q in range(7, w - 8, 12):
            t.kutu(x + q, by - b + 7, 6, 8, GO[2])
        t.kutu(x + w - 12, by - b - 18, 5, 14, S_[1])
    x = 340                                                                # uzak kanat
    by = int(y0[x]) + 10
    t.kutu(x, by - 62, 120, 62, V[2])
    t.kutu(x, by - 62, 120, 2, V[4])
    t.kutu(x + 44, by - 78, 30, 16, V[1])
    for q in range(6, 114, 9):
        for k in (8, 24, 40):
            t.kutu(x + q, by - 62 + k, 5, 8, GO[2] if (q + k) % 4 else V[1])
    x = 760                                                                # su kulesi
    by = int(y0[x]) + 10
    for s in (-13, -4, 4, 13):
        t.cizgi(x + s * 0.7, by - 72, x + s, by, G[1])
    for k in (20, 44):
        t.cizgi(x - 12, by - k, x + 12, by - k - 14, G[1])
        t.cizgi(x + 12, by - k, x - 12, by - k - 14, G[1])
    silindir(t, x - 14, by - 98, 28, 26, V[:4])
    for k in range(7):
        t.kutu(x - 14 + k * 2, by - 98 - k, 28 - k * 4, 1, V[2])
    agaclar([x for x in range(5, W, 17)], 0.62)
    ufuk_dolgu(t, y0, [O[1], O[2]])
    return t


def bina():
    """Orta: çok katlı hastane binası, çöken doğu kanadı, saçaklı acil girişi, sarmaşık; çevresinde soluk ağaçlar."""
    r = random.Random(437)
    h = 230
    t = Tuval(W, h, True)
    taban = h - 26
    for x in range(0, W, 9):
        kume(t, x, taban - r.uniform(1, 7), 11, r.uniform(8, 15), [G[0], O[0], O[1], O[2]], r)
    for x, b, k, y in ((50, 142, 7, A_), (128, 118, 5, None), (660, 152, 7, O), (724, 122, 5, K), (900, 156, 8, None), (972, 120, 5, A_)):
        agac(t, x, taban + 4, b, k, r, y[:5] if y else None, 0.72)
    for x, b in ((800, 100), (826, 78), (1010, 84)):
        cam(t, x, taban + 4, b, [O[0], O[1], O[2]], r, 0.22)
    blok(t, 440, taban + 6, 150, 3, r, 30, (84, 40))
    b = blok(t, 214, taban + 6, 236, 4, r, 30)
    tb = taban + 6
    t.kutu(300, tb - b - 20, 54, 18, V[2])                                 # çatı katı, anten
    t.kutu(300, tb - b - 21, 54, 2, V[4])
    t.kutu(306, tb - b - 14, 10, 8, GO[1])
    for k in range(30):
        t.nokta(342, tb - b - 21 - k, M[1])
    for k in (10, 18):
        t.cizgi(336, tb - b - 21 - k, 348, tb - b - 21 - k, M[1])
    t.kutu(376, tb - b - 28, 27, 27, V[1])                                 # çatı tabelası: artı
    t.kutu(377, tb - b - 27, 25, 25, V[4])
    arti(t, 380, tb - b - 24, 19, C[1])
    t.kutu(290, tb - 34, 78, 5, V[1])                                      # acil girişi saçağı
    t.kutu(290, tb - 34, 78, 1, V[4])
    for q in (294, 360):
        t.kutu(q, tb - 29, 4, 29, V[1])
    t.kutu(304, tb - 28, 48, 28, GO[1])
    for q in (304, 322, 340):
        t.kutu(q, tb - 28, 1, 28, M[1])
    t.cizgi(310, tb - 24, 318, tb - 12, M[2])
    for x, y, rr in ((214, 40, 30), (222, 78, 24), (438, 60, 20), (520, 70, 40), (560, 50, 30)):
        sarmasik(t, x - rr // 2, tb - y - rr, rr, rr * 2, r, [O[0], O[1], O[2], O[3]], 14)
    sarmasik(t, 214, tb - 118, 14, 110, r, [O[0], O[1], O[2], K[2]], 16)
    for x in range(560, 612, 7):                                           # moloz eteği
        tas(t, x, tb + 1, r.randint(9, 16), r.randint(5, 12), r, [V[0], V[1], V[1], V[2], V[3]])
    for x in range(0, W, 7):
        z = r.random()
        pal = [O[0], O[1], O[2], O[3]] if z < 0.86 else [A_[0], A_[1], A_[2]]
        kume(t, x, taban + r.uniform(7, 14), 10, r.uniform(6, 11), pal, r)
    for x in range(W):
        for y in range(taban + 10, h):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
    return t


def bahce():
    """Oyun düzleminin hemen arkası: parmaklık, karantina çadırları, park lambası, iri ağaçlar, azmış çit bitkisi."""
    r = random.Random(452)
    h = 250
    t = Tuval(W, h, True)
    taban = h - 10
    agac(t, 90, taban, 186, 11, random.Random(7), A_[:5], 0.72)
    agac(t, 640, taban, 170, 9, r, None, 0)
    agac(t, 700, taban, 124, 5, r, O[1:5], 0.6)
    parmaklik(t, 150, 396, taban, 44, r)
    parmaklik(t, 760, 842, taban, 44, r, 0.2)
    karantina_cadiri(t, 452, taban + 1, 112, 58, r)
    karantina_cadiri(t, 884, taban + 1, 88, 50, r, False)
    park_lambasi(t, 418, taban, 112)
    for x, w_, hh, pal in ((30, 70, 24, O[:5]), (200, 74, 26, O[:5]), (300, 60, 18, O[:5]), (436, 40, 16, A_[:4]), (590, 60, 22, O[:5]),
                           (728, 60, 26, O[:5]), (860, 48, 20, K[:5]), (992, 66, 24, O[:5])):
        cali(t, x, taban + 2, w_, hh, pal, r)
    for x in range(0, W, 7):
        if r.random() < 0.4:
            ot(t, x, taban + 3, r.uniform(10, 19), [O[1], O[2], O[3], O[4]], r, 3, 4)
    ot_kusagi(t, taban, r, [O[0], O[1], O[1], O[2], O[3]])
    return t


# --- Zemin ve ön plan ---
def zemin_():
    def ust(t, r, yuz):
        kaplama(t, r, yuz, ((30, 330), (470, 640), (760, 990)), [V[0], S_[1], S_[2], V[2], V[3]], 5, 17)
    return zemin(471, ust)


def on_plan_():
    g = GO
    def parmak(t, r, x, y0):
        for q in range(-46, 50, 9):
            e = 0.0 if q < 20 else 0.18
            b = 38 if q != 8 else 20
            yb = int(y0[(x + q) % W]) + 5
            for k in range(b):
                t.kutu(x + q + e * k, yb - k, 2, 1, g[1])
            t.kutu(x + q - 1 + e * b, yb - b + 2, 4, 1, g[1])
        for k in (14, 30):
            t.cizgi(x - 50, y0[x] - k + 4, x + 24, y0[x] - k + 4, g[2], 2)
            t.cizgi(x + 24, y0[x] - k + 4, x + 58, y0[x] - k + 8, g[1], 2)
    def citbitki(t, r, x, y0):
        for q in range(-44, 45, 8):
            kume(t, x + q, y0[x] - 6 - 7 * (1 - (q / 50) ** 2), 9, 9, [g[0], g[1], g[1], g[2]], r)
    return on_plan(481, ((300, 52, parmak), (850, 46, citbitki)))


# --- Bölge sınırı ---
def gecis():
    """Bahçe duvarı ve taş kapı ayakları; arkasında çam ve sararan ağaçlar, üstünde sarmaşık."""
    r = random.Random(491)
    w, h = 420, 226
    t = Tuval(w, h)
    taban = h - 3
    xs = list(range(34, w - 34, 14))
    r.shuffle(xs)
    for x in xs:
        cam(t, x, taban, (104 + 80 * r.random()) * (0.42 + 0.58 * sinir_zarfi(w, x)), [O[0], O[0], O[1]], r, 0.2)
    for x, b, k, y in ((92, 146, 7, A_), (206, 178, 9, None), (326, 152, 8, O)):
        agac(t, x, taban, b, k, r, y[:5] if y else None, 0.75)
    def ust(xx):
        f = xx / 268
        return 62 - (26 * max(0, 0.16 - f) / 0.16 + 34 * max(0, f - 0.8) / 0.2) + 3 * math.sin(xx * 0.4) * (f > 0.8 or f < 0.16)
    siva(t, 76, taban, ust, 268, r, V, 0.62, [P[1], S_[2], P[0]])
    for x in (120, 262):
        ayak(t, x, taban, 80, r, 18)
        for yy in range(-6, 7):
            for xx in range(-6, 7):
                if math.hypot(xx, yy) < 6.4:
                    t.nokta(x + 9 + xx, taban - 88 + yy, S_[4] if xx + yy < -2 else (S_[3] if xx + yy < 5 else S_[1]))
    sarmasik(t, 80, taban - 64, 250, 40, r, [O[0], O[1], O[2], O[3]], 26)
    sinir_dip(t, r, ([G[0], O[0], O[1], O[2]], [O[0], O[1], O[2], O[3]], A_[:4]), taban)
    return t


# --- Süsler ---
def sus_cadir(t, r):
    karantina_cadiri(t, 4, t.h, t.w - 8, t.h - 2, r)
    dip_otu(t, r)


def sus_bank(t, r):
    h = t.h
    for x in (7, 37):
        t.kutu(x, h - 19, 2, 19, M[1])
        t.kutu(x + 4, h - 9, 2, 9, M[1])
    for k, c in ((19, 3), (16, 2), (13, 2)):
        t.kutu(3, h - k, 41, 2, G[c])
    t.kutu(3, h - 10, 43, 2, G[3])
    t.kutu(3, h - 8, 43, 1, G[0])
    t.sil(20, h - 16)
    t.kutu(26, h - 13, 9, 2, GO[1])                                        # kırık kalas
    dip_otu(t, r)


def sus_sedye(t, r):
    """Terk edilmiş tekerlekli sedye, üstünde buruşuk çarşaf."""
    h = t.h
    t.kutu(4, h - 15, 42, 2, M[3])
    t.kutu(4, h - 13, 42, 1, M[1])
    t.cizgi(12, h - 13, 34, h - 4, M[2])
    t.cizgi(34, h - 13, 12, h - 4, M[2])
    t.kutu(10, h - 4, 27, 1, M[1])
    for x in (11, 35):
        tekerlek(t, x, h - 3, 2)
    for x in range(8, 42):
        b = 3 + round(1.4 * math.sin(x * 0.7)) + (3 if x < 16 else 0)
        for k in range(b):
            t.nokta(x, h - 16 - k, V[4 if k == b - 1 else 3])
    for q in range(8):
        t.kutu(30 + q, h - 15, 1, 5 + (q % 3), V[2 if q % 3 else 3])
    t.cizgi(4, h - 15, 1, h - 21, M[2])
    dip_otu(t, r, None, 8, (3, 7))


def sus_sandalye(t, r):
    """Devrik tekerlekli sandalye."""
    h = t.h
    tekerlek(t, 12, h - 9, 8, False, False)
    for i in range(50):
        a = math.tau * i / 50
        t.nokta(round(12 + 8 * math.cos(a)), round(h - 9 + 8 * math.sin(a)), M[3 if a > 3.4 else 1])
    for a in range(0, 180, 45):
        q = math.radians(a)
        t.cizgi(12 - 7 * math.cos(q), h - 9 - 7 * math.sin(q), 12 + 7 * math.cos(q), h - 9 + 7 * math.sin(q), M[1])
    t.cizgi(12, h - 9, 28, h - 14, M[2], 2)
    t.kutu(16, h - 14, 13, 3, C[1])
    t.cizgi(16, h - 14, 13, h - 27, C[1], 3)
    t.cizgi(13, h - 27, 8, h - 28, M[2], 2)
    t.cizgi(28, h - 13, 31, h - 3, M[2])
    tekerlek(t, 29, h - 3, 2)
    dip_otu(t, r, None, 7, (3, 7))


def sus_perde(t, r):
    """Karantina engeli: iki ayak arasında yırtık soluk bez."""
    h = t.h
    for x in (4, 48):
        t.kutu(x, h - 33, 2, 33, M[2])
        t.cizgi(x - 4, h - 1, x + 1, h - 8, M[1])
        t.cizgi(x + 5, h - 1, x + 1, h - 8, M[1])
    for x in range(6, 48):
        s = round(3 * math.sin((x - 6) / 42 * math.pi))
        b = 20 + round(3 * math.sin(x * 0.5)) - (8 if 28 < x < 36 else 0)
        for k in range(b):
            v = 0.8 - 0.3 * k / b - (0.2 if x % 9 > 6 else 0)
            t.nokta(x, h - 32 + s + k, ton(V, v, x, k))
    arti(t, 12, h - 25, 9, C[1])
    dip_otu(t, r, None, 7)


def sus_saksi(t, r):
    """Taş çiçeklik: azmış ot ve birkaç solgun çiçek."""
    h = t.h
    for k in range(11):
        u = 15 + k // 3
        for x in range(-u, u):
            t.nokta(20 + x, h - 1 - k, ton(S_[:5], max(0, min(1, 0.7 - 0.35 * (x + u) / (2 * u) - (0.2 if k < 3 else 0))), x, k) if k < 9 else S_[4 if x < 6 else 3])
    for q in (-12, -4, 5, 12):
        kume(t, 20 + q, h - 15, 6, 5, O[:5], r)
        ot(t, 20 + q, h - 11, 13, O[1:5], r, 4, 4)
    for q, y in ((9, 19), (18, 23), (27, 18), (31, 21)):
        t.kutu(q, h - y, 2, 2, A_[3])
    dip_otu(t, r)


def sus_morg(t, r):
    """Çöken alçak kanat: sıvası dökük duvar, düşmüş saçak (çatlak morg duvarı bunun önündedir)."""
    w, h = t.w, t.h
    def ust(q):
        f = q / (w - 8)
        return max(5, (h - 8) * (1 - max(0, 0.14 - f) * 4.6) - 52 * max(0, f - 0.66) / 0.34 * 0.86 + 3 * math.sin(q * 0.45) * (f < 0.14 or f > 0.66))
    siva(t, 4, h, ust, w - 8, r, V, 0.68, [P[1], S_[2], P[0]])
    t.kutu(18, h - 60, 62, 4, V[3])
    t.kutu(18, h - 60, 62, 1, V[4])
    t.kutu(18, h - 56, 62, 1, V[0])
    pencere(t, 24, h - 44, 13, 15, r, [V[0], V[1], V[4]], 0.6)
    for x in range(w - 38, w - 6, 7):
        tas(t, x, h, r.randint(7, 13), r.randint(4, 9), r, [V[0], V[1], V[1], V[2], V[3]])
    sarmasik(t, 4, h - 58, 24, 50, r, [O[0], O[1], O[2], O[3]], 8)
    dip_otu(t, r)


def nesne_kapi():
    """Bölge kapısının (`locked_door`) aynı çizimi, dünyanın taş ve metal tonlarında: mor taş yok, kilit ve uyarı rengi aynı."""
    kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
    a = np.array(Image.open(os.path.join(kok, 'assets', 'environment', 'locked_door', 'locked_door.png')).convert('RGBA'))
    t = Tuval(a.shape[1], a.shape[0])
    for y, x in zip(*a[..., 3].nonzero()):
        r, g, b = (int(v) for v in a[y, x, :3])
        c = (r, g, b)
        if b >= g and b >= r - 6:                                          # soğuk renk: taş (kırmızısı yeşilden çok) ya da çelik
            renk = S_ if r > g else [C[0], C[1], C[2], C[3], M[4], M[5]]
            c = renk[min(5, int((r + g + b) / 3 / 256 * 7.4))]
        t.nokta(x, y, c)
    return t


# --- Kaynak yerleri ---
def elma(t, r, i):
    """Bahçenin elma ağacı: dallarda ve dipte kızıl elmalar; bitince yalnız yeşil taç."""
    cx, tb = t.w // 2, t.h - 1
    agac(t, cx, tb, t.h * 0.86, 9, r, [O[0], O[1], O[2], O[3], O[4]] if i < 2 else [O[0], O[1], O[1], O[2], O[2]], 0.95 if i < 2 else 0.6)
    q = random.Random(19)
    n = (26, 9, 0)[i]
    k = dene = 0
    while k < n and dene < 4000:
        dene += 1
        x, y = q.randrange(6, t.w - 8), q.randrange(4, int(t.h * 0.62))
        if not (t.dolu(x, y) and t.dolu(x + 2, y + 2) and t.dolu(x, y + 2)):
            continue
        t.kutu(x, y, 3, 3, ELMA[2])
        t.nokta(x, y, ELMA[3])
        t.nokta(x + 2, y + 2, ELMA[1])
        t.nokta(x + 1, y - 1, O[4])
        k += 1
    if i < 2:                                                              # dipte sepet
        t.kutu(cx + 14, tb - 9, 18, 10, A_[1])
        for x in range(18):
            for y in range(10):
                if (x // 2 + y // 2) % 2:
                    t.nokta(cx + 14 + x, tb - 9 + y, A_[2])
        t.kutu(cx + 13, tb - 10, 20, 1, A_[3])
        for x in range(15, 31, 4)[: 4 if i == 0 else 2]:
            t.kutu(cx + x, tb - 13, 3, 3, ELMA[2])
            t.nokta(cx + x, tb - 13, ELMA[3])
    for x in (cx - 20, cx - 9, cx + 38)[: (3, 1, 0)[i]]:
        t.kutu(x, tb - 2, 3, 3, ELMA[2])
        t.nokta(x, tb - 2, ELMA[3])
    for x in (cx - 12, cx + 6, cx - 24):
        ot(t, x, tb, 8, O[1:5], r, 6, 5)


def tarh(t, r, i):
    """Hasta bahçesinin tahta kenarlı sebze tarhı: domates sırıkları, balkabağı."""
    w, tb = t.w, t.h - 1
    for x in range(10, w - 6, 13):                                         # sırık ve bitki
        t.kutu(x, tb - 34, 1, 26, G[3])
        for k in range(8, 32, 5):
            kume(t, x + r.randint(-1, 2), tb - k, 5, 4, O[:5] if i < 2 else [O[0], O[1], O[2], A_[1]], r, 0 if i < 2 else 0.35)
    t.cizgi(8, tb - 31, w - 8, tb - 30, G[2])
    q = random.Random(5)
    for k in range((15, 5, 0)[i]):
        x, y = 8 + (k % 5) * 13 + q.randint(0, 6), tb - 12 - (k // 5) * 7 - q.randint(0, 3)
        t.kutu(x, y, 3, 3, ELMA[2])
        t.nokta(x, y, ELMA[3])
        t.nokta(x + 2, y + 2, ELMA[1])
        t.nokta(x + 1, y - 1, O[4])
    for k in range(8):                                                     # kasa
        for x in range(3, w - 3):
            c = G[4] if k == 7 else (G[3] if k > 4 else (G[1] if k == 4 else G[2]))
            if (x - 3) % 27 == 0:
                c = G[1]
            t.nokta(x, tb - k, c)
    t.kutu(4, tb - 9, w - 8, 2, T[2])
    dip_otu(t, r, None, 8, (3, 7))


def karyola(t, r, i):
    """Avluya yığılmış hastane karyolaları."""
    tb = t.h - 1
    def yatak(x, y, e, tam=True):
        c = M
        for q in range(50):
            yy = y + round(q * e)
            t.kutu(x + q, yy, 1, 2, c[4])
            t.nokta(x + q, yy + 2, c[1])
            if q % 6 == 0:
                t.kutu(x + q, yy + 2, 1, 2, c[2])
        for q, b in ((0, 16), (48, 12)):
            yy = y + round(q * e)
            for k in range(-b, 9):
                t.nokta(x + q, yy + k, c[4])
                t.nokta(x + q + 1, yy + k, c[2])
            for s in (-b, -b // 2):
                t.kutu(x + q - 3, yy + s, 8, 1, c[3])
        if tam:
            for q in range(8, 44):
                for k in range(4):
                    t.nokta(x + q, y + round(q * e) - 1 - k, V[3 if k < 3 else 4] if (q // 5) % 3 else C[2])
    if i == 0:
        yatak(24, tb - 31, 0.08)
        yatak(6, tb - 20, 0.0)
        yatak(28, tb - 9, 0.0, False)
    elif i == 1:
        yatak(16, tb - 9, 0.0)
        t.cizgi(68, tb, 78, tb - 20, M[3], 2)
    else:
        for x in (12, 60):
            t.kutu(x, tb - 9, 2, 10, P[2])
        t.kutu(12, tb - 5, 50, 1, P[2])
        t.kutu(12, tb - 6, 50, 1, P[3])
        t.kutu(34, tb - 2, 14, 2, V[1])
    paslandir(t, 0, 0, t.w, t.h, r, 0.72)
    dip_otu(t, r, None, 7)


def klima(t, r, i):
    """Çatıdan sökülüp bahçeye indirilmiş klima santrali: iki pervane, hava kanalı."""
    tb = t.h - 1
    if i < 2:
        panel(t, 6, tb - 34, 56, 32, M[1:6] if i == 0 else M[:5], 0, 0.7)
    else:
        for x in (6, 33, 60):
            t.kutu(x, tb - 34, 2, 33, P[2])
        for y in (34, 3):
            t.kutu(6, tb - y, 56, 2, P[2])
            t.kutu(6, tb - y, 56, 1, P[3])
        t.kutu(10, tb - 14, 14, 11, M[1])
    for k, cx in enumerate((20, 47)):
        if i == 2:
            continue
        for yy in range(-11, 12):
            for xx in range(-11, 12):
                d = math.hypot(xx, yy)
                if d < 11.5:
                    c = GO[1] if d < 10 else M[1]
                    if i == 0 or k == 1:
                        a = (math.atan2(yy, xx) + d * 0.09) % (math.tau / 4)
                        if d < 9.5 and a < 0.75:
                            c = M[4] if a < 0.35 else M[2]
                        if d < 2.5:
                            c = M[3]
                    t.nokta(cx + xx, tb - 18 + yy, c)
    if i == 0:
        panel(t, 62, tb - 22, 16, 15, M[1:6], 4)                           # kanal ağzı
        t.kutu(72, tb - 20, 5, 11, GO[1])
    t.kutu(4, tb - 2, 60, 2, M[1])
    if i == 1:
        t.cizgi(66, tb, 74, tb - 13, M[4], 3)
    paslandir(t, 4, tb - 36, 76, 36, r, 0.64)
    dip_otu(t, r, None, 7)


def ilac_kutusu(t, x, taban, w=10, h=8):
    """Beyaz ilaç kutusu: kızıl artı (türün rengi)."""
    panel(t, x, taban - h, w, h, [V[1], V[2], V[4], rgb('#e8e2cb')], 0, 0.85)
    arti(t, x + w // 2 - 3, taban - h + 1, 6 if h > 6 else 5, rgb('#b23a35'))


def ambulans(t, r, i):
    """Kapısı açık kalmış ambulans: ilaç kutuları azalır, sonunda içi boş kalır."""
    tb = t.h - 1
    for x in range(6, 98):                                                 # gövde: sol arka, sağ burun
        if x < 70:
            ust = 40 if x > 8 else 38
        elif x < 82:
            ust = 39 - (x - 70) * 1.35
        else:
            ust = 22 - (x - 82) * 0.25
        for k in range(7, int(ust)):
            v = 0.86 - 0.16 * (x - 6) / 92 - (0.28 if k < 13 else 0) + (0.12 if k > ust - 2 else 0)
            c = ton(V, max(0, min(1, v)), x, k)
            if 17 < k < 22:
                c = C[2] if k > 18 else C[1]
            if x in (30, 58, 74):
                c = V[1]
            t.nokta(x, tb - k, c)
    t.kutu(60, tb - 35, 12, 10, M[1])                                      # camlar
    for x in range(74, 82):
        for k in range(24, int(37 - (x - 74) * 1.35)):
            t.nokta(x, tb - k, M[1])
    t.cizgi(62, tb - 28, 67, tb - 34, M[3])
    arti(t, 38, tb - 37, 13, C[1])
    t.kutu(34, tb - 43, 16, 3, K[2] if i < 2 else K[0])                    # tepe lambası
    t.kutu(34, tb - 43, 7, 1, K[3])
    t.kutu(95, tb - 17, 3, 4, A_[4] if i == 0 else S_[1])
    # arka bölme (sol): açık kapı, raflar
    t.kutu(8, tb - 36, 21, 27, GO[1])
    t.kutu(8, tb - 23, 21, 1, V[1])
    t.kutu(8, tb - 10, 21, 1, V[2])
    if i < 2:
        for x, y in (((9, 23), (19, 23), (9, 10), (19, 10)) if i == 0 else ((19, 10),)):
            ilac_kutusu(t, x, tb - y, 9, 8)
    t.kutu(2, tb - 36, 5, 27, V[3])                                        # yana açılan kapı
    t.kutu(2, tb - 36, 1, 27, V[4])
    t.kutu(6, tb - 36, 1, 27, V[1])
    if i == 0:
        ilac_kutusu(t, 8, tb + 1, 11, 9)
        ilac_kutusu(t, 21, tb + 1, 10, 8)
    if i == 2:
        panel(t, 12, tb - 5, 12, 6, V[:4], 0, 0.5)
        t.kutu(13, tb - 5, 10, 2, GO[1])
    paslandir(t, 6, tb - 42, 92, 36, r, 0.68)
    for cx in (28, 82):
        for yy in range(-9, 3):
            for xx in range(-9, 10):
                if math.hypot(xx, yy) < 9.3:
                    t.nokta(cx + xx, tb - 7 + yy, GO[0])
        tekerlek(t, cx, tb - 7, 7, True, not (i == 2 and cx == 82))
    dip_otu(t, r, None, 6, (4, 10))


def ilac_rafi(t, r, i):
    """Yarı açık karantina çadırı; içindeki rafta ilaç kutuları."""
    w, tb = t.w, t.h - 1
    for x in range(10, w - 10):                                            # karanlık iç
        for k in range(44):
            t.nokta(x, tb - k, GO[2] if k > 34 else (GO[1] if (x + k) % 9 else GO[2]))
    for y in (2, 15, 28):
        t.kutu(16, tb - y, w - 32, 2, M[3])
        t.kutu(16, tb - y + 1, w - 32, 1, M[1])
    for x in (16, w - 18):
        t.kutu(x, tb - 40, 2, 41, M[2])
    dolu = [[(19, 2), (31, 2), (43, 2), (55, 2), (22, 15), (35, 15), (49, 15), (27, 28), (41, 28)], [(31, 2), (49, 15), (19, 2)], []][i]
    for x, y in dolu:
        ilac_kutusu(t, x, tb - y, 11, 9)
    if i == 2:
        t.cizgi(20, tb - 15, 44, tb - 4, M[2], 2)
    # bez: tavan ve iki yan
    for x in range(2, w - 2):
        f = (x - w / 2) / (w / 2 - 2)
        ust = 44 + 12 * (1 - abs(f) ** 2.2)
        alt = 40 if abs(f) < 0.76 else 0
        alt -= round(2 * math.sin(x * 0.6)) if alt else 0
        for k in range(int(alt), int(ust)):
            v = 0.88 - 0.24 * (f + 1) / 2 - 0.25 * (1 - k / 56) - (0.18 if x % 13 == 12 else 0)
            if k > ust - 2:
                v = 1
            t.nokta(x, tb - k, ton(V if i < 2 else V[:4], max(0, min(1, v)), x, k))
    akinti(t, 2, tb - 56, w - 4, 56, r, 9, [V[1], O[2]], (5, 16))
    arti(t, w // 2 - 5, tb - 53, 11, C[1])
    dip_otu(t, r, None, 7)


def ilac_arabasi(t, r, i):
    """Devrilmiş ilaç arabası: çekmeceleri saçılmış, kutular dibinde."""
    tb = t.h - 1
    panel(t, 14, tb - 21, 34, 21, [C[0], C[1], C[2], C[3]], 0, 0.7)
    for x in (22, 31, 40):                                                 # yan yatmış çekmeceler
        t.kutu(x, tb - 20, 1, 19, C[0])
        t.kutu(x + 3, tb - 12, 2, 4, M[4])
    if i > 0:
        t.kutu(23, tb - 19, 8, 17, GO[1])
    if i > 1:
        t.kutu(32, tb - 19, 15, 17, GO[1])
        t.kutu(39, tb - 19, 1, 17, C[1])
    for y in (4, 17):
        tekerlek(t, 11, tb - y, 2)
        t.kutu(12, tb - y, 3, 1, M[2])
    t.kutu(48, tb - 23, 3, 24, M[3])
    t.kutu(48, tb - 23, 1, 24, M[4])
    if i == 0:
        ilac_kutusu(t, 52, tb + 1, 12, 10)
        ilac_kutusu(t, 55, tb - 9, 11, 8)
        ilac_kutusu(t, 24, tb - 21, 12, 9)
        ilac_kutusu(t, 66, tb + 1, 9, 7)
    elif i == 1:
        ilac_kutusu(t, 54, tb + 1, 12, 10)
    else:
        for x in (58, 66):
            t.kutu(x, tb - 1, 5, 2, V[2])
    dip_otu(t, r, None, 7, (3, 8))


URET = {
    'uzak': uzak, 'semt': semt, 'hastane': bina, 'bahce': bahce, 'gecis': gecis,
    'zemin': zemin_, 'zemin_ot': lambda: zemin_ot(472, [O[0], O[1], O[2], O[3], O[3]], [O[1], O[2], A_[2], A_[1]], 0.9), 'on_plan': on_plan_,
    'sus_cadir': lambda: tek(92, 50, sus_cadir, 41), 'sus_bank': lambda: tek(48, 24, sus_bank, 42), 'sus_sedye': lambda: tek(50, 24, sus_sedye, 43),
    'sus_sandalye': lambda: tek(36, 30, sus_sandalye, 44), 'sus_perde': lambda: tek(56, 36, sus_perde, 45), 'sus_saksi': lambda: tek(42, 28, sus_saksi, 46),
    'sus_morg': lambda: tek(136, 66, sus_morg, 47),
    'nesne_kapi': nesne_kapi,
    'kaynak_yiyecek_a': lambda: uc_kare(112, 92, elma, 411), 'kaynak_yiyecek_b': lambda: uc_kare(76, 38, tarh, 412),
    'kaynak_metal_a': lambda: uc_kare(86, 50, karyola, 413), 'kaynak_metal_b': lambda: uc_kare(82, 38, klima, 414),
    'kaynak_ilac_a': lambda: uc_kare(102, 46, ambulans, 415), 'kaynak_ilac_b': lambda: uc_kare(86, 58, ilac_rafi, 416),
    'kaynak_ilac_c': lambda: uc_kare(80, 32, ilac_arabasi, 417),
}

if __name__ == '__main__':
    calistir('hastane', URET)
