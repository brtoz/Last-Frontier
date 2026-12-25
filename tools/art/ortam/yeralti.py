#!/usr/bin/env python3
"""Yer Altı Tesisi'nin özgün çizimleri: gökyüzü yerine derinlikli beton salon, borular, makineler; acil durum lambaları.
Kullanım: python3 tools/art/ortam/yeralti.py [ad ...]     (adsız: hepsi)"""
import math
import random

from ortam_cizim import BAYER, W, Tuval, calistir, cam, gurultu, kume, ot, rgb, tas, tek, uc_kare
from yapi import (A_, ALARM, G, GO, K, KM, L_, M, O, P, S_, T, beton, boru, cicek_kablo, el_arabasi, isik, kablo, kutu3, masa,
                  moloz, varil)

# Bölgenin tek ek dizisi: nemli beton, metal ailesine yakın (koyudan açığa).
B = [rgb(c) for c in ('#1f1e1c', '#2f2e2a', '#44443e', '#5d5d54', '#7a796b', '#9b9888')]
UST = 300                                                                  # tavan dahil bütün ekranı kapatan katman boyu


def lamba(t, x, y, kirmizi=False, r=26, koni=0):
    """Kafesli tavan lambası ve ışığı."""
    a = ALARM if kirmizi else L_
    if koni:
        isik(t, x, y + 4, r, 0, B[5] if not kirmizi else ALARM[1], 0.8, True, koni)
    isik(t, x, y + 2, r, r * 0.8, a[0] if not kirmizi else ALARM[0], 0.42 if kirmizi else 0.32)
    if kirmizi:
        isik(t, x, y + 2, r * 0.45, r * 0.4, ALARM[1], 0.6)
    t.kutu(x - 4, y - 2, 8, 2, M[1])
    t.kutu(x - 3, y, 6, 3, a[3])
    t.kutu(x - 2, y + 3, 4, 1, a[2])


# --- Derinlik katmanları ---
def salon():
    """En uzak: pusun içinde yinelenen kemerli dev salon; dibinde tünel ağızları."""
    r = random.Random(701)
    t = Tuval(W, UST, True)
    for x in range(W):                                                     # yukarı koyu, aşağı sisli açık
        for y in range(UST):
            v = 0.9 + 3.3 * (y / UST) ** 1.2 + (BAYER[y % 4, x % 4] - 0.5)
            t.nokta(x, y, B[max(1, min(4, int(v)))])
    for i in range(8):
        cx = i * 128 + 64
        # kemer: iki ayak arasında yarım elips; iç kenar açık, dış koyu
        for x in range(-64, 64):
            e = 1 - (x / 52) ** 2
            tepe = 96 - 46 * math.sqrt(e) if e > 0 else UST
            for y in range(UST):
                if y < tepe - 5:
                    if y > 34:
                        t.nokta(cx + x, y, B[1] if (y - 34) / 60 < BAYER[y % 4, (cx + x) % 4] else B[2])
                elif y < tepe and e > 0:
                    t.nokta(cx + x, y, B[3])
        for x in range(-64, -52):
            t.kutu(cx + x, 90, 1, UST - 90, B[2] if x > -62 else B[3])
        for x in range(52, 64):
            t.kutu(cx + x, 90, 1, UST - 90, B[2] if x < 60 else B[1])
        for y in range(110, UST, 34):
            t.kutu(cx - 64, y, 12, 1, B[1])
            t.kutu(cx + 52, y, 12, 1, B[1])
        # arka duvarda tünel ağzı ya da ızgaralı pencere
        if i % 2 == 0:
            for y in range(-46, 47):
                for x in range(-28, 29):
                    d = math.hypot(x / 28, y / 46)
                    if d < 1 and y < 40:
                        t.nokta(cx + x, 236 + y, B[1] if d < 0.84 else B[2])
            isik(t, cx, 214, 16, 20, A_[0], 0.5)
            t.kutu(cx - 2, 206, 4, 2, L_[2])
        else:
            for k in range(3):
                t.kutu(cx - 30 + k * 21, 178, 15, 26, B[2])
                t.kutu(cx - 30 + k * 21, 178, 15, 2, B[4])
                t.kutu(cx - 30 + k * 21, 190, 15, 1, B[4])
    return t


def borular():
    """Orta uzak: kalın borular, yürüme yolu, tanklar; arada salon görünür."""
    r = random.Random(702)
    t = Tuval(W, UST, True)
    for x in (60, 330, 560, 850):                                          # taşıyıcı ayaklar
        kutu3(t, x, 0, 14, UST, B, 2)
        for y in range(20, UST, 26):
            t.kutu(x + 2, y, 10, 1, B[1])
        t.kutu(x - 5, 96, 24, 6, B[3])
        t.kutu(x - 5, 101, 24, 1, B[1])
    boru(t, 0, W, 74, 20, B[1:5], 128, r)
    boru(t, 0, W, 104, 9, [P[0], P[1], P[2], P[2]], 86, r)
    boru(t, 0, W, 48, 7, B[1:5], 64, r)
    # tanklar
    for cx, g, y0, ton in ((190, 74, 196, B), (246, 52, 214, B), (700, 92, 186, [P[0], P[0], P[1], P[2], P[3], P[3]]), (930, 60, 206, B)):
        for x in range(-g // 2, g // 2):
            f = (x + g / 2) / g
            yy = y0 + 10 * (1 - math.sqrt(max(0, 1 - (2 * f - 1) ** 2)))
            k = 4 if 0.1 < f < 0.22 else (3 if f < 0.45 else (2 if f < 0.85 else 1))
            for y in range(int(yy), UST):
                q = k - 1 if (y - y0) % 30 == 0 and y > y0 + 8 else k
                t.nokta(cx + x, y, ton[q])
        boru(t, 113, y0 + 4, cx - 5, 9, B[1:5], 40, r, True)
    # yürüme yolu ve korkuluğu
    y = 226
    for x in range(W):
        t.nokta(x, y, B[4])
        t.kutu(x, y + 1, 1, 3, B[1] if x % 6 < 4 else B[2])
        if (x // 170) % 5 != 3:
            t.nokta(x, y - 22, B[3])
            t.nokta(x, y - 11, B[2])
            if x % 24 == 0:
                t.kutu(x, y - 22, 1, 22, B[3])
    for x in range(20, W, 96):
        t.cizgi(x, y + 3, x + 10, y + 26, B[1], 2)
        t.kutu(x + 9, y + 3, 3, UST - y, B[1])
    for x in (130, 450, 640, 790, 985):
        kablo(t, x, 0, x, 118, 0, B[1])
        if x != 450:                                                       # lambanın altında, arkadaki duvara düşen sıcak ışık
            isik(t, x, 123, 58, 0, A_[2], 0.62, False, 130)
        lamba(t, x, 118, x == 450, 40, 112)
    return t


def makine():
    """Orta: jeneratör gövdeleri, pervaneli havalandırma, gözlem odası, elektrik panoları; aralıklı."""
    r = random.Random(703)
    h = 230
    t = Tuval(W, h, True)
    tb = h - 16
    # Alçak beton duvar her yerde sürer; altına gölge iner
    for x in range(W):
        u = 34 + (10 if 380 < x < 640 else 0)
        for y in range(tb - u, h):
            d = y - (tb - u)
            t.nokta(x, y, B[4] if d == 0 else (B[2] if d < 3 or (d > 5 and x % 46 and d < u - 8) else B[1]))
    # 1) büyük pervane
    cx, cy = 118, tb - 84
    kutu3(t, cx - 58, cy - 58, 116, 128, B, 2)
    for y in range(-52, 53):
        for x in range(-52, 53):
            d = math.hypot(x, y)
            if d < 51:
                a = (math.atan2(y, x) + d * 0.012) / (math.tau / 5) % 1
                c = B[1] if d > 47 else (GO[0] if a > 0.52 else (B[3] if a < 0.10 else B[2]))
                if d < 11:
                    c = B[4] if d < 4 else B[3]
                t.nokta(cx + x, cy + y, c)
    for k in (-34, -17, 17, 34):
        t.kutu(cx + k, cy - 48, 1, 96, B[1])
    # 2) gözlem odası: ışıklı uzun pencere
    x0, y0 = 392, tb - 128
    beton(t, x0, y0, 236, 100, B, 2, r, (39, 25), 0.5)
    t.kutu(x0 - 5, y0 - 5, 246, 6, B[4])
    t.kutu(x0 - 5, y0, 246, 3, B[1])
    for k in range(4):
        px = x0 + 16 + k * 53
        t.kutu(px - 2, y0 + 20, 48, 38, B[1])
        for y in range(34):
            for x in range(44):
                yan = k in (1, 2)
                if yan:
                    c = L_[1] if y < 14 + 10 * BAYER[y % 4, x % 4] else L_[0]
                else:
                    c = B[1] if (x + y) % 23 > 3 else B[3]
                t.nokta(px + x, y0 + 22 + y, c)
        if k in (1, 2):                                                    # içeride dolap ve sandalye gölgesi
            t.kutu(px + 5, y0 + 34, 11, 22, GO[2])
            t.kutu(px + 24, y0 + 44, 16, 12, GO[2])
            t.kutu(px + 29, y0 + 38, 7, 6, GO[2])
        t.kutu(px + 21, y0 + 22, 2, 34, B[1])
    # odaya çıkan merdiven
    for i in range(16):
        t.kutu(634 + i * 4, tb - 100 + i * 6, 6, 2, B[4])
        t.kutu(634 + i * 4, tb - 98 + i * 6, 2, 5, B[1])
    t.cizgi(636, tb - 122, 700, tb - 26, B[3])
    # 3) jeneratör dizisi
    for q, x in enumerate((742, 838)):
        kutu3(t, x, tb - 62, 82, 62, [P[0], P[0], P[1], P[2], P[3]] if q else B, 2)
        for k in range(6):
            t.kutu(x + 9 + k * 8, tb - 50, 4, 26, GO[1])
        t.kutu(x + 60, tb - 50, 14, 16, B[1])
        t.kutu(x + 63, tb - 47, 3, 3, ALARM[2] if q else L_[2])
        t.kutu(x + 69, tb - 47, 3, 3, B[4])
        boru(t, tb - 148, tb - 62, x + 20, 12, B[1:5], 34, r, True)
        t.kutu(x - 4, tb - 8, 90, 8, B[1])
    # 4) elektrik panoları
    for k in range(3):
        x = 264 + k * 27
        kutu3(t, x, tb - 82, 25, 82, B, 3)
        t.kutu(x + 5, tb - 72, 14, 9, B[1])
        for j in range(4):
            t.kutu(x + 5 + j * 4, tb - 57, 2, 2, (L_[2], B[1], ALARM[2], B[1])[(j + k) % 4])
        t.kutu(x + 5, tb - 48, 14, 1, B[1])
        t.kutu(x + 5, tb - 44, 14, 1, B[1])
    for x in (278, 300, 318):
        kablo(t, x, tb - 82, x + r.randint(-50, 40), 0, -6, B[1], 2)
    for k in (1, 2):                                                       # pencereden düşen ışık
        isik(t, x0 + 38 + k * 53, y0 + 60, 30, 0, A_[1], 0.45, True, 44)
    for x in range(0, W, 5):                                               # dipte toz ve moloz
        if r.random() < 0.55:
            tas(t, x, tb + 2, r.randint(4, 11), r.randint(2, 5), r, B)
    return t


def kolon():
    """Yakın: tavana çıkan kalın kolonlar, aralarında kablo tavası, uyarı lambası ve su yolu borusu."""
    r = random.Random(704)
    t = Tuval(W, UST, True)
    tb = UST - 8
    boru(t, 0, W, tb - 24, 12, B[1:5], 148, r)
    for x in range(26, W, 74):
        t.kutu(x, tb - 13, 5, 14, B[1])
        t.kutu(x, tb - 13, 1, 14, B[3])
    for x0, g, uyari in ((150, 52, True), (640, 58, False)):
        beton(t, x0, 0, g, UST, B, 3, r, (g, 44), 0.65)
        t.kutu(x0 + g - 9, 0, 9, UST, B[2])
        for yy in range(UST):                                              # sağ yüz gölgesi
            if yy % 44 == 0:
                t.kutu(x0 + g - 9, yy, 9, 1, B[1])
        beton(t, x0 - 7, tb - 40, g + 14, 50, B, 3, r, None, 0.5)
        for x in range(x0 - 7, x0 + g + 7):                                # aşınmış uyarı şeridi
            for y in range(tb - 38, tb - 28):
                if r.random() < 0.86:
                    t.nokta(x, y, A_[2] if (x + y) // 7 % 2 else GO[1])
        # kırık köşe ve filiz demiri
        for y in range(116, 150):
            for x in range(int(11 * math.sin((y - 116) / 34 * math.pi) * r.uniform(0.7, 1))):
                t.nokta(x0 + x, y, B[1])
        for k in (3, 7):
            t.cizgi(x0 + k, 114, x0 + k - 1, 152, P[1])
        kutu3(t, x0 + 16, tb - 96, 18, 24, M, 1)                           # sigorta kutusu
        t.cizgi(x0 + 25, 0, x0 + 25, tb - 96, B[1], 2)
        lamba(t, x0 + 25, 146, True, 34)
    # duvara dayalı kapı çerçevesi ve ızgara
    x0 = 404
    kutu3(t, x0 - 7, tb - 104, 66, 106, B, 2)
    t.kutu(x0, tb - 96, 52, 98, GO[0])
    for k in range(5):
        t.kutu(x0 + 4 + k * 11, tb - 96, 2, 98, B[1])
    isik(t, x0 + 26, tb - 20, 26, 44, B[2], 0.6)
    lamba(t, x0 + 26, tb - 114, False, 22)
    # kopuk kablo tavası
    for a, b in ((214, 392), (712, 1000)):
        for x in range(a, b):
            y = 58 + (0 if x < b - 50 else (x - b + 50) ** 1.5 * 0.10)
            t.nokta(x, y, B[4])
            t.kutu(x, y + 1, 1, 4, B[1] if x % 5 else B[3])
        for x in range(a + 20, b - 40, 60):
            t.cizgi(x, 0, x, 58, B[2])
        for _ in range(3):
            q = r.randint(a + 10, b - 30)
            kablo(t, q, 62, q + r.randint(26, 60), 62, r.randint(10, 34), GO[0])
        cicek_kablo(t, b - 14, 70, r.randint(40, 66), r, GO[0])
    for x in (0, 260, 330, 520, 760, 840, 930):
        moloz(t, x, tb + 2, r.randint(34, 70), r.randint(8, 17), r, B, r.random() < 0.6)
    for x in range(W):
        for y in range(tb + 1, UST):
            t.nokta(x, y, B[1])
    return t


def tavan():
    """Tavan kirişleri, kanal ve sarkan kablolar (ekranın tepesine bağlı)."""
    r = random.Random(705)
    h = 88
    t = Tuval(W, h, True)
    for x in range(W):
        for y in range(16):
            t.nokta(x, y, B[1] if y < 12 else (B[2] if y < 14 else B[0]))
    for x0 in range(0, W, 128):
        kutu3(t, x0, 0, 26, 27, B, 1)
        t.kutu(x0, 25, 26, 2, B[0])
    # havalandırma kanalı
    for a, b in ((44, 402), (560, 890)):
        for x in range(a, b):
            for y in range(20):
                k = 3 if y == 0 else (2 if y < 13 else 1)
                if (x - a) % 46 < 2:
                    k = 3 if (x - a) % 46 == 0 else 1
                t.nokta(x, 18 + y, B[k])
        for x in range(a + 20, b, 92):
            t.kutu(x, 23, 14, 8, B[0])
            for q in range(3):
                t.kutu(x, 24 + q * 3, 14, 1, B[2])
    for x, u in ((422, 46), (446, 30), (520, 58), (912, 50), (20, 34)):
        cicek_kablo(t, x, 14, u, r, B[0])
    for a, b, s in ((404, 470, 24), (470, 556, 34), (890, 1000, 30)):
        kablo(t, a, 14, b, 14, s, B[0])
        kablo(t, a + 6, 14, b - 12, 14, s - 9, B[0])
    return t


# --- Zemin ve ön plan ---
def zemin():
    """Beton döşeme: derz, aşınmış şerit, yağ izi; altında çakıl ve toprak."""
    r = random.Random(706)
    h = 120
    t = Tuval(W, h, True)
    ust = gurultu(W, 2, 44, r, True)[0]
    n1, n2 = gurultu(W, h, 24, r, True), gurultu(W, h, 6, r, True)
    dip = [T[2], T[1], T[1], T[0], T[0], T[0]]
    for x in range(W):
        y0 = 2 if ust[x] > 0.34 else 3
        alt = 24 + 5 * (ust[x] - 0.5) + (2 if n2[4, x] > 0.6 else 0)       # döşemenin kırık alt kenarı
        for y in range(y0, h):
            d = y - y0
            if d < 2:
                k = B[4] if ust[x] > 0.42 else B[3]
            elif y < alt:
                v = 3.0 - d / 13 + (n1[y, x] - 0.5) * 1.5 + (BAYER[y % 4, x % 4] - 0.5) * 0.7
                k = B[max(1, min(3, int(v)))]
            elif y < alt + 2:
                k = B[0]
            else:
                v = (y - alt) / 22 + (n1[y, x] - 0.5) * 1.8 + (BAYER[y % 4, x % 4] - 0.5) * 0.6
                k = dip[max(0, min(5, int(v)))]
            t.nokta(x, y, k)
    for x in range(0, W, 64):                                              # derz
        for y in range(3, 25):
            t.nokta(x + (1 if y > 14 else 0), y, B[1])
            t.nokta(x + 1 + (1 if y > 14 else 0), y, B[3] if y < 10 else B[2])
    for a, b in ((70, 250), (420, 590), (830, 960)):                       # aşınmış sarı şerit
        for x in range(a, b):
            for y in (9, 10):
                if n2[y, x] > 0.42:
                    t.nokta(x, y, A_[1] if n2[y, x] < 0.7 else A_[2])
    for cx, w_ in ((300, 44), (720, 60)):                                  # su birikintisi
        for x in range(-w_ // 2, w_ // 2):
            g = 1 - (2 * x / w_) ** 2
            for y in range(int(4 * g) + 1):
                t.nokta(cx + x, 6 + y, B[4] if y == 0 and x % 7 < 4 else B[1])
    for _ in range(26):                                                    # çatlak
        x, y = r.randrange(W), r.randint(4, 14)
        for i in range(r.randint(6, 20)):
            x += 1
            y += r.choice((-1, 0, 0, 1))
            t.nokta(x, max(4, min(22, y)), B[1])
    for _ in range(120):                                                   # çakıl ve gömülü moloz
        x, y, w_ = r.randrange(W), int(28 + abs(r.gauss(0, 18))), r.randint(2, 6)
        t.kutu(x, y, w_, max(1, w_ // 2), B[2] if y < 46 else B[1])
        t.kutu(x, y + max(1, w_ // 2), w_, 1, T[0])
    boru(t, 0, W, 50, 7, [B[0], B[0], B[1], B[1], B[2]], 120, r)           # gömülü hat
    return t


def zemin_ot():
    """Ayak önündeki kırıntı: beton parçası, kâğıt, tek tük yosun."""
    r = random.Random(707)
    t = Tuval(W, 16, True)
    for _ in range(64):
        x, w_ = r.randrange(W), r.randint(2, 6)
        hh = max(1, w_ // 2)
        t.kutu(x, 12 - hh, w_, hh, B[2])
        t.kutu(x, 12 - hh, w_ - 1, 1, B[4])
    for _ in range(9):
        x = r.randrange(W)
        t.kutu(x, 11, 4, 1, S_[4])
    for _ in range(16):
        x = r.randrange(W)
        kume(t, x, 11, r.uniform(3, 7), 1.5, O[1:4], r)
        ot(t, x, 11, 5, O[1:4], r, 3, 3)
    return t


def on_plan():
    """Koyu ön plan: kırık döşeme, yatan boru ve filiz demirleri."""
    r = random.Random(708)
    h = 128
    t = Tuval(W, h, True)
    n = gurultu(W, 2, 34, r, True)[0]
    y0 = [97 + 9 * n[x] for x in range(W)]
    for x0, u in ((210, 78), (760, 66)):
        for i in range(-u, u):
            y0[(x0 + i) % W] -= 25 * (1 - (abs(i) / u) ** 1.8)
    for x in range(W):
        yb = round(y0[x] / 3) * 3
        for y in range(int(yb), h):
            t.nokta(x, y, GO[1] if y - yb < 2 + 5 * BAYER[y % 4, x % 4] else GO[0])
    for x0, u in ((210, 78), (760, 66)):
        for _ in range(15):
            px = x0 + r.uniform(-u, u) * 0.85
            b, e, kal = r.randint(14, 30), r.uniform(-0.5, 0.5), r.randint(4, 8)
            for i in range(b):
                for j in range(kal):
                    t.nokta(px + i, y0[int(px) % W] + 3 - j + e * (i - b / 2), GO[2] if j == kal - 1 else (GO[1] if j > 1 else GO[0]))
        for _ in range(6):
            px, a = x0 + r.uniform(-0.6, 0.6) * u, r.uniform(-0.6, 0.6)
            py = y0[int(px) % W] + 2
            for i in range(r.randint(16, 32)):
                a += 0.035 * (1 if a > 0 else -1)
                px += math.sin(a)
                py -= math.cos(a)
                t.nokta(px, py, GO[1])
                t.nokta(px + 1, py, GO[0])
    boru(t, 470, 590, 88, 15, [GO[0], GO[0], GO[0], GO[1], GO[2]], 58)
    for y in range(13):
        for x in range(5):
            if math.hypot((x - 2) / 2.6, (y - 6.5) / 6.6) < 1:
                t.nokta(588 + x, 89 + y, GO[2] if x < 2 else GO[0])
    return t


# --- Sınır ve giriş ---
def gecis():
    """Çöken tünelin ucu: yerden tavana kaya ve kiriş yığını."""
    r = random.Random(709)
    w, h = 420, 226
    t = Tuval(w, h)
    n = gurultu(w, h, 26, r)
    for x in range(w):
        f = max(0.0, 1 - (abs(x - w / 2) / (w / 2 - 8)) ** 2.6)
        for y in range(int(h - (h - 8) * f ** 0.6), h - 3):
            t.nokta(x, y, B[1 + int(n[y, x] * 2.4)])
    for _ in range(150):
        x = r.uniform(20, w - 20)
        f = max(0.0, 1 - (abs(x - w / 2) / (w / 2 - 8)) ** 2.6) ** 0.6
        y = h - 3 - r.random() * (h - 24) * f
        tas(t, x, int(min(h - 3, y + 14)), r.randint(14, 38), r.randint(9, 22), r, B)
    for x, y, u, a in ((90, 60, 150, 0.35), (210, 30, 130, -0.4), (250, 120, 140, 0.18)):
        for i in range(u):
            for j in range(9):
                t.nokta(x + i, y + i * a + j, B[4] if j == 0 else (B[2] if j in (1, 7) else (B[1] if 2 < j < 6 else B[3])))
    return t


def sus_giris(t, r):
    """Tesisin girişi: yamacı tutan istinat duvarı, beton kapı ağzı; sağa (dışarıya) otlu yamaç iner."""
    w, h, tb = t.w, t.h, t.h - 1
    ic = 330                                                               # istinat duvarının sağ ucu
    n = gurultu(w, h, 30, r)

    def yamac(x):
        if x < ic + 8:
            return 0
        f = (x - ic - 8) / (w - ic - 8)
        return h * (0.02 + 0.86 * f ** 1.35) + 6 * math.sin(x * 0.06)
    for x in range(w):
        for y in range(int(max(0, yamac(x))), h):
            v = n[y, x] * 2.6 + (BAYER[y % 4, x % 4] - 0.5) * 0.7
            t.nokta(x, y, T[2 + max(0, min(2, int(v)))])
    for _ in range(46):                                                    # yamaçta kaya
        x = r.randint(ic + 10, w - 20)
        y = yamac(x) + r.random() * (h - yamac(x))
        if y > yamac(x) + 14:
            tas(t, x, int(min(tb, y)), r.randint(8, 22), r.randint(5, 13), r)
    for x in range(ic + 4, w - 4, 3):                                      # yamaç otu ve çalı
        y = yamac(x)
        if y < h - 5:
            ot(t, x, int(y) + 3, r.uniform(6, 13), O[1:5], r, 4, 4)
            if r.random() < 0.20:
                kume(t, x, y + 2, 10, 6, r.choice((O[:5], O[:5], K[:5])), r)
    # duvar
    beton(t, 0, 0, ic, h, B, 3, r, (58, 37), 0.7, False)
    t.kutu(ic - 12, 0, 12, h, B[2])
    t.kutu(ic - 13, 0, 1, h, B[4])
    for y in range(0, h, 37):
        t.kutu(ic - 12, y, 12, 1, B[1])
    kutu3(t, 0, 0, 20, h, B, 3)                                            # duvarın ucundaki payanda
    t.kutu(20, 0, 3, h, B[1])
    for y0 in (52, 120):                                                   # yatay bant
        t.kutu(0, y0, ic - 12, 5, B[4])
        t.kutu(0, y0 + 5, ic - 12, 2, B[1])
    # kapı ağzı: iki yanında payanda, üstünde saçak
    a, b = 176, 292                                                        # ağız: kilitli kapı ortasında durur (x 234)
    for x0 in (a - 34, b):
        beton(t, x0, 132, 34, h - 132, B, 4, r, (30, 34), 0.6)
    beton(t, a - 42, 118, b - a + 84, 18, B, 4, r, (46, 18), 0.4)
    t.kutu(a - 42, 135, b - a + 84, 3, B[1])
    for x in range(a, b):
        for y in range(138, h):
            d = min(x - a, b - x) / 58
            t.nokta(x, y, B[1] if d < 0.18 + 0.2 * BAYER[y % 4, x % 4] else GO[0])
    for k in range(5):                                                     # içerideki kepenk
        t.kutu(a + 6 + k * 25, 138, 2, h - 138, B[1])
    for y in range(146, h, 16):
        t.kutu(a + 2, y, b - a - 4, 1, B[1])
    for x in range(a - 38, b + 38):                                               # uyarı bandı
        for y in range(126, 132):
            if r.random() < 0.88:
                t.nokta(x, y, A_[2] if (x - y) // 7 % 2 else GO[1])
    for x in (a - 17, b + 17):
        t.kutu(x - 5, 144, 10, 3, M[2])
        t.kutu(x - 4, 147, 8, 5, ALARM[2])
        t.kutu(x - 3, 148, 4, 2, ALARM[3])
        isik(t, x, 152, 14, 18, ALARM[1], 0.55)
    boru(t, 0, 128, 214, 14, B[1:5], 44, r)                                # soldaki yüzde boru, ızgara ve basamak demiri
    boru(t, 0, 128, 234, 7, [P[0], P[1], P[2], P[2]], 58, r)
    t.kutu(30, 148, 56, 36, B[1])
    for y in range(150, 182, 4):
        t.kutu(32, y, 52, 2, B[4])
        t.kutu(32, y + 2, 52, 2, GO[0])
    # duvardan sarkan sarmaşık, akan pas
    for x in (8, 70, 212, ic - 24):
        for i in range(r.randint(22, 60)):
            kume(t, x + 4 * math.sin(i * 0.2), i, 5, 3, O[:4], r, 0.6)
    for x in (106, 250):
        for i in range(52):
            t.nokta(x + (i % 9 == 0), 58 + i, P[1])
            t.nokta(x + 1, 58 + i, P[0])


# --- Oyun düzlemi süsleri ---
def sus_oda(t, r):
    """Cam bölmeli laboratuvar odası: tezgâh, şişeler, soluk yeşil ekran."""
    w, tb = t.w, t.h - 1
    beton(t, 0, 0, w, 14, B, 4, r, (40, 14), 0.4)
    t.kutu(0, 13, w, 2, B[1])
    for x in (0, w // 2 - 3, w - 7):
        kutu3(t, x, 14, 7, tb - 13, B, 3)
    for y in range(15, tb):
        for x in range(7, w - 7):
            if w // 2 - 3 <= x < w // 2 + 4:
                continue
            c = B[1] if y < tb - 20 else GO[1]
            if (x + y) % 37 < 3 and y < tb - 24:
                c = B[3]
            t.nokta(x, y, c)
    t.kutu(7, tb - 21, w - 14, 3, M[4])                                    # tezgâh
    t.kutu(7, tb - 18, w - 14, 18, M[1])
    for x in range(12, w - 10, 17):
        t.kutu(x, tb - 16, 13, 13, M[2])
        t.kutu(x + 4, tb - 13, 5, 1, M[4])
    for x, c in ((14, O[4]), (20, A_[3]), (26, S_[5]), (76, O[4]), (83, S_[5]), (104, A_[3])):
        t.kutu(x, tb - 28, 4, 7, c)
        t.kutu(x + 1, tb - 30, 2, 2, M[3])
    kutu3(t, 40, tb - 37, 16, 13, M, 2)                                    # ekran
    t.kutu(42, tb - 35, 12, 9, O[3])
    t.cizgi(43, tb - 30, 53, tb - 33, O[5])
    t.kutu(46, tb - 24, 4, 3, M[1])
    t.kutu(88, tb - 40, 2, 19, M[3])                                       # mikroskop / kol
    t.cizgi(88, tb - 40, 98, tb - 36, M[4], 2)
    for x in (24, w - 34):
        t.kutu(x, 15, 14, 3, M[4])
        t.kutu(x + 1, 18, 12, 1, L_[3])
        isik(t, x + 7, 19, 22, 0, B[3], 0.7, True, 40)


def sus_kulube(t, r):
    """Güvenlik odası: kurşun geçirmez camlı nöbet bölmesi."""
    w, tb = t.w, t.h - 1
    beton(t, 4, 8, w - 8, tb - 7, B, 3, r, (34, 26), 0.6)
    beton(t, 0, 2, w, 8, B, 4, r, None, 0.3)
    t.kutu(0, 9, w, 2, B[1])
    t.kutu(12, 22, 44, 24, M[1])
    for y in range(20):
        for x in range(40):
            t.nokta(14 + x, 24 + y, L_[0] if y < 8 + 9 * BAYER[y % 4, x % 4] else GO[2])
    t.kutu(18, 34, 12, 10, GO[0])
    t.kutu(36, 30, 14, 14, GO[0])
    for x in range(14, 54, 8):
        t.kutu(x, 24, 1, 20, M[1])
    t.kutu(10, 46, 48, 3, M[4])
    kutu3(t, w - 36, 24, 25, tb - 23, M, 1)                                # kapı
    t.kutu(w - 32, 30, 17, 8, GO[0])
    t.kutu(w - 15, tb - 24, 2, 5, M[4])
    for x in range(8, w - 40):
        for y in range(tb - 14, tb - 8):
            if r.random() < 0.85:
                t.nokta(x, y, A_[2] if (x + y) // 6 % 2 else GO[1])
    t.kutu(w - 27, 14, 6, 4, ALARM[2])


def sus_jenerator(t, r):
    """Tesisin ana jeneratörü: silindir gövde, egzoz borusu, kumanda kutusu."""
    w, tb = t.w, t.h - 1
    t.kutu(4, tb - 7, w - 8, 8, B[2])
    t.kutu(4, tb - 7, w - 8, 1, B[4])
    boru(t, 14, w - 36, tb - 40, 33, [P[0], P[1], P[2], P[3]], 22, r)
    for k in range(4):
        t.kutu(22 + k * 16, tb - 28, 9, 12, GO[1])
        for j in range(3):
            t.kutu(22 + k * 16, tb - 26 + j * 4, 9, 1, P[2])
    kutu3(t, w - 40, tb - 48, 30, 42, M, 1)
    t.kutu(w - 35, tb - 43, 20, 9, GO[1])
    t.cizgi(w - 33, tb - 36, w - 27, tb - 41, L_[2])
    for k, c in enumerate((ALARM[2], L_[2], O[4])):
        t.kutu(w - 34 + k * 7, tb - 29, 4, 4, c)
    t.kutu(w - 32, tb - 20, 14, 2, M[4])
    boru(t, 0, tb - 40, 24, 10, [P[0], P[1], P[2], M[3]], 26, r, True)
    kablo(t, w - 14, tb - 34, w - 1, tb, 6, GO[0], 2)


def sus_raf(t, r):
    """Çelik raf: boşalmış kutular."""
    w, tb = t.w, t.h - 1
    for x in (1, w - 4):
        t.kutu(x, 0, 3, tb + 1, M[1])
        t.kutu(x, 0, 1, tb + 1, M[3])
    for y in (4, 22, 40):
        t.kutu(1, y + 14, w - 2, 2, M[2])
        t.kutu(1, y + 14, w - 2, 1, M[4])
        x = 5
        while x < w - 14:
            b = r.randint(8, 14)
            if r.random() < 0.6:
                hh = r.randint(6, 12)
                kutu3(t, x, y + 14 - hh, b, hh, r.choice((G, KM, B[1:5])), 1)
            x += b + 2


def sus_varil(t, r):
    varil(t, 2, t.h - 1, 20, [B[1], B[2], B[3], B[4]], r)
    varil(t, 16, t.h - 1, 20, [P[0], P[1], P[2], P[3]], r, bant=A_[3])
    moloz(t, 38, t.h - 1, 18, 7, r, B, False)


def sus_moloz(t, r):
    moloz(t, t.w / 2, t.h - 1, t.w * 0.95, t.h * 0.8, r, B)


def sus_sedye(t, r):
    """Devrilmiş tekerlekli sedye."""
    tb = t.h - 1
    t.cizgi(5, tb - 14, 50, tb - 17, M[4], 2)
    t.cizgi(5, tb - 12, 50, tb - 15, M[1])
    for x in range(8, 40):
        t.kutu(x, tb - 19 - (x - 8) * 0.07 - (2 if x < 15 else 0), 1, 4, S_[4] if x % 9 else S_[3])
    t.cizgi(12, tb - 12, 40, tb - 3, M[2])
    t.cizgi(40, tb - 13, 12, tb - 3, M[2])
    for x in (11, 41):
        t.kutu(x, tb - 3, 4, 4, GO[1])
        t.nokta(x + 1, tb - 2, M[3])


# --- Kaynak yerleri ---
def boru_demeti(t, r, i):
    """Duvardan sökülen boru ve vana hattı: metal. Boşta yalnız kelepçeler ve kısa kütükler kalır."""
    w, tb = t.w, t.h - 1
    beton(t, 6, 8, w - 12, tb - 7, B, 2, r, (30, 24), 0.7)
    for x in (12, w - 18):
        t.kutu(x, 4, 5, tb - 3, B[1])
        t.kutu(x, 4, 1, tb - 3, B[3])
    MM = [M[1], M[2], M[4], M[5]]
    PP = [P[1], P[2], P[3], P[4]]
    hat = ((13, 11, MM), (28, 8, PP), (40, 9, MM))
    for k, (y, d, c) in enumerate(hat):
        if i == 0 or (i == 1 and k == 2):
            boru(t, 3, w - 3, y, d, c, 26, r)
        elif i == 1 and k == 0:
            boru(t, 3, 30, y, d, c, 26, r)
            t.kutu(30, y + 1, 2, d - 2, GO[0])
        else:
            boru(t, 3, 15, y, d, [B[0], B[1], B[2], B[3]], 0, r)
            boru(t, w - 15, w - 3, y, d, [B[0], B[1], B[2], B[3]], 0, r)
            t.kutu(15, y + 1, 1, d - 2, GO[0])
            t.kutu(w - 16, y + 1, 1, d - 2, GO[0])
    if i < 2:                                                              # vana
        cx, cy = w // 2 + 8, 33 if i == 0 else 44
        for y in range(-8, 9):
            for x in range(-8, 9):
                d = math.hypot(x, y)
                if 5.4 < d < 8 or (d <= 5.4 and (abs(x) < 1.2 or abs(y) < 1.2)):
                    t.nokta(cx + x, cy + y, ALARM[2] if y < 0 else ALARM[1])
    if i == 0:                                                             # dipte sökülmüş parçalar
        for k in range(3):
            boru(t, 10 + k * 4, 48 + k * 3, tb - 5 + (0 if k < 2 else -5), 5, MM, 0, r)
    if i == 2:
        for _ in range(9):
            t.kutu(r.randint(8, w - 12), tb - r.randint(0, 1), 3, 1, B[3])


def pano(t, r, i):
    """Sökülen elektrik panosu ve bakır kablo makarası: metal."""
    w, tb = t.w, t.h - 1
    for k in range(2):
        x = 5 + k * 27
        kutu3(t, x, 4, 26, tb - 3, M, 2 if i < 2 else 1)
        if i == 0 or (i == 1 and k == 1):
            t.kutu(x + 4, 9, 17, 10, GO[1])
            t.kutu(x + 6, 11, 5, 5, M[5])
            t.kutu(x + 13, 11, 5, 5, M[5])
            for j in range(4):
                t.kutu(x + 5 + j * 4, 24, 2, 3, (L_[2], O[4], ALARM[2], O[4])[j])
            for j in range(4):
                t.kutu(x + 5, 33 + j * 4, 15, 1, M[1])
            t.kutu(x + 20, 30, 2, 7, M[5])
        else:                                                              # içi boşaltılmış
            t.kutu(x + 3, 8, 19, tb - 13, GO[0])
            for j in range(3):
                t.kutu(x + 3, 18 + j * 13, 19, 1, M[1])
            for j in range(5):
                kablo(t, x + 5 + j * 4, 8, x + 4 + j * 4, 16 + r.randint(4, 26), 0, P[2] if i < 2 else P[0])
    if i < 2:
        cx, cy = w - 14, tb - 12                                           # makara
        for y in range(-12, 13):
            for x in range(-12, 13):
                d = math.hypot(x, y)
                if d < 12.4:
                    c = G[3] if d > 10 else (P[4 if (x + y) % 3 == 0 else 3] if d > 4.5 else G[1])
                    if i == 1 and 6.5 < d <= 10:
                        c = GO[1]
                    t.nokta(cx + x, cy + y, c)
    else:
        t.kutu(w - 24, tb - 3, 18, 3, G[1])
        t.kutu(w - 24, tb - 3, 18, 1, G[3])


def silah_dolabi(t, r, i):
    """Nöbetçi dolabı: tüfekler ve üstte mermi kutuları."""
    w, tb = t.w, t.h - 1
    kutu3(t, 14, 2, w - 28, tb - 1, M, 1)
    t.kutu(17, 6, w - 34, tb - 9, GO[0])
    for s in (0, 1):                                                       # açık kapaklar
        x = 3 if s == 0 else w - 14
        t.kutu(x, 4, 11, tb - 4, M[2] if s == 0 else M[1])
        t.kutu(x, 4, 11, 1, M[4])
        t.kutu(x + (10 if s else 0), 4, 1, tb - 4, M[3])
        for y in range(12, 24, 3):
            t.kutu(x + 3, y, 5, 1, M[0])
    t.kutu(17, 20, w - 34, 2, M[3])
    if i < 2:                                                              # mermi kutuları
        for k in range(3 if i == 0 else 1):
            kutu3(t, 19 + k * 12, 11, 10, 9, O, 2)
            t.kutu(21 + k * 12, 14, 6, 2, A_[4])
    for k in range(4):
        x = 20 + k * 9
        t.kutu(x - 1, tb - 8, 5, 2, M[2])
        if (i == 0) or (i == 1 and k in (1,)):
            t.kutu(x, 25, 1, 9, M[4])
            t.kutu(x, 33, 2, 8, M[3])
            t.kutu(x - 1, 40, 4, tb - 48, G[3])
            t.kutu(x + 1, 40, 2, tb - 48, G[2])
    if i < 2:                                                              # önde açık mermi sandığı
        n = 26 if i == 0 else 16
        kutu3(t, w // 2 - 16, tb - 10, 32, 11, O, 2)
        t.kutu(w // 2 - 14, tb - 12, 28, 3, GO[0])
        for k in range(n // 3):
            t.kutu(w // 2 - 13 + k * 3, tb - 13, 2, 4, A_[4])
            t.nokta(w // 2 - 13 + k * 3, tb - 14, P[4])
    else:
        for k in range(6):
            t.kutu(12 + k * 7 + r.randint(-2, 2), tb, 2, 1, A_[2])


def siper(t, r, i, renk=None):
    """Kum torbalı nöbet yeri: arkasında mermi sandığı."""
    w, tb = t.w, t.h - 1
    if i < 2:                                                              # sandıklar torbaların üstünden görünür
        for k in range(2 if i == 0 else 1):
            x = 16 + k * 25
            kutu3(t, x, tb - 32, 23, 16, O, 2)
            t.kutu(x + 2, tb - 26, 19, 2, O[4])
            t.kutu(x + 7, tb - 23, 9, 4, A_[4])
            t.kutu(x + 3, tb - 34, 17, 2, GO[0])
            for q in range(6):
                t.kutu(x + 4 + q * 3, tb - 36, 2, 4, A_[4])
                t.nokta(x + 4 + q * 3, tb - 37, P[4])
    else:
        kutu3(t, 22, tb - 23, 22, 9, [O[0], O[1], O[2]], 1)
        t.kutu(24, tb - 23, 18, 4, GO[0])
    for s in range(3 if i < 2 else 2):                                     # torbalar
        n = 5 - s
        for k in range(n):
            bx, by = 4 + s * 6 + k * 14, tb - 6 - s * 6
            for y in range(7):
                for x in range(15):
                    d = math.hypot((x - 7) / 7.8, (y - 3) / 3.8)
                    if d < 1:
                        c = KM[3] if y < 2 else (KM[2] if y < 4 else KM[1])
                        if d > 0.86 and y > 3:
                            c = KM[0]
                        t.nokta(bx + x, by + y, c)


def ecza_dolabi(t, r, i):
    """Cam kapılı ilaç dolabı ve önündeki sedye tekneli araba."""
    w, tb = t.w, t.h - 1
    kutu3(t, 6, 2, 46, tb - 1, S_, 4)
    t.kutu(9, 9, 40, tb - 14, S_[1])
    t.kutu(26, 3, 6, 5, O[2])
    t.kutu(28, 3, 2, 5, S_[5])
    t.kutu(26, 5, 6, 1, S_[5])
    for q, y in enumerate((22, 35, 48)):
        t.kutu(9, y, 40, 1, S_[4])
        n = [[7, 7, 6], [4, 0, 2], [0, 0, 0]][i][q]
        for k in range(n):
            hh = r.choice((5, 7, 8))
            c = [S_[5], O[4], K[3], S_[5], M[5], A_[4]][(k * 5 + q) % 6]
            t.kutu(11 + k * 5, y - hh, 4, hh, c)
            t.kutu(11 + k * 5, y - hh, 4, 1, S_[3])
    if i == 0:
        t.kutu(28, 9, 2, tb - 14, S_[4])
        for k in range(18):
            t.nokta(12 + k // 2, 26 - k, S_[5])
    else:                                                                  # sağ kapak açık, cam kırık
        t.kutu(49, 9, 8, tb - 14, S_[3])
        t.kutu(51, 12, 4, tb - 20, S_[2])
        for _ in range(10):
            t.nokta(r.randint(10, 56), tb, S_[5])
    if i < 2:                                                              # yanında ilaç kolisi
        kutu3(t, 58, tb - 14, 18, 15, S_, 4)
        t.kutu(65, tb - 11, 4, 8, K[3])
        t.kutu(63, tb - 9, 8, 4, K[3])
        if i == 0:
            kutu3(t, 60, tb - 24, 14, 10, S_, 4)
            t.kutu(65, tb - 22, 4, 6, O[3])
            t.kutu(63, tb - 20, 8, 2, O[3])
    else:
        kutu3(t, 58, tb - 7, 18, 8, S_, 3)
        t.kutu(60, tb - 7, 14, 3, S_[1])


def sogutucu(t, r, i):
    """Numune soğutucusu: soluk mavi yeşil ışıklı ilaç tüpleri."""
    w, tb = t.w, t.h - 1
    kutu3(t, 4, 6, w - 8, tb - 5, M, 3)
    t.kutu(7, 13, w - 14, tb - 24, GO[1])
    if i < 2:
        for y in range(13, tb - 11):
            for x in range(7, w - 7):
                if (1 - (y - 13) / (tb - 24)) * 0.7 > BAYER[y % 4, x % 4]:
                    t.nokta(x, y, O[3])
    for q in range(3):
        y = 26 + q * 12
        t.kutu(7, y, w - 14, 1, M[4])
        n = [[8, 8, 8], [6, 0, 3], [0, 0, 0]][i][q]
        for k in range(n):
            x = 9 + k * 5
            t.kutu(x, y - 8, 3, 8, [O[5], S_[5], A_[5]][(k + q) % 3])
            t.kutu(x, y - 8, 3, 2, K[3] if q % 2 else M[1])
    t.kutu(9, 8, 6, 3, L_[2] if i < 2 else M[1])
    t.kutu(w - 13, 8, 4, 3, ALARM[2] if i == 1 else M[1])
    t.kutu(7, tb - 9, w - 14, 5, M[1])
    for x in range(9, w - 9, 3):
        t.kutu(x, tb - 8, 1, 3, M[3])
    if i:                                                                  # kapağı açık
        t.kutu(w - 6, 10, 5, tb - 18, M[4])
        t.kutu(w - 5, 13, 3, tb - 24, M[2])


URET = {
    'salon': salon, 'borular': borular, 'makine': makine, 'kolon': kolon, 'tavan': tavan,
    'zemin': zemin, 'zemin_ot': zemin_ot, 'on_plan': on_plan, 'gecis': gecis,
    'sus_giris': lambda: tek(512, 300, sus_giris, 720),
    'sus_oda': lambda: tek(124, 66, sus_oda, 721), 'sus_kulube': lambda: tek(104, 66, sus_kulube, 722),
    'sus_jenerator': lambda: tek(118, 92, sus_jenerator, 723), 'sus_raf': lambda: tek(50, 60, sus_raf, 724),
    'sus_varil': lambda: tek(48, 22, sus_varil, 725), 'sus_moloz': lambda: tek(60, 20, sus_moloz, 726),
    'sus_sedye': lambda: tek(54, 24, sus_sedye, 727), 'sus_masa': lambda: tek(46, 38, masa, 728),
    'kaynak_metal_a': lambda: uc_kare(84, 62, boru_demeti, 741),
    'kaynak_metal_b': lambda: uc_kare(84, 58, pano, 742),
    'kaynak_mermi_a': lambda: uc_kare(66, 62, silah_dolabi, 743),
    'kaynak_mermi_b': lambda: uc_kare(80, 40, siper, 744),
    'kaynak_ilac_a': lambda: uc_kare(80, 62, ecza_dolabi, 745),
    'kaynak_ilac_b': lambda: uc_kare(56, 62, sogutucu, 746),
    'kaynak_odul_metal': lambda: uc_kare(52, 38, el_arabasi('metal'), 751),
    'kaynak_odul_mermi': lambda: uc_kare(52, 38, el_arabasi('mermi'), 752),
    'kaynak_odul_ilac': lambda: uc_kare(52, 38, el_arabasi('ilac'), 753),
}

if __name__ == '__main__':
    calistir('yeralti', URET)
