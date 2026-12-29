#!/usr/bin/env python3
"""4. bölgenin (Sanayi) çizimleri: tuğla fabrika ufku ve dumanı, boru yolu, kantar evi, Selim'in kapısı, boru ağızları ve kapakları,
üç silonun altındaki kuyu, ray ve ray kamyonu. Selim ile adamları `karakter.sh`dedir.
Kullanım: python3 yeni/tools/art/sanayi.py      (çıktı: yeni/assets/; önce `cizim.py`, `hastane.py` ve `kontrol.py` çalışmış olmalı)
Kök dosyalar yalnız okunur. Dil öteki bölgelerinkidir; malzeme tuğla, kurşun grisi sac, koyu pas ve soluk hardal ot.
Kural: parlak turuncu yalnız insanda ve ateştedir; duman ve fıçı soluk, pas koyudur."""
import importlib.util
import math
import os
import random
import sys

import numpy as np
from PIL import Image

import hastane as hs
from hastane import AILE, BAYER, C, KOK, Tuval, W, ac, gurultu, ot, soldur, tas, ton, uyarla, yan, yaz
import kontrol as ko
import olaylar
import yerlesim as ye
from ortam_cizim import agac, tek
from yapi_cizim import akinti, varil

_s = importlib.util.spec_from_file_location('kok_sanayi', os.path.join(KOK, 'tools/art/ortam/sanayi.py'))
ks = importlib.util.module_from_spec(_s)
_s.loader.exec_module(ks)

SN = os.path.join(KOK, 'assets/environment/sanayi/ortam')
G, S_, M, GO, LA, T = (AILE[k] for k in ('govde', 'tas', 'metal', 'golge', 'lamba', 'toprak'))
TG = [(44, 31, 29), (67, 44, 39), (91, 60, 51), (114, 78, 65), (140, 103, 84)]               # tuğla
KG = [(40, 42, 46), (60, 64, 68), (85, 90, 93), (113, 118, 118), (146, 150, 146)]            # kurşun grisi sac
HO = [(50, 45, 33), (76, 68, 46), (108, 97, 64), (138, 125, 84), (166, 152, 108)]            # soluk hardal ot
IS = [(30, 26, 27), (48, 41, 41), (68, 58, 56), (90, 78, 72), (116, 102, 92)]                # isli toprak ve ağaç
DM = [(104, 74, 62), (136, 94, 72), (166, 116, 84), (192, 144, 106)]                         # tozlu turuncu duman
PS = ko.PS
BT = ko.BT
paslandir = ko.paslandir


def duman(t, x0, y0, boy, uzun, r, kal=3.0, renk=DM, sik=0.0):
    """Bacadan çıkıp rüzgârla doğuya yatan duman: dibi dar ve koyu, ucu geniş, seyrek ve açık."""
    n = gurultu(256, 200, 11, r)
    for u in range(int(uzun)):
        f = u / uzun
        cx, cy = x0 + u, y0 - boy * (1 - (1 - f) ** 2.4)
        g = kal + (boy * 0.24) * f ** 0.7
        for q in range(-int(g) - 1, int(g) + 2):
            y = int(cy + q)
            v = 1 - abs(q) / (g + 0.5) - 0.62 * f ** 1.4 - 0.9 * f ** 5 + (n[int(cy + q) % 200, (u // 2) % 256] - 0.5) * 1.1 + sik
            if v > 0.1 + 0.3 * BAYER[y % 4, int(cx) % 4] and y >= 0:
                k = 0.25 + 0.6 * f - 0.4 * q / (g + 1)
                t.nokta(cx, y, ton(renk, max(0, min(1, k)), int(cx), y))


def baca(t, x, taban, w, b, renk, halka=26):
    """Yukarı daralan tuğla baca: ağzı isli, iki açık kuşaklı."""
    for k in range(b):
        g = w * (1 - 0.32 * k / b)
        for q in range(int(g)):
            f = q / g
            v = 0.82 - 0.75 * abs(f - 0.26) - (0.4 if k > b - 12 else 0) + (0.2 if k % halka == 0 else 0)
            t.nokta(x + (w - g) / 2 + q, taban - k, ton(renk, max(0, min(1, v)), x + q, k))
    g = int(w * 0.68) + 4
    t.kutu(x + (w - g) // 2, taban - b - 2, g, 3, renk[1])
    t.kutu(x + (w - g) // 2, taban - b - 2, g, 1, renk[3])


def hol(t, x, taban, w, b, dis, renk, cam, cati):
    """Testere dişi çatılı fabrika holü; uzakta sade kalır."""
    for q in range(w):
        for k in range(b):
            t.nokta(x + q, taban - k, renk[1] if k < b - 2 else renk[2])
        d = q % dis
        for k in range(int(dis * 0.62 * (1 - d / dis)) + 1):
            t.nokta(x + q, taban - b - k, cam if d < 2 else cati)
    for q in range(6, w - 10, 16):
        t.kutu(x + q, taban - b + 8, 9, 8, renk[0])


def silo(t, x, taban, w, b, renk, r=None, pas=0.0):
    """Konik tepeli, çemberli kurşun grisi silo."""
    for q in range(w):
        f = (q + 0.5) / w
        v = 0.88 - 0.95 * abs(f - 0.3)
        tepe = int((w * 0.3) * (1 - abs(2 * f - 1)))
        for k in range(b + tepe):
            c = v + (0.1 if k > b else 0) + (0.12 if k % 19 == 0 else (-0.14 if k % 19 == 1 else 0))
            t.nokta(x + q, taban - k, ton(renk, max(0, min(1, c)), x + q, k))
    t.kutu(x + w // 2 - 2, taban - b - int(w * 0.3) - 1, 5, 4, renk[1])
    if r is not None:
        for k in range(6, b, 5):                                           # merdiven
            t.kutu(x + w - 8, taban - k, 4, 1, renk[0])
        paslandir(t, x, taban - b, w, b, r, 0.62 - pas)


# --- arka plan ---
def bulut():
    """Yayılmış fabrika dumanı: yatay, uzun, seyrek şeritler. Bulutun yerine geçer."""
    r = random.Random(911)
    h = 110
    n, n2 = (gurultu(W // k, h, o, r, True) for k, o in ((6, 17), (3, 7)))
    n, n2 = (np.stack([np.interp(np.arange(W) / k, np.arange(W // k + 1), np.append(q, q[0])) for q in m]) for m, k in ((n, 6), (n2, 3)))
    t = Tuval(W, h, True)
    for y in range(20, 83):
        kat = max(math.exp(-((y - m) / s) ** 2) for m, s in ((34, 7), (62, 11)))
        for x in range(W):
            v = n[y, x] * 0.9 + (n2[y, x] - 0.5) * 0.3 + kat * 0.42 - 0.72
            if v > 0.10 + 0.16 * BAYER[y % 4, x % 4]:
                t.nokta(x, y, ton([(150, 120, 104), (174, 140, 116), (198, 164, 134)], max(0, min(1, 0.95 - v * 1.7)), x, y))
    return t


def uzak():
    """Ufuk: tepe ve orman yok; alçak fabrika çizgisi, uzak bacalar ve hepsinin aynı yana yatan dumanı."""
    r = random.Random(921)
    h = 170
    t = Tuval(W, h, True)
    R = [(74, 60, 56), (92, 76, 70), (112, 94, 84), (134, 114, 100), (156, 136, 120)]
    ust = 128
    for x, b, u in ((150, 66, 190), (560, 78, 230), (842, 58, 170)):
        duman(t, x + 4, ust - b - 2, 50 if b < 70 else 44, u, r, 2.4, DM, 0.1)
    for x, w, b in ((146, 9, 66), (168, 8, 48), (556, 10, 78), (838, 8, 58)):
        baca(t, x, ust + 8, w, b + 8, R, 40)
    for x, w, b, d in ((40, 84, 12, 21), (190, 62, 16, 15), (470, 74, 14, 18), (590, 100, 18, 20), (900, 70, 13, 17)):
        hol(t, x, ust + 6, w, b + 6, d, R, R[1], R[2])
    for x, w, b in ((276, 16, 34), (294, 16, 40), (312, 16, 30), (764, 18, 36), (784, 18, 30)):
        silo(t, x, ust + 6, w, b, R)
    for x in range(W):
        y0 = ust + 2 * math.sin(x * math.tau * 3 / W) + 1.5 * math.sin(x * math.tau * 7 / W)
        for y in range(int(y0), h):
            t.nokta(x, y, R[2] if y < y0 + 2 else R[1])
    return t


def orman_uzak():
    """Orta uzak: iki tuğla hol, bacaları, silolar ve köprülü vinç; aralarında boş gök."""
    r = random.Random(932)
    h = 170
    t = Tuval(W, h, True)
    tb = 142
    R = [TG[0], TG[1], TG[2], TG[3], TG[4]]
    duman(t, 233, tb - 116, 22, 96, r, 3.4, DM, 0.16)
    baca(t, 226, tb, 15, 114, R)
    baca(t, 256, tb, 12, 82, R)
    hol(t, 96, tb, 190, 36, 38, R, KG[2], KG[1])
    for x, b in ((392, 62), (418, 74), (444, 54)):
        silo(t, x, tb, 24, b, KG)
    baca(t, 716, tb, 14, 98, R)
    hol(t, 640, tb, 150, 42, 30, R, KG[2], KG[1])
    for q in (884, 890, 976, 982):                                         # köprülü vinç
        t.kutu(q, tb - 70, 2, 70, IS[1])
    for k in range(0, 60, 12):
        for q in (884, 976):
            t.cizgi(q, tb - k, q + 7, tb - k - 12, IS[1])
    t.kutu(868, tb - 76, 134, 5, IS[1])
    t.kutu(868, tb - 76, 134, 1, IS[3])
    t.kutu(916, tb - 72, 11, 6, IS[2])
    t.kutu(921, tb - 66, 1, 24, IS[1])
    y = [tb - 6 - 3 * math.sin(x * math.tau * 2 / W + 1) - 2 * math.sin(x * math.tau * 5 / W) for x in range(W)]
    for x in range(W):
        for q in range(int(y[x]), h):
            t.nokta(x, q, HO[1] if q < y[x] + 2 else IS[1])
        if r.random() < 0.3:
            t.kutu(x, y[x] - r.randint(1, 4), 1, 4, HO[1])
    return t


def orman_orta():
    """Boru yolu: yuvadan eve kadar ayaklar üstünde giden kalın boru; dibinde alçak tuğla duvar parçaları ve moloz."""
    r = random.Random(943)
    h = 230
    t = Tuval(W, h, True)
    tb = h - 26
    for x0, w, b in ((88, 150, 34), (430, 96, 26), (742, 176, 38)):        # yıkık çevre duvarı
        for q in range(w):
            u = min(q, w - 1 - q)
            yuk = b * min(1, 0.35 + u / 26) - (7 if (q // 9) % 3 == 0 and u < 34 else 0)
            for k in range(int(yuk)):
                s = k // 4
                d = (q + (4 if s % 2 else 0)) % 9 == 8 or k % 4 == 3
                t.nokta(x0 + q, tb + 4 - k, TG[0] if d else TG[1 + ((s * 7 + (q + (4 if s % 2 else 0)) // 9 * 5) % 5 > 2)])
            t.nokta(x0 + q, tb + 4 - int(yuk), TG[3])
        for q in range(0, w, 50):
            if 20 < q < w - 20:
                t.kutu(x0 + q, tb + 4 - b - 3, 7, b + 3, TG[2])
                t.kutu(x0 + q - 1, tb + 4 - b - 4, 9, 2, TG[4])
    for x in range(36, W, 128):                                            # ayaklar
        for q in (-9, 7):
            t.kutu(x + q, tb - 70, 3, 78, KG[1])
            t.kutu(x + q, tb - 70, 1, 78, KG[2])
        t.cizgi(x - 8, tb - 8, x + 8, tb - 40, KG[1])
        t.cizgi(x + 8, tb - 8, x - 8, tb - 40, KG[1])
        t.kutu(x - 13, tb - 74, 26, 4, KG[1])
    for x in range(W):                                                     # boru: iki yanı birleşir
        for k in range(17):
            v = 0.92 - 1.05 * abs((k + 0.5) / 17 - 0.27)
            c = ton([(48, 38, 36), (74, 56, 50), (102, 78, 66), (130, 102, 84), (154, 126, 104)], max(0, min(1, v)), x, k)
            t.nokta(x, tb - 91 + k, c)
        if x % 64 < 5:                                                     # flanş
            t.kutu(x, tb - 93, 1, 21, (74, 56, 50) if x % 64 else (130, 102, 84))
    paslandir(t, 0, tb - 90, W, 15, r, 0.66)
    for x in range(20, W, 256):                                            # sarkan yalıtım paçavrası
        for i in range(9):
            t.kutu(x + i, tb - 76, 1, r.randint(4, 15), IS[2])
    for cx, g in ((330, 46), (640, 36), (980, 40)):                        # moloz
        for x in range(cx - g, cx + g):
            b = 15 * (1 - ((x - cx) / g) ** 2) + r.uniform(-1, 2)
            for k in range(int(max(0, b))):
                t.nokta(x, tb + 4 - k, TG[0] if (x + k * 3) % 7 == 0 else (TG[1] if (x // 3 + k // 2) % 3 else IS[2]))
    for x in range(W):
        y = tb + 2 + 2 * math.sin(x * math.tau * 4 / W)
        for q in range(int(y), h):
            t.nokta(x, q, HO[1] if q < y + 3 else IS[1])
        if r.random() < 0.34:
            ot(t, x, y + 2, r.uniform(4, 11), HO[:4], r, 3, 3)
    return t


def orman_yakin():
    """Oyun düzleminin arkası: ikili üçlü cılız çıplak ağaçlar, iki yıkık tuğla köşe; aralarında geniş boşluk."""
    r = random.Random(952)
    w, h = 2048, 250
    t = Tuval(w, h, True)
    tb = h - 10
    for x, b, k in ((588, 150, 5), (620, 118, 4), (654, 140, 4), (1164, 156, 5), (1206, 112, 4), (1700, 146, 5), (1730, 124, 4)):
        agac(t, x, tb, b, k, random.Random(x + 3), None, 0, IS)
    for x0, w_, b, ters in ((812, 92, 62, False), (1410, 78, 52, True)):   # duvar köşesi: kemerli pencere boşluğu
        for q in range(w_):
            u = q if not ters else w_ - 1 - q
            yuk = b * (1 - 0.86 * (u / w_) ** 1.5) + 3 * math.sin(q * 0.7) + (q // 5 % 2) * 3
            for k in range(int(yuk)):
                if 16 < u < 34 and 18 < k < 40 - abs(u - 25) * 0.7:
                    continue
                s = k // 4
                d = (q + (4 if s % 2 else 0)) % 9 == 8 or k % 4 == 3
                c = TG[0] if d else TG[1 + ((s * 7 + (q + (4 if s % 2 else 0)) // 9 * 5) % 5 > 2)]
                t.nokta(x0 + q, tb - k, TG[3] if k == int(yuk) - 1 else c)
    for x in range(0, w, 3):
        if r.random() < 0.8:
            ot(t, x, tb + 3, r.uniform(4, 11), HO[:4], r, 4, 4)
    for x in (300, 960, 1010, 1560, 1960):                                 # uzun kuru sazlar
        for q in range(-14, 15, 3):
            ot(t, x + q, tb + 3, r.uniform(16, 26) * (1 - abs(q) / 30), HO[1:], r, 2, 2)
    for x in range(w):
        for y in range(tb + 1, h):
            t.nokta(x, y, IS[1])
    return t


def zemin():
    """İsli toprak ve çatlak beton döşeme."""
    z = uyarla(ks, 'zemin_', ('for i in range(380, 516):', 'for i in ():'))()
    t = Tuval(W, 120, True)
    t.a = np.array(soldur(z, 0.42, (1.0, 0.96, 0.92), 0.84))
    r = random.Random(961)
    yuz = [int((t.a[:, x, 3] > 0).argmax()) for x in range(W)]
    n = gurultu(W, 12, 7, r, True)
    for x0, x1 in ((0, 250), (300, 610), (690, 1000)):
        for x in range(x0, x1):
            u = min(x - x0, x1 - x)
            for k in range(min(6, 2 + u // 3)):
                if n[k, x] > 0.76:
                    continue
                c = ton([(56, 50, 47), (78, 71, 66), (101, 94, 86), (124, 116, 105)], 0.9 - k * 0.15 + (n[k, x] - 0.5) * 0.3, x, yuz[x] + k)
                t.nokta(x, yuz[x] + k, c if x % 52 else IS[1])             # döşemenin derzi
    return t


def zemin_ot():
    r = random.Random(971)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 60, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.42) * 0.7:
            ot(t, x, 11, r.uniform(3, 7), HO[1:], r, 3, 2)
    return t


def ray():
    """Yere gömülü ray: parlak sırt, koyu gövde, altında traversler. Yan yana döşenir."""
    t = Tuval(256, 12)
    r = random.Random(981)
    for x in range(256):
        t.nokta(x, 0, (168, 166, 156) if x % 64 not in (0, 1) else IS[0])   # tekerin cilaladığı sırt, ek yeri
        t.nokta(x, 1, KG[2])
        t.nokta(x, 2, PS[0])
        t.nokta(x, 3, PS[1] if x % 3 else PS[0])
        if r.random() < 0.5:                                               # balast
            t.kutu(x, 4 + r.randint(0, 5), 2, 1, r.choice((IS[2], IS[3], IS[1])))
    for x in range(4, 256, 16):
        t.kutu(x, 4, 9, 5, IS[0])
        t.kutu(x, 4, 9, 1, IS[2])
    return t


def ray_basi():
    """Asfaltın bittiği yer: rayın sonunda iki eski travers üst üste, yanında yatık makas kolu."""
    t = Tuval(64, 34)
    for i, (x, w) in enumerate(((6, 40), (12, 32))):
        y = 26 - i * 7
        t.kutu(x, y, w, 7, IS[1])
        t.kutu(x, y, w, 1, IS[3])
        t.kutu(x, y + 6, w, 1, IS[0])
        t.kutu(x + w - 6, y, 6, 7, IS[2])
        t.kutu(x + 8, y, 3, 7, PS[1])
    t.kutu(50, 29, 10, 4, KG[1])                                           # makas: demir ayak, kol, yuvarlak ağırlık
    t.cizgi(54, 29, 45, 5, KG[2], 2)
    for y in range(-3, 4):
        for x in range(-3, 4):
            if math.hypot(x, y) < 3.6:
                t.nokta(45 + x, 5 + y, KG[3] if x + y < -1 else KG[1])
    r = random.Random(4)
    for x in range(2, 62, 6):
        ot(t, x, 33, r.uniform(3, 7), HO[1:], r, 3, 3)
    return t


# --- süs ---
def agaclar():
    """Üç cılız çıplak ağaç ve kütükleri."""
    kutuk = ac(os.path.join(C, 'dunya/hst_agac_a.png')).crop((128, 0, 256, 150))
    for ad, b, k, e in (('a', 128, 5, 71), ('b', 108, 4, 86), ('c', 136, 5, 34)):
        t = Tuval(128, 150)
        r = random.Random(e)
        agac(t, 64, 149, b, k, r, None, 0, IS)
        for x in range(54, 78, 6):
            ot(t, x, 149, r.uniform(3, 7), HO[1:], r, 3, 3)
        q = Tuval(128, 150)
        q.a = np.array(kutuk)
        yaz(yan([t, q]), f'dunya/sny_agac_{ad}.png')


def cali():
    t = Tuval(46, 26)
    r = random.Random(7)
    for q in range(-16, 17, 2):
        ot(t, 23 + q, 25, r.uniform(9, 22) * (1 - abs(q) / 26), IS[1:4] + [HO[2]], r, 3, 5)
    return t


def moloz():
    t = Tuval(60, 16)
    r = random.Random(9)
    for x, b in ((6, 3), (13, 5), (21, 9), (28, 6), (36, 11), (44, 4), (50, 3)):
        for y in range(0, b, 4):
            c = r.choice((1, 2, 2))
            t.kutu(x + r.randint(-2, 2), 12 - y, 8, 4, TG[c])
            t.kutu(x + r.randint(-1, 1), 12 - y, 7, 1, TG[c + 1])
    for x in range(2, 58, 8):
        ot(t, x, 15, r.uniform(3, 7), HO[1:], r, 3, 3)
    return t


def gecis():
    """Haritanın iki ucu: üst üste konteyner ve tuğla duvar."""
    g = uyarla(ks, 'gecis', ('(346, 156, 8, K)', '(346, 156, 8, None)'), (', K[:4])', ', KO[:4])'))()
    return soldur(g, 0.4, (0.98, 0.96, 0.96), 0.85)


# --- kantar evi: karargâhın siluetiyle aynı; tuğla duvar, kurşun sac çatı, kalkanda kantar kadranı ---
def kadran(t, cx, cy, b, ibre=True, renk=None):
    for y in range(-b, b + 1):
        for x in range(-b, b + 1):
            d = math.hypot(x, y)
            if d < b - 1.4:
                t.nokta(cx + x, cy + y, renk or (178, 170, 150))
            elif d < b + 0.4 and renk is None:
                t.nokta(cx + x, cy + y, KG[3] if x + y < 0 else KG[0])
    if ibre:
        for a in range(-150, -29, 30):
            t.nokta(cx + round((b - 2.4) * math.cos(math.radians(a))), cy + round((b - 2.4) * math.sin(math.radians(a))), IS[0])
        t.cizgi(cx, cy, cx + (b - 3) * math.cos(math.radians(-128)), cy + (b - 3) * math.sin(math.radians(-128)), IS[0])
        t.nokta(cx, cy, PS[2])


def ev(ad):
    a = np.array(ac(os.path.join(C, f'yapi/hst_{ad}.png')))
    esle = {}
    for q, z in ((hs.AR, [KG[0], (50, 54, 58), (66, 71, 75), (86, 91, 94), (118, 122, 120)]), (hs.YS, [(46, 40, 39), (62, 54, 51), (82, 72, 66), (108, 96, 86)]),
                 (hs.KIZIL, [M[1], M[2]]), ([(112, 72, 62), (98, 62, 56), (84, 54, 50)], [IS[2], IS[1], IS[2]])):
        for c, d in zip(q, z):
            esle[tuple(c)] = d
    siva = {tuple(c): i for i, c in enumerate(hs.B)}
    h, w = a.shape[:2]
    for y in range(h):
        for x in range(w):
            c = tuple(int(v) for v in a[y, x, :3])
            if not a[y, x, 3]:
                continue
            if c in siva:                                                  # sıvanın yerine örgü: gölgesi sıvanınkinden gelir
                s = (h - y) // 4
                q = x + (4 if s % 2 else 0)
                k = siva[c]
                if (h - y) % 4 == 0 or q % 8 == 0:
                    a[y, x, :3] = TG[0] if k < 4 else TG[1]
                else:
                    a[y, x, :3] = TG[max(1, min(4, (k + 1) // 2 + 1 - ((s * 7 + q // 8 * 5) % 7 == 0)))] if k else TG[0]
            elif c in esle:
                a[y, x, :3] = esle[c]
    t = Tuval(w, h)
    t.a = a
    if ad == 'konak':
        kadran(t, 92, 54, 9)
    elif ad == 'kulube':
        kadran(t, 65, 33, 7)
    return t


def ev_isik(ad):
    t = Tuval(1, 1)
    t.a = np.array(ac(os.path.join(C, f'yapi/hst_{ad}_isik.png')))
    t.h, t.w = t.a.shape[:2]
    cx, cy, b = (92, 54, 9) if ad == 'konak' else (65, 33, 7)
    t.a[cy - 11:cy + 12, cx - 11:cx + 12] = 0
    kadran(t, cx, cy, b, True, (236, 206, 142))
    return t


# --- Selim'in kapısı ---
KX0, KY0, KX1, KY1 = 96, 150, 135, 199


def fabrika(durum):
    """Selim'in fabrikası: 0 kapı kapalı, 1 açık. Bacasının dumanını oyun çizer (`Bolge.kapi_baca`)."""
    r = random.Random(537)
    t = Tuval(254, 200)
    tb = 200
    baca(t, 178, tb - 60, 23, 132, TG)
    ks.testere_cati(t, 6, tb, 240, 74, 40, r)
    t.a = np.array(soldur(t, 0.62, (1.0, 0.95, 0.92), 0.92))
    for y in range(KY0 - 6, tb):                                           # kapı boşluğu
        for x in range(KX0 - 6, KX1 + 7):
            t.nokta(x, y, IS[0])
    t.kutu(KX0 - 8, KY0 - 9, KX1 - KX0 + 17, 5, KG[2])                      # ray kiriş
    t.kutu(KX0 - 8, KY0 - 9, KX1 - KX0 + 17, 1, KG[4])
    for x in (KX0 - 6, KX1 + 2):
        t.kutu(x, KY0 - 4, 5, tb - KY0 + 4, KG[1])
        t.kutu(x, KY0 - 4, 1, tb - KY0 + 4, KG[3])
    if durum == 0:
        for y in range(KY0, tb):
            for x in range(KX0, KX1 + 1):
                k = (x - KX0) % 10
                t.nokta(x, y, ton(KG, 0.66 - 0.32 * (y - KY0) / 50 + (0.12 if k == 0 else (-0.2 if k == 9 else 0)), x, y))
        for y in (KY0 + 12, KY0 + 36):
            t.kutu(KX0, y, KX1 - KX0 + 1, 3, KG[1])
            for x in range(KX0 + 3, KX1, 8):
                t.nokta(x, y + 1, KG[4])
        paslandir(t, KX0, KY0, KX1 - KX0 + 1, tb - KY0, r, 0.62)
        t.kutu(KX0 + 14, KY0 + 17, 14, 7, KG[1])                           # sürgülü göz
        t.kutu(KX0 + 15, KY0 + 18, 12, 5, GO[0])
        t.kutu(KX1 - 5, KY0 + 26, 2, 7, KG[4])
    else:
        for y in range(KY0, tb):
            for x in range(KX0, KX1 + 1):
                v = 1.05 - abs(x - 116) / 26 - abs(y - 182) / 60
                t.nokta(x, y, ton([(52, 34, 26), (96, 60, 36), (156, 100, 52), (206, 148, 82)], max(0, min(1, v)), x, y))
        t.kutu(KX0 + 5, KY0 + 12, 13, 2, IS[0])                            # içeride raf ve sallanan lamba
        t.kutu(KX0 + 7, KY0 + 7, 4, 5, IS[0])
        t.kutu(KX0 + 13, KY0 + 9, 3, 3, IS[0])
        t.kutu(KX1 - 12, KY0, 1, 9, IS[0])
        t.kutu(KX1 - 15, KY0 + 9, 7, 3, LA[2])
        for x in range(12):                                                # yana sürülmüş kanat
            for y in range(KY0, tb):
                t.nokta(KX1 + 7 + x, y, ton(KG, 0.6 - 0.3 * (y - KY0) / 50 - (0.2 if x % 10 == 9 else 0), x, y))
    t.kutu(KX1 + 9, KY0 - 14, 1, 11, IS[0])                                # adamlarının kolundaki bezin aynısı
    for y in range(9):
        t.kutu(KX1 + 6 + (y > 6), KY0 - 4 + y, 7 - (y > 6) * 2 - (y % 3 == 2), 1, (196, 104, 48) if y < 6 else (150, 76, 38))
    t.kutu(112, KY0 - 19, 9, 3, KG[2])                                     # kapı lambası
    t.kutu(114, KY0 - 16, 5, 4, (150, 126, 84))
    for x in list(range(3, KX0 - 8, 7)) + list(range(KX1 + 12, 250, 7)):
        ot(t, x, 199, r.uniform(3, 9), HO[1:], r, 3, 3)
    return t


def fabrika_isik():
    """Yanan üç pencere, kapı lambası ve sürgülü gözün aralığı."""
    t = Tuval(254, 200)
    for x in (47, 197, 227):
        for y in range(142, 158):
            for q in range(17):
                if (y - 140) % 7 != 6 and q % 9 != 8:
                    t.nokta(x + q, y, LA[3] if y < 146 and q < 9 else (LA[2] if q < 9 else (217, 151, 60)))
    t.kutu(114, KY0 - 16, 5, 4, LA[3])
    t.kutu(KX0 + 15, KY0 + 19, 12, 3, LA[2])
    return t


# --- boru ağzı ve kapağı ---
def olcu(kalin):
    return (64, 17) if kalin else (48, 12)


def agiz(kalin):
    """Topraktan çıkan kesik boru; ağzı doğuya bakar. Ağzın içi zifir, dudağı aşınmış."""
    w, r = olcu(kalin)
    t = Tuval(w, 48)
    z = random.Random(3 if kalin else 5)
    cx, cy = w - r - 4, 47 - r - 3
    R = [(38, 32, 32), (60, 50, 48), (86, 73, 68), (112, 98, 90), (140, 126, 114)]
    for x in range(6, cx + 1):
        for k in range(-r, r + 1):
            f = (k + r) / (2 * r + 1)
            t.nokta(x, cy + k, ton(R, max(0, min(1, 0.98 - 1.1 * abs(f - 0.24))), x, cy + k))
    paslandir(t, 6, cy - r, cx - 6, 2 * r, z, 0.55)
    for x in (10, 11, 12):                                                 # flanş
        t.kutu(x, cy - r - 2, 1, 2 * r + 4, R[3 if x == 10 else 1])
    en = r * 0.62
    for y in range(-r - 3, r + 4):
        for x in range(-int(en) - 4, int(en) + 5):
            d, e = math.hypot(x / (en + 3), y / (r + 2.6)), math.hypot(x / en, y / (r - 0.6))
            if e < 1:
                t.nokta(cx + x, cy + y, GO[0] if x > -en * 0.45 or e < 0.7 else IS[1])
            elif d < 1:
                t.nokta(cx + x, cy + y, ton(R, max(0, min(1, 0.86 - 0.5 * (y + r) / (2 * r) - 0.25 * (x > 0))), x, y))
    for a in (-100, -60, 60, 100):                                         # boş cıvata delikleri
        t.nokta(cx + (en + 1.6) * math.cos(math.radians(a)), cy + (r + 1) * math.sin(math.radians(a)), GO[0])
    for x in range(w):                                                     # dibindeki toprak
        b = 7 - 5 * abs(x - w * 0.42) / (w * 0.5) + z.uniform(-1, 1)
        for k in range(int(max(1, b))):
            t.nokta(x, 47 - k, (T[2], T[1], T[3], IS[2])[(x // 3 + k) % 4])
    for x, b in ((4, 7), (w - 9, 6), (w // 3, 5)):
        tas(t, x, 48, b, b - 2, z, IS)
    return t


def goz(kalin):
    w, r = olcu(kalin)
    t = Tuval(w, 48)
    x, y = w - r - 7, 47 - r - 5
    for q in (0, 5):
        t.kutu(x + q, y, 2, 1, LA[2])
    return t


def kapak(kalin, durum):
    """0 sağlam, 1 cıvatası düşüp aralanmış, 2 alt cıvatasından sarkan. Koyu ve donuk: göz ancak titreyince gider."""
    w, r = olcu(kalin)
    t = Tuval(w + 24, 48)                                                  # sarkan kapak iki yana taşar; ortası ağzın çizimiyle aynı
    cx, cy = w - r + 8, 47 - r - 3
    en = r * 0.62 + 3
    R = [(34, 34, 36), (48, 48, 50), (64, 64, 64), (84, 83, 80)]
    aci = {0: 0.0, 1: 0.16, 2: 1.9}[durum]
    ox, oy = {0: (0, 0), 1: (3, 1), 2: (int(en) + 3, r * 0.52)}[durum]
    b = r + 2.4
    for y in range(-int(b) - 3, int(b) + 4):
        for x in range(-int(b) - 4, int(b) + 5):
            u, v = x * math.cos(aci) + y * math.sin(aci), -x * math.sin(aci) + y * math.cos(aci)
            d = math.hypot(u / en, v / b)
            yy = cy + oy + y
            if d >= 1 or yy > 47:
                continue
            if d > 0.86:
                c = R[0] if u + v > 0 else R[3]
            else:
                c = ton(R, 0.62 - 0.35 * (v + b) / (2 * b), cx + x, yy)
                if abs(v) < 1.6 or abs(abs(v) - b * 0.52) < 0.8 and d < 0.8:   # çapraz takviye
                    c = R[3] if v < 0 else R[0]
            t.nokta(cx + ox + x, yy, c)
    if durum < 2:
        yer = [(0, -b + 2), (0, b - 3), (-en + 2, 0), (en - 3, -1)]
        for i, (x, y) in enumerate(yer):
            if durum and i in (0, 3):
                t.kutu(cx + ox + x, cy + oy + y, 2, 2, GO[0])
                continue
            t.kutu(cx + ox + x - 1, cy + oy + y, 3, 2, (150, 146, 134))
            t.nokta(cx + ox + x + 1, cy + oy + y + 1, R[0])
    if durum == 1:                                                         # yerde cıvata
        t.kutu(cx + r + 1, 46, 3, 2, (150, 146, 134))
    return t


# --- fıçılar: arkadaki sırada Atlas'ın damgası ---
def ficilar(i):
    t = Tuval(82, 44)
    r = random.Random(516 + i)
    F = [(58, 42, 34), (84, 60, 46), (112, 82, 60), (138, 106, 78), (160, 128, 96)]
    tb = 44

    def damgali(x):
        varil(t, x, tb, F, r, 17, 24, 0.9)
        ko.amblem(t, x + 8, tb - 12, 6, (36, 28, 26))
        t.kutu(x + 2, tb - 20, 13, 1, F[4])
    if i == 0:
        for x in (4, 19, 34, 49):
            varil(t, x, tb, F, r, 14, 22, 0.8)
        for x in (12, 41):
            varil(t, x, tb - 22, F, r, 14, 18, 0.8)
    elif i == 1:
        damgali(30)
        varil(t, 50, tb, F, r, 14, 22, 0.8)
        ks.varil_yatik(t, 4, tb, F, r)
    else:
        damgali(30)
    if i < 2:                                                              # el pompası
        px = 60
        t.kutu(px, tb - 32, 2, 12, M[3])
        t.kutu(px - 2, tb - 34, 6, 3, M[2])
        t.cizgi(px + 3, tb - 33, px + 10, tb - 40, M[4], 2)
        t.kutu(px + 11, tb - 28, 2, 14, GO[1])
    for x in range(2, 80, 7):
        ot(t, x, 43, r.uniform(3, 8), HO[1:], r, 3, 3)
    return t


# --- yuva: üç silonun altındaki kuyu. Ölçüsü ve ağzı öteki yuvalarınkiyle aynı; oyunda aynalanır, ev bu çizimde soldadır ---
CX, YW, YH = ye.YUVA_CX, ye.YUVA_W, ye.YUVA_H
KAIDE = 84


def orgu(t, x0, x1, y0, y1, koyu=0.0):
    """Tuğla örgü; üstten alta kararır."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            s = (y1 - y) // 5
            q = x + (5 if s % 2 else 0)
            if (y1 - y) % 5 == 0 or q % 11 == 0:
                c = TG[0]
            else:
                v = 0.72 - 0.34 * (y - y0) / max(1, y1 - y0) - 0.22 * (x - x0) / max(1, x1 - x0) - koyu - (0.16 if (s * 7 + q // 11 * 5) % 6 == 0 else 0)
                c = ton(TG, max(0.1, v), x, y)
            t.nokta(x, y, c)


def yuva(acik=False, faz=0):
    """Silolar tuğla bir kaidenin üstündedir; kaidenin kemeri kuyunun ağzıdır. Yıkılınca ortadaki silo gider, ardından çelik kapı çıkar."""
    r = random.Random(91)
    t = Tuval(YW, YH)
    tb = YH - 1
    n = gurultu(YW, YH, 9, r)
    for x, w, b in ((44, 44, 112), (150, 46, 122)) if acik else ((44, 44, 112), (150, 46, 122), (93, 52, 131)):
        silo(t, x, tb, w, b, KG, random.Random(x), 0.03)
    if not acik:
        t.kutu(60, tb - 122, 116, 2, IS[1])                                # silo üstü yürüme yolu
        for x in range(60, 177, 9):
            t.kutu(x, tb - 129, 1, 8, IS[1])
        t.kutu(60, tb - 129, 116, 1, IS[2])
    orgu(t, CX - 86, CX + 90, tb - KAIDE, YH)                              # kaide
    t.kutu(CX - 90, tb - KAIDE - 5, 184, 6, BT[2])
    t.kutu(CX - 90, tb - KAIDE - 5, 184, 1, BT[4])
    t.kutu(CX - 90, tb - KAIDE, 184, 1, IS[0])
    akinti(t, CX - 84, tb - KAIDE + 1, 170, 40, r, 16, [TG[0], IS[1]], (6, 22))
    for k in range(-9, 10):                                                # evden yana giden kalın boru
        for x in range(0, CX - 80):
            t.nokta(x, tb - 34 + k, ton([(48, 38, 36), (74, 56, 50), (102, 78, 66), (130, 102, 84)], 0.95 - 1.05 * abs((k + 9) / 19 - 0.27), x, k))
    for x in (8, 26):
        t.kutu(x, tb - 45, 4, 23, (92, 70, 60))
        t.kutu(x, tb - 45, 1, 23, (130, 102, 84))
    paslandir(t, 0, tb - 43, CX - 80, 19, r, 0.6)
    yar, yuk = 40, 66
    if not acik:
        for y in range(tb - yuk - 8, tb + 1):                              # kemer: kesme taş söve, içi zifir
            for x in range(CX - yar - 8, CX + yar + 8):
                ust = tb - yuk + 24
                d = math.hypot(x - CX + 0.5, (y - ust) * 1.45) if y < ust else abs(x - CX + 0.5)
                if d < yar:
                    v = (tb - y) / yuk
                    kir = 5 + 3 * faz
                    t.nokta(x, y, ton([GO[0], GO[1], IS[1], IS[2]], 0.72 - v * 2.6, x, y) if v < 0.27 else (GO[1] if d > yar - kir and BAYER[y % 4, x % 4] < 0.35 else GO[0]))
                elif d < yar + 7:
                    a = math.atan2(ust - y, x - CX)
                    s = int(a * 7) % 2 if y < ust else (y // 9) % 2
                    t.nokta(x, y, BT[(3 if x < CX else 2) - s] if n[y, x] < 0.72 else IS[1])
        for x0, u in ((CX - 24, 30), (CX - 6, 18), (CX + 15, 36), (CX + 27, 20)):   # sarkan kablo ve demir
            for k in range(u):
                t.nokta(x0 + 2 * math.sin(k * 0.16), tb - yuk + 8 + k, IS[1])
    else:
        for y in range(YH):                                                # kaide boydan boya yarılmış
            g = 50 + (tb - y) * 0.13 + 22 * (n[y // 5 * 5, 40] - 0.5) + 4 * (n[y, 90] - 0.5)
            for x in range(YW):
                if abs(x - CX) < g and (y > tb - KAIDE - 7 or 60 < x < 176):
                    if y > tb - KAIDE - 7:
                        t.a[y, x] = 0
                elif y > tb - KAIDE - 7 and abs(x - CX) < g + 3 and t.dolu(x, y):
                    t.nokta(x, y, GO[int(abs(x - CX) - g) % 3])
        x0, x1, y0 = CX - 36, CX + 36, tb - 76
        for x in range(x0 - 14, x1 + 14):                                  # ardındaki beton yüz
            for y in range(y0 - 12, tb + 1):
                t.nokta(x, y, ton(BT, 0.5 - 0.22 * (y - y0) / 76 + (n[y, x] - 0.5) * 0.2, x, y))
        t.kutu(x0 - 16, y0 - 14, x1 - x0 + 32, 3, BT[3])
        kanat(t, x0, y0, 0)
        t.kutu(x1 + 3, tb - 40, 8, 12, KG[1])                              # kart yuvası
        t.kutu(x1 + 3, tb - 40, 8, 1, KG[4])
        t.kutu(x1 + 5, tb - 32, 4, 1, GO[0])
        for i, (x, y, u) in enumerate(((66, 6, 34), (82, 11, 26), (142, 9, 34), (158, 4, 28), (128, 3, 22))):   # inen silonun sacları
            for k in range(9):
                for q in range(u):
                    yy = tb - y - k + round((q / u) * (6 if i % 2 else -4))
                    if yy <= tb and not (x0 + 10 < x + q < x1 - 10):
                        t.nokta(x + q, yy, ton(KG, 0.7 - 0.6 * k / 9 + (0.15 if q % 9 == 0 else 0), x + q, yy))
    for _ in range(40):                                                    # sürünme izi
        x = CX + r.gauss(0, 44)
        t.cizgi(x, tb - r.randint(0, 2), x + r.randint(4, 12), tb - r.randint(0, 2), (54, 36, 36) if r.random() < 0.4 else IS[1])
    for x in (22, 38, 206, 222):
        tas(t, x, tb + 1, r.randint(8, 14), r.randint(5, 10), r, TG)
    for x in range(4, YW - 4, 7):
        if abs(x - CX) > yar + 14:
            ot(t, x, tb, r.uniform(4, 10), HO[:4], r, 3, 3)
    return t


def kanat(t, x0, y0, a):
    """72x77 çelik kapı; `a` 0 kapalı .. 1 iki yana çekilmiş, ardı soğuk beyaz."""
    kay = round(33 * a)
    for y in range(77):
        for x in range(72):
            sol = x < 36
            q = x + kay if sol else x - kay
            if (sol and q >= 36) or (not sol and q < 36):                  # aralık: derine inen ışıklı geçit
                d = abs(x - 35.5) / 36
                c = ton([(150, 178, 190), (196, 216, 222), (236, 246, 248), (255, 255, 255)], 1.05 - 0.75 * d - 0.25 * (1 - y / 77), x, y)
                if y < 14 and y % 6 == 0 and d < 0.8:
                    c = (150, 178, 190)
                t.nokta(x0 + x, y0 + y, c)
                continue
            c = ton(M[:4], 0.62 - 0.3 * abs(q - 36) / 36, x, y)
            if q in (35, 36) or y % 25 < 2:
                c = M[0]
            if y % 25 in (10, 11, 12) and (3 < q < 7 or 64 < q < 68):
                c = M[4]
            d = math.hypot(q - 35.5, y - 32)
            k = y - 32 + 9
            if 13.4 < d < 15.6 or 0 <= k < 19 and abs(abs(q - 35.5) - k * 0.5) < 1.1 or 10 < k < 13 and abs(q - 35.5) < 5:
                c = (150, 112, 62)
            t.nokta(x0 + x, y0 + y, c)


def gecit():
    """Kapının açılışı: altı kare, 250x150; kart yuvasının ışığı ilkinde kırmızı, sonra yeşil. Yalnız değişen yerler çizilidir."""
    ks_ = []
    for i in range(7):
        t = Tuval(100, 80)
        if i:
            kanat(t, 14, 2, [0, 0, 0.16, 0.38, 0.62, 0.84, 1.0][i])
        t.kutu(90, 42, 4, 3, (214, 60, 48) if i == 0 else (120, 220, 130))
        t.nokta(91, 42, (255, 190, 170) if i == 0 else (220, 255, 220))
        ks_.append(t)
    return yan(ks_)


def goz_yuva():
    t = Tuval(YW, YH)
    for x, y in ((-20, 30), (-13, 30), (3, 42), (9, 42), (16, 22), (22, 22)):
        t.kutu(CX + x, YH - y, 2, 1, LA[2])
    return t


# --- ray kamyonu: kontrol noktasının kamyonu, dört demir teker ve önünde ray süpüren burun ---
def arac(asama, tur=0):
    t = uyarla(ko, 'kamyon', ('    for cx in (34, 120):\n        for a', '    for cx in ():\n        for a'))(3 if asama >= 3 else 2, tur)
    for cx in (34, 120):
        for a in range(-13, 14):                                           # çamurluk
            t.kutu(cx + a, 50 - round(math.sqrt(max(0, 169 - a * a)) * 0.3), 1, 2, ko.HK[1])
        demir = asama >= (1 if cx == 120 else 2)
        if not demir and cx == 120:                                        # ön dingil takozda
            t.kutu(cx - 9, 60, 18, 5, G[2])
            t.kutu(cx - 11, 65, 22, 5, G[1])
            t.kutu(cx - 9, 60, 18, 1, G[4])
            t.kutu(cx - 2, 53, 5, 7, M[1])
            continue
        b = 9.6 if demir else 11
        cy = 60 if demir else 59
        for y in range(-11, 12):
            for x in range(-11, 12):
                d = math.hypot(x, y)
                if d >= b:
                    continue
                if not demir:
                    c = GO[0] if d > 9.4 else (GO[1] if d > 5.6 else ko.HK[2 if x + y < 0 else 1])
                else:                                                      # döküm teker: parlak çember, dört delik
                    c = (KG[4] if x + y < 2 else KG[3]) if d > 8.2 else (KG[1] if d > 6.6 else KG[2 if x + y < 0 else 1])
                    a = math.degrees(math.atan2(y, x)) + tur * 45
                    if 2.6 < d < 6 and (a % 90) < 44:
                        c = GO[0]
                    if d < 2.2:
                        c = KG[4]
                t.nokta(cx + x, cy + y, c)
        if demir and 0 < asama:
            t.kutu(cx - 8, 51, 16, 3, KG[1])                               # makas
    if asama >= 3:                                                         # demir burun
        for y in range(47, 68):
            g = 3 + (y - 47) * 0.42
            for x in range(int(g) + 1):
                t.nokta(140 + x, y, KG[4] if x >= int(g) else (KG[3] if (y - 47) % 5 == 0 else KG[1]))
    return t




def arac_kart():
    """Ön camın içine takılan beyaz kart."""
    t = Tuval(150, 70)
    t.kutu(104, 31, 6, 4, (236, 232, 218))
    t.kutu(104, 31, 6, 1, (196, 104, 48))
    t.nokta(106, 33, IS[1])
    return t


def parca(asama):
    """0 ve 1: yerde bekleyen iki demir teker; 2: demir burun ve far."""
    t = Tuval(44, 26)
    tb = 25
    if asama < 2:
        for cx, k in ((11, 0), (30, 1)):
            for y in range(-9, 10):
                for x in range(-9, 10):
                    d = math.hypot(x, y)
                    if d < 9.6:
                        a = (math.degrees(math.atan2(y, x)) + 30 * k + 40 * asama) % 90
                        t.nokta(cx + x, tb - 9 + y, KG[4 if x + y < 2 else 3] if d > 8.2 else (GO[0] if 2.6 < d < 6 and a < 44 else (KG[4] if d < 2 else KG[2 if x + y < 0 else 1])))
    else:
        for y in range(18):
            g = 6 + y * 0.8
            for x in range(int(g)):
                t.nokta(4 + x, tb - 17 + y, KG[4] if x >= int(g) - 1 else (KG[3] if y % 5 == 0 else KG[1]))
        for y in range(-5, 6):
            for x in range(-5, 6):
                if math.hypot(x, y) < 5.4:
                    t.nokta(34 + x, tb - 5 + y, KG[1] if math.hypot(x, y) > 4 else (150, 176, 180))
    return t


def ufuk():
    """Molada: ardında bekledikleri kapı. Aralığından soğuk beyaz ışık sızar."""
    t = Tuval(150, 92)
    for q, w, b in ((8, 30, 76), (112, 32, 82)):
        silo(t, q, 91, w, b, [(38, 34, 36), (48, 43, 45), (60, 54, 55), (74, 67, 66)])
    for y in range(24, 92):
        for x in range(22, 130):
            t.nokta(x, y, (44, 36, 36) if y > 28 else (70, 60, 58))
    for y in range(36, 92):
        for x in range(46, 106):
            d = abs(x - 76)
            t.nokta(x, y, (255, 255, 255) if d < 5 else ((206, 224, 230) if d < 10 else (34, 32, 34)))
    t.kutu(110, 58, 2, 2, (143, 224, 138))
    for y in range(76, 92):                                                # dibi sise karışır
        for x in range(150):
            if (y - 76) / 16 > BAYER[y % 4, x % 4]:
                t.a[y, x] = 0
    return t


def komsu_el():
    """Adamının el sallaması: bizimkilerinki gibi (`cizim.el_salla`)."""
    a = ac(os.path.join(C, 'karakter/komsu_idle.png')).crop((0, 0, 72, 72))
    renk = [(132, 101, 75), (97, 72, 54), tuple(a.getpixel((35, 58))[:3])]
    kareler = []
    for ux, uy in ((45, 29), (49, 33)):
        t = Tuval(72, 72)
        for q, c in ((0, None), (1, renk)):
            for k in range(13):
                x, y = round(39 + (ux - 39) * k / 12), round(47 + (uy - 47) * k / 12)
                t.kutu(x - 2 + q, y - 1, 5 - 2 * q, 3 - q, GO[1] if c is None else (c[0] if k % 3 else c[1]))
        t.kutu(ux - 2, uy - 5, 5, 5, GO[1])
        t.kutu(ux - 1, uy - 4, 3, 4, renk[2])
        t.a = np.array(Image.alpha_composite(Image.fromarray(t.a, 'RGBA'), a))
        kareler.append(t)
    yaz(yan(kareler), 'karakter/komsu_el.png')


def boru_alev():
    """Borudan yatay fışkıran alev: 9 kare 104x60. Ağız sağda, alev sola uzar; sonunda kopup yukarı kıvrılır, isi seyrelir."""
    W, H, N = 104, 60, 9
    renk = [(255, 238, 176), (248, 200, 78), (236, 138, 46), (178, 72, 34), (74, 48, 42)]
    rnd = np.random.RandomState(9)
    g = np.array(Image.fromarray((rnd.rand(10, 40) * 255).astype(np.uint8)).resize((400, 100), Image.BICUBIC)) / 255.0
    boy = [0.34, 0.72, 1.0, 1.0, 0.94, 0.86, 0.78, 0.7, 0.6]               # ucun uzaklığı
    kop = [0.0, 0.0, 0.0, 0.05, 0.2, 0.36, 0.5, 0.6, 0.66]                 # dibin kopması
    isi = [1.0, 1.05, 1.0, 0.9, 0.74, 0.58, 0.44, 0.32, 0.2]
    out = np.zeros((H, W * N, 4), np.uint8)
    for k in range(N):
        for x in range(W):
            u = (W - 1 - x) / (W - 1.0)
            b0, b1 = kop[k] * 0.9, boy[k]
            if u < b0 or u > b1:
                continue
            q = (u - b0) / max(0.05, b1 - b0)
            en = (7.5 + 11.0 * math.sin(math.pi * min(1.0, q * 0.62 + 0.12))) * (1.0 - q ** 5) * (min(1.0, 0.25 + q * 4.0) if k > 3 else 1.0)
            orta = 40.0 - 17.0 * u * u - 2.2 * k * u * (k > 3)
            for yy in range(H):
                v = (yy - orta) / max(1.0, en)
                if abs(v) > 1.5:
                    continue
                n = g[(yy * 2 + k * 9) % 100, (x * 2 + k * 23) % 400]
                s = isi[k] * (1.25 - 0.85 * abs(v) ** 1.4 - 0.45 * q) + (n - 0.5) * 0.9
                if s < 0.24:
                    continue
                c = 0 if s > 0.98 else 1 if s > 0.78 else 2 if s > 0.56 else 3 if s > 0.38 else 4
                if c == 4 and (x + yy) % 2:
                    continue
                out[yy, k * W + x] = (*renk[c], 255)
    return Image.fromarray(out, 'RGBA')


def rotus():
    """Selim'in uzattığı kart: elinin ucunda beyaz, üstünde turuncu çizgi."""
    yol = os.path.join(C, 'karakter/selim_point.png')
    a = np.array(ac(yol))
    for i in range(1, 4):
        f = a[:, i * 72:i * 72 + 72]
        ys, xs = np.nonzero(f[..., 3])
        x = int(xs.max())
        y = int(ys[xs == x].mean())
        for dy in range(-4, 2):
            for dx in range(-1, 7):
                kenar = dy in (-4, 1) or dx in (-1, 6)
                f[y + dy, x + dx] = (*(IS[0] if kenar else ((196, 104, 48) if dy == -3 else (242, 238, 224))), 255)
    Image.fromarray(a, 'RGBA').save(yol, optimize=True)


def main():
    for ad, c in (('bulut', bulut), ('uzak', uzak), ('orman_uzak', orman_uzak), ('orman_orta', orman_orta), ('orman_yakin', orman_yakin), ('zemin', zemin), ('zemin_ot', zemin_ot)):
        yaz(c(), f'ortam_sanayi/{ad}.png')
    yaz(soldur(ac(os.path.join(C, 'ortam/on_plan.png')), 0.3, (1.0, 0.95, 0.88), 0.9), 'ortam_sanayi/on_plan.png')
    yaz(gecis(), 'dunya/sny_gecis.png')
    agaclar()
    yaz(cali(), 'dunya/sny_cali.png')
    yaz(moloz(), 'dunya/sny_moloz.png')
    for ad in ('lastik', 'kuru_ot'):
        yaz(soldur(ac(f'{SN}/sus_{ad}.png'), 0.55, (1.0, 0.98, 0.94), 0.9), f'dunya/sny_{ad}.png')
    yaz(soldur(ac(f'{SN}/kaynak_metal_a.png'), 0.5), 'dunya/sny_forklift.png')
    yaz(yan([ficilar(i) for i in range(3)]), 'dunya/sny_fici.png')
    yaz(ray(), 'dunya/sny_ray.png')
    yaz(ray_basi(), 'dunya/sny_ray_basi.png')
    for ad in ('iskelet', 'kulube', 'konak', 'yikinti'):
        yaz(ev(ad), f'yapi/sny_{ad}.png')
    for ad in ('kulube', 'konak'):
        yaz(ev_isik(ad), f'yapi/sny_{ad}_isik.png')
    yaz(fabrika(0), 'dunya/sny_kapi.png')
    yaz(fabrika(1), 'dunya/sny_kapi_acik.png')
    yaz(fabrika_isik(), 'dunya/sny_kapi_isik.png')
    yaz(yan([yuva(False, 0), yuva(False, 1)]), 'dunya/sny_yuva.png')
    yaz(yuva(True), 'dunya/sny_yuva_acik.png')
    yaz(goz_yuva(), 'dunya/sny_yuva_goz.png')
    yaz(yan([olaylar.yuva_uyan(k, 60, 60, 30) for k in range(7)]), 'dunya/sny_yuva_uyan.png')
    yaz(gecit(), 'dunya/sny_gecit.png')
    yaz(ufuk(), 'dunya/sny_ufuk.png')
    yaz(yan([arac(a, q) for a, q in ((0, 0), (1, 0), (2, 0), (3, 0), (3, 1))]), 'dunya/sny_arac.png')
    yaz(ko.kamyon_ic(), 'dunya/sny_arac_ic.png')
    yaz(ko.kamyon_isik(), 'dunya/sny_arac_isik.png')
    yaz(arac_kart(), 'dunya/sny_arac_kart.png')
    yaz(yan([parca(i) for i in range(3)]), 'dunya/sny_arac_parca.png')
    for ad, k in (('kalin', True), ('ince', False)):
        yaz(agiz(k), f'dunya/sny_boru_{ad}.png')
        yaz(goz(k), f'dunya/sny_boru_{ad}_goz.png')
        yaz(yan([kapak(k, i) for i in range(3)]), f'yapi/kapak_{ad}.png')
    yaz(boru_alev(), 'efekt/boru_alev.png')
    komsu_el()
    if '--rotus' in sys.argv:                                              # `karakter.sh` yeni çizim ürettiğinde bir kez
        rotus()


if __name__ == '__main__':
    main()
