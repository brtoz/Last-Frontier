#!/usr/bin/env python3
"""Askeri bölgesinin ("Terk edilmiş kontrol noktası") özgün çizimleri.
Kullanım: python3 tools/art/ortam/askeri.py [ad ...]     (adsız: hepsi)
Yazdığı yer: assets/environment/askeri/ortam/*.png; adlar `data/ambience/askeri/ortam.tres` ile eşleşir."""
import math
import random

from ortam_cizim import (AILE, W, Tuval, agac, cali, calistir, cam, dal, gurultu, kume, ot, rgb, sirt_cizgisi, tas, tek,
                         uc_kare)
from yapi_cizim import (GO, akinti, dip_otu, kaplama, kumtorba, on_plan, orgu, ot_kusagi, panel, paslandir, rulo, sandik,
                        silindir, sinir_dip, sinir_zarfi, sirtlar, tekerlek, ton, ufuk_dolgu, varil, zemin, zemin_ot)

G, K, A_, O, T, S_, M, P, KM, L = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'kumas', 'lamba'))
H = [rgb(c) for c in ('#2a2c1f', '#3d4230', '#565b3f', '#737557', '#939271')]  # haki boya (bölgenin tek ek dizisi)


# --- Yapılar ---
def baraka(t, x, taban, w, h, renk, r, kapi=True, pas=0.62):
    """Yarım silindir oluklu sac baraka; `renk` 5 tonlu dizi."""
    for xx in range(w):
        f = (xx - w / 2 + 0.5) / (w / 2)
        b = h * math.sqrt(max(0, 1 - f * f))
        for k in range(int(b)):
            d = math.hypot(f, k / h)
            q = int(d * h / 3)
            v = 0.62 - 0.32 * f - 0.2 * (1 - k / h) + (0.1 if d > 0.93 else 0)
            c = ton(renk, max(0, min(1, v)), x + xx, taban - k)
            if d <= 0.93 and xx % 6 == 0:
                c = renk[1]
            t.nokta(x + xx, taban - k, c)
    paslandir(t, x, taban - h, w, h, r, pas, olcek=11)
    akinti(t, x, taban - h, w, h * 0.7, r, w // 9, [P[1], P[2], renk[1]])
    if kapi:
        kw = int(w * 0.34)
        kx = x + w // 2 - kw // 2
        kh = int(h * 0.62)
        t.kutu(kx - 2, taban - kh - 2, kw + 4, kh + 2, renk[1])
        t.kutu(kx, taban - kh, kw, kh, GO[1])
        for xx in range(kw // 2 - 2):                                      # aralık kalmış kanat
            for k in range(kh):
                t.nokta(kx + xx, taban - k, renk[3 if xx % 5 == 0 else 2])
        for s in (0.2, 0.8):
            t.kutu(x + int(w * s) - 4, taban - int(h * 0.42), 8, 6, GO[1])
            t.kutu(x + int(w * s) - 5, taban - int(h * 0.42) + 6, 10, 1, renk[4])


def kule(t, x, taban, b, w, renk, r):
    """Nöbet kulesi: dört ayak, çapraz bağ, kulübe, saçak, sönük ışıldak."""
    ust = taban - b
    for s, c in ((0, 2), (w - 3, 1)):
        for k in range(b - 30):
            e = (b - 30 - k) * 0.0 + k * 0
            t.kutu(x + s, taban - k, 3, 1, renk[c])
            t.nokta(x + s, taban - k, renk[c + 1])
    for k in range(0, b - 34, 26):
        t.cizgi(x + 2, taban - k, x + w - 3, taban - k - 26, renk[1])
        t.cizgi(x + w - 3, taban - k, x + 2, taban - k - 26, renk[1])
        t.kutu(x, taban - k - 26, w, 2, renk[2])
    t.kutu(x - 6, ust + 30, w + 12, 3, renk[3])
    t.kutu(x - 6, ust + 33, w + 12, 1, renk[0])
    panel(t, x - 3, ust + 17, w + 6, 13, renk, 5)
    for q in (x - 3, x + w // 2, x + w + 1):
        t.kutu(q, ust + 5, 2, 12, renk[1])
    for k in range(6):
        t.kutu(x - 8 + k, ust + 5 - k, w + 16 - 2 * k, 1, renk[3 if k > 3 else 2])
    t.kutu(x + w + 3, ust + 12, 6, 6, M[1])
    t.kutu(x + w + 8, ust + 12, 1, 6, M[3])
    for k in range(4, b - 34, 5):                                          # merdiven
        t.kutu(x + w + 4, taban - k, 5, 1, renk[2])
    t.kutu(x + w + 4, ust + 34, 1, b - 34, renk[1])
    t.kutu(x + w + 8, ust + 34, 1, b - 34, renk[1])


def anten(t, x, taban, b, c, c2):
    for k in range(b):
        g = round(4 * (1 - k / b) + 1)
        t.nokta(x - g, taban - k, c)
        t.nokta(x + g, taban - k, c)
        t.nokta(x - g + (k % (2 * g + 1)), taban - k, c)
    for k, u in ((b - 4, 6), (b - 14, 8), (b - 30, 5)):
        t.cizgi(x - u, taban - k, x + u, taban - k, c2)
    for s in (-1, 1):                                                      # gergi telleri
        t.cizgi(x, taban - b + 12, x + s * 34, taban, c)


def kamuflaj(t, x, taban, w, h, r):
    """Direklere gerilmiş, yer yer yırtılmış ağ."""
    dr = [x, x + w // 2, x + w]
    for q in dr:
        t.kutu(q, taban - h, 2, h, G[1])
        t.nokta(q, taban - h, G[3])
    n = gurultu(w + 24, 40, 6, r)
    n2 = gurultu(w + 24, 40, 11, r)
    for xx in range(-10, w + 12):
        f = ((xx % (w // 2)) / (w // 2)) if 0 <= xx < w else 0
        sark = int(9 * 4 * f * (1 - f)) if 0 <= xx < w else int(abs(xx if xx < 0 else xx - w) * 1.6)
        d = 13 + int(9 * n2[0, xx + 10]) + (6 if xx < 0 or xx > w else 0)
        for k in range(d):
            if n[k, xx + 10] > 0.74 or (k > d - 6 and (xx + k) % 3 == 0):
                continue
            c = H[1] if n2[k, xx + 10] < 0.42 else (H[2] if n2[k, xx + 10] < 0.62 else O[2])
            if k < 2:
                c = H[3]
            if (xx + k) % 5 == 0:
                c = H[0]
            t.nokta(x + xx, taban - h + sark + k, c)


def tduvar(t, x, taban, b, r, egik=0.0):
    """T biçimli beton blok."""
    for k in range(b):
        w0 = 20 if k > 6 else 26
        for xx in range(w0):
            v = 0.8 - 0.4 * xx / w0 - (0.15 if k < 8 else 0) + r.uniform(-0.05, 0.05)
            if k > b - 2:
                v = 1
            if xx == w0 - 1:
                v = 0.1
            t.nokta(x + xx + (0 if k > 6 else -3) + egik * k, taban - k, ton(S_[:5], max(0, min(1, v)), x + xx, k))
    for q in (6, 14):
        t.kutu(x + q + egik * (b - 6), taban - b + 5, 2, 2, S_[0])
    akinti(t, x, taban - b + 6, 20, 20, r, 3, [S_[1], P[1]], (6, 20))


# --- Arka plan katmanları ---
def uzak():
    def on(t, r, y1, y2):
        for x, b in ((214, 62), (236, 48), (742, 70)):                     # uzak telsiz direkleri
            for k in range(b):
                t.nokta(x, y1[x] + 8 - k, S_[1])
                if k % 6 == 0 and k < b - 8:
                    t.nokta(x - 1, y1[x] + 8 - k, S_[1])
                    t.nokta(x + 1, y1[x] + 8 - k, S_[1])
            t.cizgi(x - 4, y1[x] + 14 - b, x + 4, y1[x] + 14 - b, S_[1])
        x = 470                                                            # radar kubbesi
        for xx in range(-15, 16):
            for k in range(int(math.sqrt(225 - xx * xx))):
                t.nokta(x + xx, y1[x] - 2 - k, S_[2] if xx > 0 else S_[3])
        t.kutu(x - 11, y1[x] - 3, 22, 16, S_[1])
    return sirtlar(311, on, 66, 110)


def ordugah():
    """Orta uzak: baraka sırası, nöbet kuleleri, telsiz direği, seyrek çam ve çıplak ağaç."""
    r = random.Random(323)
    h = 170
    t = Tuval(W, h, True)
    y0 = sirt_cizgisi(W, 118, 8, r, [(1, 0.5), (3, 0.5), (4, 0.4)])
    yog = gurultu(W, 2, 80, r, True)[0]
    xs = list(range(0, W, 9))
    r.shuffle(xs)
    for x in xs:
        if 300 < x < 470 or 690 < x < 800:
            continue
        b = 20 + 40 * yog[x] + r.uniform(-8, 8)
        z = r.random()
        by = int(y0[x]) + 14
        if z < 0.45:
            cam(t, x, by, b * 1.1, [O[0], O[1], O[2]], r, 0.23)
        elif z < 0.6:
            kume(t, x, by - b * 0.5, b * 0.24, b * 0.32, r.choice(([K[1], K[2], K[3]], [A_[0], A_[1], A_[2]])), r)
            t.cizgi(x, by, x, by - b * 0.4, G[1])
        else:
            dal(t, x, by, r.uniform(-0.05, 0.05), b * 0.42, 2, [G[1], G[1], G[2], G[2]], r, [], ince=0.7)
    hk = [H[0], H[1], H[2], H[2], H[3]]
    for x, w, b in ((300, 62, 30), (356, 62, 30), (412, 62, 30), (700, 88, 40)):
        baraka(t, x, int(y0[x + w // 2]) + 12, w, b, hk, r, True, 0.7)
    kule(t, 262, int(y0[262]) + 12, 84, 20, [G[0], G[1], G[1], G[2], G[2]], r)
    kule(t, 836, int(y0[836]) + 12, 92, 22, [G[0], G[1], G[1], G[2], G[2]], r)
    anten(t, 806, int(y0[806]) + 10, 112, G[1], G[1])
    ufuk_dolgu(t, y0, [O[1], O[2]])
    for x in range(0, W):                                                  # uzak çevre çiti
        yy = int(y0[x])
        if x % 22 == 0:
            t.kutu(x, yy - 8, 1, 16, G[1])
        t.nokta(x, yy - 7, G[1])
        t.nokta(x, yy - 2, G[1])
    return t


def karargah():
    """Orta: büyük hangar, nöbet kulesi, kamuflaj ağı; aralarında kızıl ve çıplak ağaçlar."""
    r = random.Random(337)
    h = 230
    t = Tuval(W, h, True)
    taban = h - 26
    for x in range(0, W, 9):
        kume(t, x, taban - r.uniform(1, 7), 11, r.uniform(8, 14), [G[0], O[0], O[1], O[2]], r)
    for x, b, k, y in ((30, 146, 7, K), (90, 112, 5, None), (590, 150, 7, None), (650, 124, 5, A_), (962, 156, 7, K)):
        agac(t, x, taban + 4, b, k, r, y[:5] if y else None, 0.7)
    for x, b in ((150, 96), (172, 74), (560, 92), (1000, 88), (905, 70)):
        cam(t, x, taban + 4, b, [O[0], O[1], O[2]], r, 0.22)
    baraka(t, 226, taban + 6, 208, 92, H, r)
    # çatıda çökme: açık kaburgalar
    for xx in range(330, 392):
        f = (xx - 330) / 62
        ust = taban + 6 - 92 * math.sqrt(max(0, 1 - ((xx - 330) / 104) ** 2))
        d = int(24 * math.sin(math.pi * f) + 4 * math.sin(xx * 0.8))
        for k in range(d):
            t.sil(xx, int(ust) + k - 1)
        if (xx - 330) % 12 < 2:
            t.kutu(xx, int(ust) + 1, 1, d, H[1])
    kule(t, 480, taban + 5, 156, 30, [G[0], G[1], G[2], G[3], G[3]], r)
    kamuflaj(t, 716, taban + 5, 130, 52, r)
    for x in (738, 762, 806):
        sandik(t, x, taban + 5, 20, 11, H)
    for x in range(0, W, 7):
        z = r.random()
        pal = [O[0], O[1], O[2], O[3]] if z < 0.8 else ([K[0], K[1], K[2], K[3]] if z < 0.9 else [A_[0], A_[1], A_[2]])
        kume(t, x, taban + r.uniform(7, 14), 10, r.uniform(6, 10), pal, r)
    for x in range(W):
        for y in range(taban + 10, h):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
    return t


def cit():
    """Oyun düzleminin hemen arkası: delik tel örgü, beton bloklar, ışıldak direği, iki iri ağaç, uzun ot."""
    r = random.Random(352)
    h = 250
    t = Tuval(W, h, True)
    taban = h - 10
    agac(t, 60, taban, 184, 10, r, K[:5], 0.72)
    agac(t, 560, taban, 176, 9, r, None, 0)
    orgu(t, 130, 452, taban, 46, r, ((236, 24), (404, 14)))
    orgu(t, 846, 984, taban, 46, r, ((984, 26),), egik=0.10)
    for x, e in ((610, 0.0), (632, 0.0), (654, 0.0), (684, 0.10), (742, 0.0)):
        tduvar(t, x, taban, 52, r, e)
    for k in range(168):                                                   # ışıldak direği
        for j, c in enumerate((M[3], M[2], M[1])):
            t.nokta(800 + j, taban - k, c)
    for s in (-1, 1):
        t.cizgi(801, taban - 164, 801 + s * 15, taban - 168, M[1], 2)
        panel(t, 801 + s * 15 - 6, taban - 178, 12, 9, M[:4])
    paslandir(t, 798, taban - 168, 6, 168, r, 0.55)
    for x, w_, hh, pal in ((24, 62, 22, O[:5]), (200, 60, 16, O[:5]), (330, 74, 22, O[:5]), (480, 64, 22, K[:5]), (596, 50, 18, O[:5]),
                           (712, 54, 20, O[:5]), (780, 44, 14, A_[:4]), (930, 70, 20, O[:5])):
        cali(t, x, taban + 2, w_, hh, pal, r)
    for x in range(0, W, 5):                                               # diz boyu kuru ot
        if r.random() < 0.55:
            ot(t, x, taban + 3, r.uniform(12, 22), [O[1], O[2], O[3], O[4]], r, 3, 4)
    ot_kusagi(t, taban, r, [O[0], O[1], O[1], O[2], O[3]])
    return t


# --- Zemin ve ön plan ---
def zemin_():
    def ust(t, r, yuz):
        kaplama(t, r, yuz, ((60, 250), (420, 560), (700, 930)), S_[1:5], 6, 46)
        for x0, u in ((270, 130), (580, 100), (950, 90)):                  # palet izi
            for i in range(u):
                if i % 5 < 3:
                    t.kutu((x0 + i) % W, yuz[(x0 + i) % W] + 5, 1, 2, T[2])
                if (i + 2) % 5 < 3:
                    t.kutu((x0 + i) % W, yuz[(x0 + i) % W] + 9, 1, 2, T[2])
    return zemin(371, ust)


def on_plan_():
    g = GO
    def torba(t, r, x, y0):
        kumtorba(t, x - 44, int(y0[x]) + 5, 92, 5, r, [g[0], g[1], g[1], g[2]], 7)
    def tel(t, r, x, y0):
        for s in (-1, 1):                                                  # çapraz kazık
            for q in (-34, 30):
                t.cizgi(x + q - s * 9, y0[x] + 6, x + q + s * 9, y0[x] - 24, g[1], 3)
        rulo(t, x - 52, x + 52, int(y0[x]) + 2, 13, [g[0], g[1], g[2]], 7)
    return on_plan(381, ((230, 50, torba), (760, 54, tel)))


# --- Bölge sınırı ---
def gecis():
    """Kontrol noktası: beton bloklar, çökmüş baraka duvarı ve çamlar; dibi kapalı."""
    r = random.Random(391)
    w, h = 420, 226
    t = Tuval(w, h)
    taban = h - 3
    xs = list(range(34, w - 34, 15))
    r.shuffle(xs)
    for x in xs:
        cam(t, x, taban, (96 + 76 * r.random()) * (0.42 + 0.58 * sinir_zarfi(w, x)), [O[0], O[0], O[1]], r, 0.21)
    for x, b, k, y in ((84, 140, 7, K), (330, 158, 8, None), (258, 174, 8, A_)):
        agac(t, x, taban, b, k, r, y[:5] if y else None, 0.72)
    kule(t, 176, taban, 158, 34, [G[0], G[1], G[2], G[3], G[4]], r)
    for i, x in enumerate((110, 132, 154, 212, 234, 256, 280)):
        tduvar(t, x, taban, 58 - (i * 7) % 9, r, 0.08 if i == 6 else 0)
    kumtorba(t, 60, taban, 78, 5, r, None, 5)
    kumtorba(t, 286, taban, 74, 4, r, None, 5)
    sinir_dip(t, r, ([G[0], O[0], O[1], O[2]], [O[0], O[1], O[2], O[3]], K[:4]), taban)
    return t


# --- Süsler ---
def sus_kum(t, r):
    kumtorba(t, 4, t.h, 60, 4, r)
    dip_otu(t, r)


def sus_beton(t, r):
    """Yola devrilmiş beton engel; boyası solmuş."""
    for xx in range(52):
        for k in range(18):
            en = 0 if k < 6 else (k - 6) * 0.7 if k < 11 else 3.5
            if xx < en or xx > 51 - en:
                continue
            v = 0.78 - 0.25 * xx / 52 - (0.22 if k < 6 else 0) + (0.25 if k == 17 else 0) + r.uniform(-0.04, 0.04)
            c = ton(S_[:5], max(0, min(1, v)), xx, k)
            if 11 < k < 16 and ((xx + k) // 7) % 2 and r.random() < 0.7:
                c = A_[1]
            t.nokta(2 + xx, t.h - 1 - k, c)
    dip_otu(t, r)


def sus_tel(t, r):
    for q in (8, 56):
        t.cizgi(q - 6, t.h - 1, q + 6, t.h - 17, G[2], 2)
        t.cizgi(q + 6, t.h - 1, q - 6, t.h - 17, G[1], 2)
    rulo(t, 10, 60, t.h - 1, 8, M[1:4], 6)
    dip_otu(t, r, None, 8)


def sus_cadir(t, r):
    """Yan yatmış ordu çadırı; bir yakası çökük, girişi karanlık."""
    w, h = t.w, t.h
    for x in range(4, w - 4):
        f = (x - 4) / (w - 8)
        b = 44 * min(1, f / 0.2) if f < 0.2 else (44 - 7 * math.sin((f - 0.2) / 0.55 * math.pi) if f < 0.75 else 44 - (f - 0.75) / 0.25 * 34)
        for k in range(int(b)):
            v = 0.66 - 0.2 * f + (0.22 if k > b - 2 else 0) - 0.18 * (1 - k / b)
            if (x - 4) % 23 == 0:
                v -= 0.25
            t.nokta(x, h - 1 - k, ton(H, max(0, min(1, v)), x, k))
    for k in range(32):                                                    # giriş
        g = int((32 - k) * 0.32)
        for x in range(-g, g + 1):
            t.nokta(38 + x, h - 1 - k, GO[1])
        t.nokta(38 - g - 1, h - 1 - k, H[4])
        t.nokta(38 + g + 1, h - 1 - k, H[1])
    t.kutu(70, h - 32, 11, 9, H[1])                                        # yama
    t.cizgi(2, h - 1, 14, h - 30, G[1])
    t.cizgi(w - 2, h - 1, w - 18, h - 22, G[1])
    akinti(t, 20, h - 40, 70, 30, r, 7, [H[1], O[1]])
    dip_otu(t, r)


def sus_kulube(t, r):
    """Kontrol kulübesi ve kırık bariyer kolu."""
    h = t.h
    panel(t, 6, h - 48, 30, 48, H, 6, 0.6)
    t.kutu(3, h - 52, 36, 4, H[1])
    t.kutu(3, h - 52, 36, 1, H[4])
    t.kutu(11, h - 40, 20, 15, GO[1])
    for q in range(9):
        t.nokta(12 + q, h - 39 + q, M[2])
    t.kutu(9, h - 25, 24, 2, H[4])
    paslandir(t, 6, h - 48, 30, 48, r, 0.64)
    t.kutu(44, h - 18, 6, 18, S_[2])
    t.kutu(44, h - 18, 2, 18, S_[3])
    for q in range(40):                                                    # kol: yere düşmüş ucu
        c = K[2] if (q // 6) % 2 else S_[4]
        t.kutu(46 + q, h - 20 + q * 0.42, 1, 3, c)
    dip_otu(t, r)


def sus_uyari(t, r):
    """Eğik üçgen uyarı levhası (yazısız)."""
    h = t.h
    for k in range(h - 8):
        t.kutu(12 + k * 0.05, h - 1 - k, 2, 1, M[2] if k % 9 else P[1])
    for k in range(17):
        g = (17 - k) * 0.6
        for x in range(-int(g), int(g) + 1):
            kenar = abs(x) > g - 2 or k < 2
            t.nokta(13 + x, 19 - k, K[2] if kenar else A_[3])
    t.kutu(13, 9, 1, 5, GO[1])
    t.nokta(13, 16, GO[1])
    dip_otu(t, r)


# --- Kaynak yerleri ---
def ters_kamyon(t, r, i):
    """Takla atmış askeri kamyon: önce tekerlek ve saclar, sonra yalnız şasi kalır."""
    tb = t.h - 1
    # ters dönmüş kasa: ezilen yanı toprağa gömülü, tahta araları ve direkleri görünür
    son = (68, 40, 0)[i]
    for x in range(6, 6 + son):
        alt = max(0, 3 - (x - 6) // 5) + (2 if son == 40 and x > 40 else 0)
        for k in range(alt, 23):
            v = 0.6 - 0.12 * (x - 6) / 68 - 0.012 * (23 - k)
            c = ton(H, v, x, k)
            if k in (5, 11, 17):
                c = H[0]
            elif k in (4, 10, 16):
                c = H[3]
            if x % 17 < 3:
                c = H[4 if x % 17 == 0 else 2] if x % 17 < 2 else H[0]
            t.nokta(x, tb - k, c)
    if i:                                                                  # çıplak kaburgalar
        for q in (6, 23, 40, 57, 72):
            t.kutu(q, tb - 24, 2, 23 - (q % 5), H[1])
            t.nokta(q, tb - 24, H[3])
    # kabin (tavanı ezik) ve kaput
    for x in range(78, 115):
        kap = x > 101
        alt = 1 if x < 84 else 0
        ustk = 24
        if kap:
            alt = 9 + (x - 101) // 5
        for k in range(alt, ustk):
            v = 0.66 - 0.22 * (x - 78) / 36 - 0.01 * (24 - k)
            c = ton(H, v, x, k)
            if x in (78, 101) or k == alt:
                c = H[1]
            if i == 2 and (81 < x < 100 and 2 < k < 21 or kap and k < 19):
                c = GO[1]
            t.nokta(x, tb - k, c)
    t.kutu(83, tb - 12, 15, 9, GO[1])                                      # yan cam boşluğu
    t.kutu(83, tb - 13, 15, 1, H[4])
    if i < 2:
        t.kutu(84, tb - 21, 1, 7, H[0])
        t.kutu(98, tb - 21, 1, 7, H[0])
        t.kutu(94, tb - 17, 3, 1, H[0])
        t.kutu(112, tb - 19, 3, 4, S_[4] if i == 0 else GO[1])             # far
    if i == 0:
        t.cizgi(84, tb - 11, 90, tb - 5, M[3])
        t.cizgi(88, tb - 11, 92, tb - 7, M[2])
    paslandir(t, 6, tb - 24, 110, 24, r, 0.6)
    # şasi, şaft, dingiller (üstte)
    for x in range(4, 112):
        for k, c in enumerate((M[3], M[2], M[1], M[0])):
            t.nokta(x, tb - 29 + k, c if i < 2 or x % 13 > 1 else P[1])
    paslandir(t, 4, tb - 29, 108, 4, r, 0.5)
    t.cizgi(20, tb - 31, 88, tb - 31, M[1], 2)
    if i < 2:
        panel(t, 48, tb - 36, 18, 7, M[:5])                                # yakıt deposu / parlak sac
    for k, cx in enumerate((18, 38, 95)):
        var = i == 0 or (i == 1 and k == 1)
        t.kutu(cx - 2, tb - 36, 4, 8, M[1])
        if var:
            tekerlek(t, cx, tb - 37, 8)
        else:
            t.kutu(cx - 3, tb - 38, 6, 5, P[2])
            t.kutu(cx - 3, tb - 38, 6, 1, P[4])
    if i == 0:                                                             # sökülmüş parlak levha
        t.cizgi(112, tb, 118, tb - 17, M[4], 3)
        t.cizgi(112, tb, 118, tb - 17, M[5], 1)
    if i == 1:
        for q in range(16):
            t.kutu(52 + q, tb - 3 - (q % 7 > 3), 1, 4, M[3 if q % 3 else 1])
    dip_otu(t, r, None, 5, (5, 11))


def kirpi(t, cx, tb, b, c):
    """Çelik tank engeli: çaprazlanmış üç profil."""
    for dx, k in ((-1, 0), (1, 1)):
        for q in range(b):
            f = q / b
            x = cx + dx * (f - 0.5) * b * 1.05
            t.kutu(x - 2, tb - q, 5, 1, c[2])
            t.nokta(x - 2, tb - q, c[4])
            t.nokta(x - 1, tb - q, c[3])
            t.nokta(x + 2, tb - q, c[0])
    for q in range(int(b * 0.9)):
        t.kutu(cx - b * 0.45 + q, tb - b * 0.52 - q * 0.12, 1, 4, c[3])
        t.nokta(cx - b * 0.45 + q, tb - b * 0.52 - q * 0.12, c[5])
        t.nokta(cx - b * 0.45 + q, tb - b * 0.52 - q * 0.12 + 3, c[1])


def tank_engeli(t, r, i):
    tb = t.h - 1
    yer = ((18, 28), (47, 32), (74, 26))
    for k, (x, b) in enumerate(yer):
        if i == 0 or (i == 1 and k == 1):
            kirpi(t, x, tb, b, M)
        else:                                                              # testereyle kesilmiş ayaklar
            for s in (-1, 1):
                for q in range(9):
                    t.kutu(x + s * (11 - q * 0.9) - 2, tb - q, 5, 1, P[2] if q < 8 else M[4])
                    t.nokta(x + s * (11 - q * 0.9) - 2, tb - q, P[3])
    paslandir(t, 0, 0, t.w, t.h, r, 0.7)
    if i:
        for q in range(8):
            t.nokta(r.randint(8, t.w - 8), tb - r.randint(0, 1), M[4])
    dip_otu(t, r)


def mevzi(t, r, i):
    """Kum torbalı makineli mevzisi: önünde açık fişek kasaları."""
    tb = t.h - 1
    if i < 2:
        kumtorba(t, 6, tb + 1, 74, 6, r, None, 3)
    else:
        kumtorba(t, 6, tb + 1, 74, 3, r, None, 6)
        kumtorba(t, 12, tb - 11, 26, 2, r, None, 3)
    if i == 0:                                                             # üçayaklı makineli
        t.cizgi(38, tb - 24, 34, tb - 31, M[1], 2)
        t.cizgi(44, tb - 24, 42, tb - 31, M[1], 2)
        t.kutu(30, tb - 34, 18, 4, M[2])
        t.kutu(30, tb - 34, 18, 1, M[4])
        t.kutu(48, tb - 33, 19, 2, M[1])
        t.kutu(26, tb - 33, 5, 5, G[2])
        for q in range(9):                                                 # fişek şeridi
            t.kutu(38 + (q % 3), tb - 30 + q, 3, 1, L[2 if q % 2 else 1])
    fisek = (L[0], L[1], L[3])
    if i == 0:
        sandik(t, 46, tb + 1, 24, 10, H, fisek)
        sandik(t, 20, tb + 1, 22, 10, H, None, L[2])
    elif i == 1:
        sandik(t, 46, tb + 1, 24, 10, H, fisek)
    else:
        sandik(t, 46, tb + 1, 24, 10, H, False)
    for _ in range((14, 9, 5)[i]):                                         # boş kovanlar
        t.kutu(r.randint(8, 80), tb, 2, 1, L[1])
    dip_otu(t, r, None, 9)


def cephanelik(t, r, i):
    """Kamuflaj ağı altında istif: kasalar azaldıkça altındaki palet ortaya çıkar."""
    tb = t.h - 1
    for q in (10, 88):
        t.kutu(q, tb - 46, 2, 46, G[2])
        t.kutu(q + 1, tb - 46, 1, 46, G[0])
    t.kutu(18, tb - 3, 64, 2, G[3])                                        # palet
    t.kutu(18, tb - 1, 64, 1, G[1])
    for q in (20, 48, 76):
        t.kutu(q, tb - 1, 5, 2, G[2])
    fisek = (L[0], L[1], L[3])
    kasalar = [(20, 0), (43, 0), (62, 0), (26, 1), (52, 1), (36, 2)][:[6, 3, 0][i]]
    for q, (x, s) in enumerate(kasalar):
        ust = q == len(kasalar) - 1
        sandik(t, x, tb - 3 - s * 10, 22 if x != 62 else 18, 10, H, fisek if ust and i == 0 else None, L[2])
    if i == 1:
        sandik(t, 30, tb - 13, 22, 9, H, fisek)
    if i == 2:
        sandik(t, 24, tb - 3, 20, 9, [H[0], H[0], H[1], H[2], H[3]], False)
    q = random.Random(77)
    kamuflaj(t, 10, tb, 80, 50, q)
    for _ in range((12, 8, 4)[i]):
        t.kutu(r.randint(12, 86), tb, 2, 1, L[1])
    dip_otu(t, r, None, 8)


def bidon(t, x, taban, renk):
    """Yakıt bidonu (12x15): kulp, çapraz kabartma."""
    panel(t, x, taban - 13, 11, 13, renk, 0, 0.7)
    t.cizgi(x + 2, taban - 11, x + 8, taban - 3, renk[1])
    t.cizgi(x + 8, taban - 11, x + 2, taban - 3, renk[1])
    t.kutu(x + 2, taban - 15, 5, 1, renk[-1])
    t.kutu(x + 2, taban - 14, 1, 1, renk[1])
    t.kutu(x + 6, taban - 14, 1, 1, renk[1])
    t.kutu(x + 8, taban - 15, 3, 2, L[2])


YB = [P[1], P[2], P[3], P[4], A_[3]]                                        # yakıt bidonunun pas turuncusu


def bidon_rafi(t, r, i):
    """İki katlı çelik raf, dizili yakıt bidonları."""
    tb = t.h - 1
    for x in (5, 36, 67):
        t.kutu(x, tb - 40, 3, 41, M[2])
        t.kutu(x, tb - 40, 1, 41, M[3])
    for y in (2, 21, 40):
        t.kutu(4, tb - y, 67, 2, M[2] if y < 40 else M[3])
        t.kutu(4, tb - y + 1, 67, 1, M[0])
    if i == 2:
        t.cizgi(8, tb - 21, 35, tb - 5, M[2], 2)                           # çöken raf gözü
    dolu = [[(9, 0), (22, 0), (41, 0), (54, 0), (9, 1), (22, 1), (41, 1), (54, 1)], [(22, 0), (41, 0), (54, 1)], []][i]
    for x, s in dolu:
        bidon(t, x, tb - 2 - s * 19, YB)
    if i == 2:                                                             # yerde kapağı açık boş bidon
        panel(t, 44, tb - 9, 15, 10, [P[0], P[0], P[1], P[2]], 0, 0.6)
    paslandir(t, 4, tb - 40, 68, 41, r, 0.74)
    dip_otu(t, r, None, 7)


def yakit_romorku(t, r, i):
    """İki dingilli yakıt römorku: hortum ve bidonlar tükenir, sonunda kapağı açık kuru tank kalır."""
    tb = t.h - 1
    renk = H if i < 2 else [H[0], H[1], H[1], H[2], H[3]]
    silindir(t, 12, tb - 34, 76, 25, renk, True)
    for q in (0, 1, 2):                                                    # bombeli uçlar
        t.kutu(11 - q, tb - 31 + q * 2, 1, 19 - q * 4, renk[2])
        t.kutu(88 + q, tb - 31 + q * 2, 1, 19 - q * 4, renk[0])
    for q in (30, 50, 70):
        t.kutu(q, tb - 34, 1, 25, renk[1])
    t.kutu(44, tb - 38, 12, 4, M[2])                                       # dolum kapağı
    t.kutu(44, tb - 38, 12, 1, M[4])
    if i < 2:
        for q in range(76):                                                # turuncu yakıt şeridi
            if q % 19 > 1:
                t.kutu(12 + q, tb - 23, 1, 4, YB[3 if q < 40 else 2])
        t.nokta(12, tb - 22, YB[4])
    if i == 2:
        t.kutu(20, tb - 26, 13, 11, GO[1])                                 # sökülmüş vana kapağı
        t.kutu(20, tb - 26, 13, 1, renk[4])
        t.cizgi(56, tb - 38, 62, tb - 46, M[3], 2)
    paslandir(t, 9, tb - 34, 84, 26, r, 0.62 if i < 2 else 0.5)
    t.kutu(8, tb - 10, 84, 3, M[1])
    t.kutu(8, tb - 10, 84, 1, M[3])
    for cx in (28, 46):
        tekerlek(t, cx, tb - 6, 6, True, i < 2 or cx == 28)
    t.cizgi(92, tb - 9, 104, tb - 3, M[2], 2)
    t.kutu(84, tb - 8, 2, 9, M[1])
    if i == 0:                                                             # hortum ve bidonlar
        onceki = (74, tb - 14)
        for k in range(1, 13):
            f = k / 12
            yeni = (74 - 8 * math.sin(f * 3), tb - 14 + 13 * f)
            t.cizgi(*onceki, *yeni, GO[1], 2)
            onceki = yeni
        bidon(t, 56, tb + 1, YB)
        bidon(t, 69, tb + 1, YB)
    elif i == 1:
        bidon(t, 60, tb + 1, YB)
    dip_otu(t, r, None, 7)


URET = {
    'uzak': uzak, 'ordugah': ordugah, 'karargah': karargah, 'cit': cit, 'gecis': gecis,
    'zemin': zemin_, 'zemin_ot': lambda: zemin_ot(372, [O[1], O[2], O[2], O[3], O[4]], [O[2], O[3], A_[1]], 0.95), 'on_plan': on_plan_,
    'sus_kum': lambda: tek(68, 24, sus_kum, 31), 'sus_beton': lambda: tek(56, 20, sus_beton, 32), 'sus_tel': lambda: tek(70, 20, sus_tel, 33),
    'sus_cadir': lambda: tek(104, 48, sus_cadir, 34), 'sus_kulube': lambda: tek(90, 56, sus_kulube, 35), 'sus_uyari': lambda: tek(28, 40, sus_uyari, 36),
    'kaynak_metal_a': lambda: uc_kare(122, 50, ters_kamyon, 311), 'kaynak_metal_b': lambda: uc_kare(92, 36, tank_engeli, 312),
    'kaynak_mermi_a': lambda: uc_kare(88, 38, mevzi, 313), 'kaynak_mermi_b': lambda: uc_kare(102, 56, cephanelik, 314),
    'kaynak_yakit_a': lambda: uc_kare(74, 44, bidon_rafi, 315), 'kaynak_yakit_b': lambda: uc_kare(108, 50, yakit_romorku, 316),
}

if __name__ == '__main__':
    calistir('askeri', URET)
