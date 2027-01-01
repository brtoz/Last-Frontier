#!/usr/bin/env python3
"""5. bölgenin (Atlas'ın yer altı) çizimleri: beton salon, tavan lambaları, vardiya odası, jeneratör, panolar ve ışığa kavuşan eşyaları,
yayın direği, kapı, sökülen kamyon, Denek 0 ve kapanışın ufku.
Kullanım: python3 yeni/tools/art/yeralti.py      (çıktı: yeni/assets/; önce `cizim.py`, `hastane.py`, `kontrol.py`, `sanayi.py` çalışmış olmalı)
Kök dosyalar yalnız okunur, sadeleştirilir: kızıl leke, kablo kalabalığı ve gereksiz lamba çıkar. Kural: beton ve lamba soğuktur; sıcak ışık yalnız ateşimizde,
jeneratörün gövdesinde ve kapının ardındadır."""
import os
import random

import numpy as np
from PIL import Image, ImageDraw

import hastane as hs
from hastane import C, KOK, ac, soldur, yaz

Y = os.path.join(KOK, 'assets/environment/yeralti/ortam')
SG = os.path.join(KOK, 'assets/environment/siginak/ortam')
D0 = os.path.join(KOK, 'assets/zombies/denek0')
KOYU, GRI, ACIK, KENAR = (30, 32, 31), (62, 66, 64), (96, 101, 96), (138, 143, 134)
SICAK, SARI = (245, 196, 96), (255, 232, 168)
LAMBA = (212, 236, 236)
SOGUK, BUZ = (150, 196, 190), (206, 232, 224)


def dizi(yol):
    return np.array(ac(yol))


def img(a):
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def bos(w, h):
    return np.zeros((h, w, 4), np.uint8)


def yan(k):
    """Kareleri yan yana dizer."""
    s = Image.new('RGBA', (sum(i.width for i in k), k[0].height))
    x = 0
    for i in k:
        s.paste(i, (x, 0))
        x += i.width
    return s


def kutu(a, x0, y0, x1, y1, c):
    a[max(0, y0):y1, max(0, x0):x1] = (*c, 255)


def sicak_mi(a, esik=26):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (r - b > esik) & (a[..., 3] > 0)


def grile(a, kis=0.62):
    """Sıcak (lamba, pas, leke) pikseller yerine aynı açıklıkta beton grisi."""
    m = sicak_mi(a)
    l = (a[..., :3] @ np.array([0.3, 0.59, 0.11])) * kis
    a[m, 0], a[m, 1], a[m, 2] = l[m] * 0.97, l[m], l[m] * 0.96
    return a


def serin(a, doy=0.35, k=1.0):
    """Soğuk beton: renk çekilir, gölge maviye, ışık buza döner."""
    o = a.copy()
    r = a[..., :3].astype(float)
    g = (r @ np.array([0.3, 0.59, 0.11]))[..., None]
    o[..., :3] = np.clip((g + (r - g) * doy) * np.array([0.90, 1.0, 1.06]) * k, 0, 255).astype(np.uint8)
    return o


def salon():
    return serin(grile(dizi(f'{Y}/salon.png'), 0.45), 0.3, 1.04)


def kolon():
    """İki düz kolon, ayakları ve alttaki boru. Leke, kablo, uyarı şeridi ve kızıl lamba yoktur."""
    a = dizi(f'{Y}/kolon.png')
    a[:264] = 0
    a[264:, 398:464] = a[264:, 330:396]
    a[264:, 143:209] = a[264:, 330:396]
    a[264:, 633:706] = a[264:, 330:403]
    a = serin(grile(a, 0.8), 0.3)
    r = random.Random(4)
    for x0 in (150, 642):
        for y in range(0, 262):
            for x in range(52):
                t = (0.86 if x < 3 else 1.0 if x < 6 else 0.80 if x < 34 else 0.66 if x < 44 else 0.46)
                if x in (18, 33):
                    t *= 0.94
                if y % 66 in (0, 1):
                    t *= 0.72 if y % 66 == 0 else 1.1
                t *= 0.985 + 0.03 * (hs.BAYER[y % 4][x % 4] > 0.5)
                a[y, x0 + x] = (*(int(c * t) for c in (118, 131, 136)), 255)
        for n in range(9):                                                 # seyrek döküntü
            x, y = r.randrange(6, 40), r.randrange(8, 230)
            kutu(a, x0 + x, y, x0 + x + r.randrange(3, 8), y + r.randrange(1, 3), (74, 84, 88))
        for y0, pay in ((0, 7), (252, 7)):                                 # başlık ve ayak
            h = 14 if y0 == 0 else 46
            kutu(a, x0 - pay, y0, x0 + 52 + pay, y0 + h, (86, 97, 101))
            kutu(a, x0 - pay, y0, x0 + 52 + pay, y0 + 2, (128, 142, 146))
            kutu(a, x0 + 40, y0 + 2, x0 + 52 + pay, y0 + h, (58, 67, 71))
            kutu(a, x0 - pay, y0 + h - 1, x0 + 52 + pay, y0 + h, (36, 42, 45))
        a[298:, x0 - 7:x0 + 59, 3] = np.where(a[298:, x0 - 7:x0 + 59, 3] > 0, 255, 0)
    return a


def tavan():
    a = dizi(f'{Y}/tavan.png')
    a = serin(grile(a[:42], 0.8), 0.3)
    for y in range(24, 42):                                                # sarkan teller çıkar, kutular kalır
        dolu = a[y, :, 3] > 0
        x = 0
        while x < a.shape[1]:
            n = x
            while n < a.shape[1] and dolu[n]:
                n += 1
            if 0 < n - x < 22:
                a[y, x:n] = 0
            x = max(n, x + 1)
    return a


def zemin_ot():
    a = dizi(f'{Y}/zemin_ot.png')
    return serin(np.array(soldur(img(a), 0.5, (0.95, 1.0, 0.96), 0.7)), 0.2)


def on_plan():
    """Öndeki karaltı alçalır: moloz yığınları kişileri örtmez."""
    a = dizi(f'{Y}/on_plan.png')
    o = bos(a.shape[1], 60)
    o[:] = a[-60:]
    o[:14] = 0
    o = serin(grile(o, 0.8), 0.12, 0.9)
    m = sicak_mi(o, 0)
    o[m, 0] = o[m, 2]
    return o


def zemin():
    """Beton döşeme ve altındaki toprak: kızıl çalan her şey soğur."""
    a = serin(grile(dizi(f'{Y}/zemin.png'), 0.85), 0.12, 1.0)
    return a


def lamba():
    """Tavan lambası, üç kare: sönük, kısık, yanık. Işığını `yer_koni` verir."""
    k = []
    for yanik in (0, 1, 2):
        a = bos(40, 34)
        for x in (12, 27):
            kutu(a, x, 0, x + 1, 24, KOYU)
        kutu(a, 5, 23, 35, 24, KENAR)
        kutu(a, 3, 24, 37, 28, GRI)
        kutu(a, 3, 27, 37, 28, KOYU)
        kutu(a, 7, 28, 33, 31, ((66, 74, 78), (134, 158, 160), LAMBA)[yanik])
        if yanik == 2:
            kutu(a, 9, 29, 31, 30, (250, 255, 252))
        k.append(img(a))
    return yan(k)


def koni():
    """Lambanın altındaki geniş, soluk ışık ve yere düşen havuzu (toplanarak çizilir)."""
    w, h = 300, 272
    a = bos(w, h)
    bay = np.array(hs.BAYER)
    for y in range(h):
        f = min(1.0, y / 262)
        g = 16 + 132 * f ** 0.8
        for x in range(w):
            d = abs(x - w / 2 + 0.5) / g
            v = (1 - d) ** 0.8 * (0.62 - 0.4 * f) if d < 1 else 0
            if y >= 261:                                                   # yerdeki havuz
                q = (abs(x - w / 2 + 0.5) / 128) ** 2 + ((y - 262) / 11) ** 2
                v = max(0.0, 1 - q) * 0.95
            if v > 0:
                k = np.floor(v * 9 + bay[y % 4, x % 4]) / 9
                if k > 0:
                    a[y, x] = (*LAMBA, int(min(1, k) * 78))
    return a


def kapi_isigi():
    """Açık kapıdan yere dökülen sıcak ışık: kapıdan bize doğru açılan dilim."""
    w, h = 260, 40
    a = bos(w, h)
    bay = np.array(hs.BAYER)
    for y in range(h):
        g = 52 + 74 * y / h
        for x in range(w):
            d = abs(x - w / 2 + 0.5) / g
            if d < 1:
                v = min(1.0, (1 - d) * 3.2) * (1 - 0.72 * y / h)
                k = np.floor(v * 8 + bay[y % 4, x % 4]) / 8
                if k > 0:
                    a[y, x] = (*SICAK, int(min(1, k) * 150))
    return a


def vardiya():
    """Vardiya odası: kulübe (1) ve iki katlı denetim odası (2). Pencere ışıkları ayrı çizimdir."""
    k = np.array(soldur(ac(f'{Y}/sus_kulube.png'), 0.15))
    kul = bos(130, 100)
    kul[34:, 13:117] = k
    isik = bos(130, 100)
    m = sicak_mi(dizi(f'{Y}/sus_kulube.png'), 60)
    m[:12] = m[34:] = False                                                # yalnız pencere
    pen = np.zeros(kul.shape[:2], bool)
    pen[34:, 13:117] = m
    isik[pen] = kul[pen]
    kul[pen, :3] = (kul[pen, :3] * 0.28).astype(np.uint8)
    g = dizi(f'{Y}/makine.png')
    oda = g[80:186, 382:634]                                               # gövde ve çatısı
    kon = bos(184, 142)
    dar = np.concatenate([oda[:, 4:96], oda[:, 156:248]], 1)               # ortadaki bir pencere çifti çıkar
    dar = dar[:, :184]
    kon[142 - dar.shape[0]:, :dar.shape[1]] = dar
    kon[122:136][kon[122:136, :, 3] == 0] = (*GRI, 255)
    kutu(kon, 0, 134, 184, 142, KOYU)
    kutu(kon, 78, 100, 106, 142, KOYU)                                     # kapı
    kutu(kon, 80, 102, 104, 142, (74, 79, 76))
    kutu(kon, 91, 102, 92, 142, KOYU)
    kutu(kon, 98, 122, 101, 124, KENAR)
    kis = bos(184, 142)
    m = sicak_mi(kon, 60)
    m[:50] = m[86:] = False
    kis[m] = kon[m]
    kon[m, :3] = (kon[m, :3] * 0.28).astype(np.uint8)
    grile(kon, 0.8)
    grile(kul, 0.8)
    isk = bos(130, 100)
    for x in (16, 60, 110):
        kutu(isk, x, 44, x + 4, 100, GRI)
        kutu(isk, x, 44, x + 1, 100, KENAR)
    kutu(isk, 12, 40, 118, 45, ACIK)
    kutu(isk, 16, 70, 114, 72, KOYU)
    kutu(isk, 64, 82, 112, 100, GRI)
    kutu(isk, 64, 82, 112, 84, KENAR)
    r = random.Random(5)
    yik = bos(150, 62)
    yik[62 - 20:, 8:68] = dizi(f'{Y}/sus_moloz.png')
    yik[62 - 20:, 74:134] = dizi(f'{Y}/sus_moloz.png')[:, ::-1]
    for i in range(9):
        x, h = r.randrange(16, 120), r.randrange(8, 34)
        kutu(yik, x, 62 - h, x + r.randrange(8, 16), 62, r.choice((GRI, ACIK, KOYU)))
    return kul, isik, kon, kis, isk, yik


def jenerator():
    a = dizi(f'{Y}/sus_jenerator.png')
    return np.array(soldur(img(a), 0.45, (1, 0.98, 0.94), 0.92))


def pano():
    """İki kare: açık boş yuva, takılı."""
    k = []
    for dolu in (0, 1):
        a = bos(34, 58)
        kutu(a, 3, 4, 31, 58, KOYU)
        kutu(a, 4, 5, 30, 57, GRI)
        kutu(a, 4, 5, 30, 6, KENAR)
        kutu(a, 4, 5, 5, 57, ACIK)
        kutu(a, 8, 12, 26, 44, KOYU)
        if dolu:
            kutu(a, 9, 13, 25, 43, ACIK)
            for y in range(16, 41, 6):
                kutu(a, 12, y, 22, y + 3, KOYU)
                kutu(a, 12, y, 15, y + 3, (196, 122, 52))
            kutu(a, 27, 15, 29, 17, (143, 206, 120))
        else:
            for x, y in ((11, 20), (16, 28), (21, 17)):
                kutu(a, x, y, x + 1, y + 11, (120, 74, 46))
        kutu(a, 14, 49, 20, 51, KOYU)
        k.append(img(a))
    return yan(k)


def kis_ve_yak(a):
    """[karanlık, aydınlık] iki kare."""
    k = a.copy()
    k[..., :3] = (k[..., :3] * 0.5).astype(np.uint8)
    return yan([img(k), img(a)])


def makara():
    m = dizi(f'{Y}/sus_masa.png')
    a = bos(64, 60)
    a[22:, 9:55] = np.array(soldur(img(m), 0.4))
    kutu(a, 14, 12, 50, 34, KOYU)                                          # ses aygıtı: iki makara yuvası
    kutu(a, 15, 13, 49, 33, GRI)
    kutu(a, 15, 13, 49, 14, KENAR)
    kutu(a, 29, 28, 35, 31, SICAK)
    return kis_ve_yak(a)


def bobin():
    """Dönen makara, 4 kare."""
    k = []
    for f in range(4):
        a = bos(15, 15)
        for y in range(15):
            for x in range(15):
                d = ((x - 7) ** 2 + (y - 7) ** 2) ** 0.5
                if d < 7.2:
                    ac_ = np.arctan2(y - 7, x - 7) + f * np.pi / 6
                    a[y, x] = (*(KENAR if d > 5.8 else KOYU if d < 1.6 or np.cos(3 * ac_) > 0.45 else ACIK), 255)
        k.append(img(a))
    return yan(k)


def hucre():
    """Boş hücreler: camın ardında şişe ve düzenek kalmaz, yalnız yatak yeri ve iki lamba."""
    a = np.array(soldur(ac(f'{Y}/sus_oda.png'), 0.5))
    for x0, x1 in ((8, 59), (68, 117)):
        kutu(a, x0, 16, x1, 44, KOYU)
        kutu(a, x0 + 14, 16, x0 + 30, 18, KENAR)
        kutu(a, x0 + 15, 18, x0 + 29, 19, LAMBA)
        for y in range(19, 44):
            g = 7 + (y - 19) // 2
            for x in range(max(x0, x0 + 22 - g), min(x1, x0 + 22 + g)):
                if (x + y) % 2 == 0 and (y % 3 or x % 3):
                    a[y, x, :3] = (84, 98, 100)
        kutu(a, x0 + 6, 38, x0 + 44, 40, ACIK)
        kutu(a, x0 + 6, 36, x0 + 15, 38, BUZ)
        for x in range(x0 + 6, x1, 10):
            kutu(a, x, 16, x + 1, 44, (74, 78, 75))
    k = a.copy()
    k[..., :3] = (k[..., :3] * 0.5).astype(np.uint8)
    for x0 in (8, 68):
        kutu(k, x0 + 15, 18, x0 + 29, 19, GRI)
    return yan([img(k), img(a)])


def dolap():
    """Soğuk dolap: boş raflar, ortada tek şişe."""
    a = np.array(soldur(img(dizi(f'{Y}/kaynak_ilac_a.png')[:, 187:233]), 0.6))
    kutu(a, 5, 14, 39, 54, (58, 78, 78))
    for y in (27, 40, 53):
        kutu(a, 5, y, 39, y + 1, ACIK)
    k = a.copy()
    k[..., :3] = (k[..., :3] * 0.45).astype(np.uint8)
    kutu(a, 5, 14, 39, 54, (120, 146, 150))
    kutu(a, 7, 16, 37, 52, (146, 172, 174))
    for y in (27, 40, 53):
        kutu(a, 5, y, 39, y + 1, (196, 214, 214))
    kutu(a, 19, 32, 25, 40, (245, 250, 246))
    kutu(a, 20, 29, 24, 32, (196, 104, 48))
    kutu(a, 20, 35, 24, 37, (196, 104, 48))
    return yan([img(k), img(a)])


def yayin():
    """Yayın direği: kafes gövde tavandaki bacadan çıkar."""
    w, h = 60, 292
    a = bos(w, h)
    for y in range(0, h - 34):
        a[y, 22:24] = (*GRI, 255)
        a[y, 36:38] = (*KOYU, 255)
        a[y, 22] = (*KENAR, 255)
        q = y % 28
        x = 24 + q * 12 // 14 if q < 14 else 35 - (q - 14) * 12 // 14
        a[y, x] = (*ACIK, 255)
        if q in (0, 14):
            a[y, 22:38] = (*GRI, 255)
    for y in range(20, h - 60, 56):                                        # yalıtkan halkalar
        kutu(a, 17, y, 43, y + 5, KOYU)
        kutu(a, 18, y, 42, y + 2, KENAR)
    kutu(a, 8, h - 36, 52, h, KOYU)
    kutu(a, 9, h - 35, 51, h - 1, GRI)
    kutu(a, 9, h - 35, 51, h - 34, KENAR)
    kutu(a, 15, h - 29, 45, h - 17, KOYU)                                  # üç ışığın yuvası
    kutu(a, 26, h - 13, 34, h - 1, KOYU)
    kutu(a, 29, h - 11, 31, h - 5, (196, 122, 52))
    return a


def kapi():
    """Kapı: beton çerçeve, iki yana kayan iki kanat, ardında sıcak oda. 0 kapalı .. 5 açık."""
    a = dizi(f'{SG}/kapi.png')[62:178, 656:828].copy()
    h, w = a.shape[:2]
    for y in range(22):                                                    # pahlı köşelerin dışındaki kaya
        n = 22 - y
        a[y, :n] = 0
        a[y, w - n:] = 0
    cer = serin(np.array(soldur(img(a), 0.85, (0.95, 1.0, 0.97), 0.78)), 0.25, 1.05)
    x0, x1, y0 = 28, 144, 28
    ic = np.zeros((h, w), bool)                                            # açıklık: üst köşeleri pahlı
    for y in range(y0, 114):
        n = max(0, 14 - (y - y0))
        ic[y, x0 + n:x1 - n] = True
    oda = bos(w, h)                                                        # ardı: tahta kaplı sıcak oda, ranza, masa, ampul
    kutu(oda, 0, 0, w, h, (176, 122, 70))
    for x in range(x0, x1, 12):
        kutu(oda, x, 0, x + 1, h, (148, 98, 56))
    kutu(oda, 0, 98, w, h, (206, 156, 96))
    kutu(oda, 0, 97, w, 98, (120, 78, 48))
    for x in (36, 112):
        for y in (64, 84):
            kutu(oda, x, y, x + 26, y + 5, (232, 200, 146))
            kutu(oda, x, y + 5, x + 26, y + 7, (112, 72, 46))
        kutu(oda, x, 58, x + 2, 100, (112, 72, 46))
        kutu(oda, x + 24, 58, x + 26, 100, (112, 72, 46))
    kutu(oda, 86, 28, 87, 44, (96, 62, 40))
    for y in range(28, 98):
        for x in range(x0, x1):
            d_ = ((x - 86) ** 2 + (y - 48) ** 2) ** 0.5
            if d_ < 34 and (d_ < 17 or (x + y) % 2):
                oda[y, x, :3] = np.minimum(255, oda[y, x, :3] + np.array([44, 40, 26]))
    kutu(oda, 83, 44, 90, 50, (255, 246, 214))
    kanat = bos(58, h)
    kutu(kanat, 0, y0, 58, 114, (88, 101, 104))
    kutu(kanat, 0, y0, 2, 114, (126, 141, 144))
    kutu(kanat, 56, y0, 58, 114, (46, 54, 57))
    for y in (52, 84):
        kutu(kanat, 2, y, 56, y + 1, (58, 68, 71))
        kutu(kanat, 2, y + 1, 56, y + 2, (112, 126, 129))
    k = []
    for f in range(6):
        c = oda.copy()
        kay = round(50 * f / 5)
        for sol in (True, False):
            t = kanat if sol else kanat[:, ::-1]
            bas = x0 - kay if sol else x0 + 58 + kay
            for x in range(58):
                q = bas + x
                if x0 <= q < x1:
                    dol = t[:, x, 3] > 0
                    c[dol, q] = t[dol, x]
        if f == 0:
            kutu(c, 85, y0, 87, 114, (30, 36, 38))
        o = cer.copy()
        o[ic] = c[ic]
        kutu(o, x0, 114, x1, h, KOYU)
        o[114:] = np.where(o[114:, :, 3:] > 0, (*KOYU, 255), 0)
        k.append(img(o))
    return yan(k)


def kapi_cam():
    """Kapalı kapının yuvarlak camı, iki kare: karanlık; sıcak ve ardında ranza."""
    k = []
    for f in (0, 1):
        a = bos(26, 26)
        for y in range(26):
            for x in range(26):
                d_ = ((x - 12.5) ** 2 + (y - 12.5) ** 2) ** 0.5
                if d_ < 12.8:
                    c = (46, 54, 57) if d_ > 11.6 else (128, 142, 144) if d_ > 9.6 else (40, 47, 50) if d_ > 8.8 else ((26, 32, 35), (238, 184, 104))[f]
                    if f and d_ < 8.8 and (x - 10) ** 2 + (y - 9) ** 2 < 14:
                        c = (255, 232, 176)
                    if f and d_ < 8.8 and y in (17, 18):
                        c = (138, 88, 52)
                    a[y, x] = (*c, 255)
        k.append(img(a))
    return yan(k)


DERI = {(110, 120, 122): (142, 162, 170), (74, 83, 88): (98, 116, 126), (149, 158, 156): (188, 203, 204)}
CEKET = {(110, 120, 122): (58, 70, 96), (74, 83, 88): (42, 51, 72), (149, 158, 156): (92, 108, 138)}
KIZIL = ((154, 42, 58), (90, 26, 42), (255, 59, 48))
BOY = (1.0, 1.12, 1.24, 1.36)


def ayni(a, c):
    return (a[..., :3] == np.array(c)).all(-1) & (a[..., 3] > 0)


def denek_yara(a):
    """Göğüsteki yaranın karedeki yeri; ağızdaki kızıl ayrıdır. Görünmüyorsa None."""
    m = ayni(a, KIZIL[0]) | ayni(a, KIZIL[1])
    goz = ayni(a, KIZIL[2])
    ys, xs = np.nonzero(m)
    if not len(ys) or not goz.any():
        return None
    gy, gx = np.argwhere(goz).mean(0)
    uz = [(x, y) for x, y in zip(xs, ys) if (x - gx) ** 2 + (y - gy) ** 2 > 100]
    return tuple(int(round(v)) for v in np.mean(uz, 0)) if uz else None


def denek_kare(a, boy, dik=True):
    """Bir kare: kan yok, gözü buz; sırtındaki kapıcı ceketi büyüdükçe dar gelir, alttan yukarı yırtılır."""
    o = a.copy()
    cek = np.zeros(a.shape[:2], bool)
    for c in CEKET:
        cek |= ayni(a, c)
    ys, xs = np.nonzero(cek)
    if len(ys):
        ust, alt, sol = ys.min(), ys.max(), xs.min()
        pay = (1.0, 0.74, 0.5, 0.26)[boy]
        for y, x in zip(ys, xs):
            uc = ust + (alt - ust + 1) * pay + (0 if boy == 0 else ((x - sol) * 5 % 7) - 3)
            o[y, x, :3] = (CEKET if y <= uc else DERI)[tuple(int(v) for v in a[y, x, :3])]
    o[ayni(a, KIZIL[0]), :3] = o[ayni(a, KIZIL[1]), :3] = (30, 36, 42)
    o[ayni(a, KIZIL[2]), :3] = (206, 240, 232)
    return o


def cekilis(kare):
    """Çekiliş: yürürken ön kolunu göğsüne katlar, eli yarasının üstündedir."""
    bacak_r = ((84, 90, 100), (60, 66, 76), (42, 46, 54), (25, 28, 32), (37, 45, 51), (44, 50, 53))
    ust = kare[0].copy()
    k = []
    for f in kare:
        bob = int(np.nonzero(f[..., 3].any(1))[0][0]) - int(np.nonzero(ust[..., 3].any(1))[0][0])
        o = np.zeros_like(f)
        bc = np.zeros(f.shape[:2], bool)
        for c in bacak_r[:4]:
            bc |= ayni(f, c)
        bc[:57] = False
        bc[84:] = f[84:, :, 3] > 0
        o[bc] = f[bc]
        for y in range(57, 84):                                            # kolun örttüğü yer pantolonla dolar
            xs = np.nonzero(bc[y])[0]
            if len(xs):
                bos_ = [x for x in range(xs[0], xs[-1]) if o[y, x, 3] == 0]
                if len(bos_) and (y < 72 or len(bos_) < 5):
                    o[y, bos_] = (60, 66, 76, 255)
        g = np.zeros_like(f)
        g[max(0, bob):61] = ust[max(0, -bob):61 - bob] if bob >= 0 else ust[-bob:61 - bob][:61]
        kol = np.zeros(f.shape[:2], bool)
        kol[61:] = True
        g[kol] = 0
        o = np.where(g[..., 3:] > 0, g, o)
        for i in range(12):                                                # ön kol: dirsekten göğse
            y, x = 60 + bob - i, 55 + (i * 3) // 11
            kutu(o, x - 1, y, x, y + 1, (98, 116, 126))
            kutu(o, x, y, x + 4, y + 1, (142, 162, 170))
            kutu(o, x + 4, y, x + 5, y + 1, (188, 203, 204))
            kutu(o, x + 5, y, x + 6, y + 1, (37, 45, 51))
        kutu(o, 51, 44 + bob, 61, 50 + bob, (37, 45, 51))
        kutu(o, 52, 45 + bob, 60, 49 + bob, (142, 162, 170))
        kutu(o, 55, 45 + bob, 60, 47 + bob, (188, 203, 204))
        for x in (52, 54, 56):
            kutu(o, x, 48 + bob, x + 1, 50 + bob, (188, 203, 204))
        k.append(o)
    return k


def buyut(a, s):
    """Dört kat düzgün büyütme (Scale2x iki kez), sonra seçme: kenar kırılmaz, yeni renk doğmaz."""
    if s == 1.0:
        return a
    b = a
    for _ in range(2):
        p = np.pad(b, ((1, 1), (1, 1), (0, 0)), 'edge')
        A, L, R, D = p[:-2, 1:-1], p[1:-1, :-2], p[1:-1, 2:], p[2:, 1:-1]
        es = lambda u, v: (u == v).all(-1)                                 # noqa: E731
        n = np.repeat(np.repeat(b, 2, 0), 2, 1)
        for (i, j), (u, v, w1, w2) in {(0, 0): (L, A, D, R), (0, 1): (A, R, L, D), (1, 0): (D, L, R, A), (1, 1): (R, D, A, L)}.items():
            m = es(u, v) & ~es(u, w1) & ~es(v, w2)
            n[i::2, j::2][m] = v[m]
        b = n
    N = 128
    h, w = a.shape[:2]
    o = bos(N, N)
    for y in range(N):
        sy = int((y - N + 0.5) / s * 4 + h * 4)                            # ayak tabanda, gövde ortada
        if sy < 0:
            continue
        sx = ((np.arange(N) - N / 2 + 0.5) / s * 4 + w * 2).astype(int)
        t = (sx >= 0) & (sx < w * 4)
        o[y, t] = b[sy, sx[t]]
    return o


def denek():
    """Denek 0: dört boy, altı hareket. Yaranın karedeki yerlerini de yazar (`resim.gd` içindeki `YARA`)."""
    kare = {}
    for ad in ('idle', 'walk', 'attack', 'hit', 'death'):
        a = dizi(f'{D0}/denek0_{ad}.png')
        kare[ad] = [a[:, x:x + 96] for x in range(0, a.shape[1], 96)]
    yer = {ad: [denek_yara(f) for f in l] for ad, l in kare.items()}
    kare['cekil'] = cekilis(kare['walk'])
    for boy, s in enumerate(BOY):
        for ad, l in kare.items():
            yaz(yan([img(buyut(denek_kare(f, boy), s)) for f in l]), f'karakter/denek{boy + 1 if boy else ""}_{ad}.png')
    print('YARA', {ad: [(v[0] - 48, v[1] - 96) if v else None for v in l] for ad, l in yer.items()})


def kulube():
    a = np.array(soldur(ac(f'{Y}/sus_kulube.png'), 0.7, (0.92, 1, 0.98), 0.62))
    return serin(grile(a, 0.8), 0.4)


def kamyon():
    """Gelen kamyon, sökülürken üç kare."""
    a = dizi(os.path.join(C, 'dunya/sny_arac.png'))[:, 450:600]
    k = [img(a)]
    b = a.copy()
    b[:50, :78] = 0                                                        # kasa ve ön kaput gitti
    b[:52, 112:142] = 0
    k.append(img(b))
    c = a.copy()
    c[:50] = 0
    kutu(c, 8, 50, 138, 54, KOYU)
    c[54:, 20:48] = 0
    k.append(img(c))
    return yan(k)


def soguk(yol, x0=None, w=None):
    a = dizi(yol)
    return serin(np.array(soldur(img(a), 0.55, (0.96, 1.0, 0.97), 0.95)), 0.6)


def gocuk():
    """Haritanın iki ucu: tavana kadar yığılmış kırık beton. Kenarı taşların kendisidir, içi koyulaşan tek tondur; yan yana iki kopya boşluksuz kapanır."""
    w, h = 420, 300
    r = random.Random(11)
    m = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(m)

    def sol(y):                                     # yığının kenarı: dalgalı iner, dibe doğru yayılır
        q = max(0.0, y / h)
        return 34 - 25 * q ** 1.6 + 6 * np.sin(q * 9 + 1)

    d.polygon([(sol(y) + 16, y) for y in range(0, h + 1, 6)] + [(w - sol(y) - 16, y) for y in range(h, -1, -6)], fill=(25, 28, 28))

    def tas(x, y, b, e, ton):
        """Kırık blok: üstü ışık alır, altı koyudur. `ton`: 0 derinde, 1 kenarda."""
        c = [tuple(int(k + (n - k) * ton) for k, n in zip(*v)) for v in (((28, 32, 32), (40, 45, 45)), ((34, 38, 38), (56, 62, 61)), ((41, 46, 45), (76, 84, 82)))]
        k = [r.uniform(-0.2, 0.2) for _ in range(5)]
        q = [(x - b * (0.5 + k[0]), y - e * (0.3 + k[4])), (x - b * 0.16, y - e * (0.5 + k[1])), (x + b * (0.42 + k[2]), y - e * (0.36 - k[4])),
             (x + b * 0.52, y + e * 0.2), (x + b * (0.3 + k[3]), y + e * 0.5), (x - b * 0.44, y + e * 0.46)]
        d.polygon(q, fill=c[0])
        d.polygon([q[0], q[1], q[2], (q[2][0] - b * 0.12, q[2][1] + e * 0.24), (q[0][0] + b * 0.14, q[0][1] + e * 0.24)], fill=c[1])
        d.line([q[0], q[1], q[2]], fill=c[2])

    l = []
    for i in range(150):                            # iri bloklar bütün yığında; kenara yakın olan aydınlık
        y = r.uniform(-6, h)
        x = r.uniform(sol(y) + 14, w - sol(y) - 14)
        l.append((y, x, r.choice((r.uniform(22, 38), r.uniform(40, 74)))))
    for yan_ in (0, 1):
        y = -6.0
        while y < h:
            b = r.choice((r.uniform(16, 26), r.uniform(34, 62)))
            x = sol(y) + b * 0.42
            l.append((y, w - x if yan_ else x, b))
            y += b * r.uniform(0.3, 0.5)
    for y, x, b in sorted(l):
        uzak = min(x - sol(y), w - sol(y) - x) - b * 0.4
        tas(x, y, b, b * r.uniform(0.44, 0.66), max(0.12, 1.0 - max(0.0, uzak) / 60.0) * (0.72 + 0.28 * y / h))
    for i in range(22):                             # dipte saçılan küçükler
        x = r.uniform(5, 70)
        tas(w - x if i % 2 else x, h - r.uniform(3, 9), r.uniform(8, 18), r.uniform(6, 11), 0.9)
    return m


def ufuk():
    """Kapanış: uzak tepelerin çizgisi; ışıklarını oyun tek tek yakar."""
    w, h = 640, 60
    a = bos(w, h)
    x = np.arange(w)
    t = 26 + 9 * np.sin(x / 71) + 5 * np.sin(x / 29 + 1) + 2 * np.sin(x / 11)
    for i in x:
        a[int(t[i]):, i] = (58, 60, 78, 255)
    return a


def ic():
    """Kapının ardı: yuvarlak pencere, ranza (altında uyuyan), uzun masa, duvara dayalı iki tüfek, raftaki şişe."""
    N = 132
    pen = bos(N, N)
    for y in range(N):
        for x in range(N):
            d_ = ((x - N / 2 + 0.5) ** 2 + (y - N / 2 + 0.5) ** 2) ** 0.5
            if d_ < N / 2:
                c = (40, 47, 50) if d_ > 64.5 else (138, 152, 154) if d_ > 62 else (100, 113, 116) if d_ > 55 else (36, 42, 45) if d_ > 53 else (17, 23, 28)
                if d_ <= 53 and (y > 104 or (x - 20) % 46 < 5):            # camın ardında karanlık salon
                    c = (26, 33, 38)
                pen[y, x] = (*c, 255)
    for i in range(12):
        q = i * np.pi / 6 + 0.26
        x, y = int(N / 2 + 58.5 * np.cos(q)), int(N / 2 + 58.5 * np.sin(q))
        kutu(pen, x - 1, y - 1, x + 2, y + 2, (40, 47, 50))
    cam = bos(N, N)                                                        # camdaki sıcak yansıma, Denek 0'ın önünde
    for y in range(N):
        for x in range(N):
            if ((x - 65.5) ** 2 + (y - 65.5) ** 2) ** 0.5 < 53 and (0 < (x + y) - 92 < 9 or 0 < (x + y) - 106 < 3):
                cam[y, x] = (255, 220, 160, 26)
    TAHTA, KOYUT, ACT = (128, 94, 66), (84, 60, 44), (164, 124, 88)
    rn = []
    for uyuyan in (0, 1):
        ran = bos(96, 74)
        for x in (2, 90):
            kutu(ran, x, 0, x + 4, 74, TAHTA)
            kutu(ran, x, 0, x + 1, 74, ACT)
        for y in (28, 58):
            kutu(ran, 2, y, 94, y + 4, TAHTA)
            kutu(ran, 2, y, 94, y + 1, ACT)
            kutu(ran, 2, y + 4, 94, y + 5, KOYUT)
            kutu(ran, 6, y - 7, 90, y, (150, 138, 116))
            kutu(ran, 6, y - 7, 90, y - 6, (182, 170, 144))
            kutu(ran, 8, y - 11, 24, y - 5, (214, 204, 176))
            kutu(ran, 8, y - 6, 24, y - 5, (170, 158, 130))
        if uyuyan:                                                         # battaniyenin altında biri: nöbetsiz ilk gece
            for x in range(26, 88):
                t = int(5 + 5 * np.sin((x - 26) / 62 * np.pi) + (3 if 30 < x < 46 else 0))
                kutu(ran, x, 51 - t, x + 1, 58, (92, 108, 112) if (x // 9) % 2 else (82, 97, 102))
                kutu(ran, x, 51 - t, x + 1, 52 - t, (128, 144, 146))
            kutu(ran, 14, 43, 25, 52, (212, 160, 122))
            kutu(ran, 13, 41, 22, 46, (72, 50, 38))
            kutu(ran, 13, 46, 16, 51, (72, 50, 38))
            kutu(ran, 20, 47, 22, 48, (96, 62, 50))
        rn.append(img(ran))
    mas = bos(150, 40)
    kutu(mas, 0, 14, 150, 18, ACT)
    kutu(mas, 0, 18, 150, 20, KOYUT)
    for x in (8, 138):
        kutu(mas, x, 20, x + 4, 40, KOYUT)
    for x in (22, 54, 112):                                                # taslar ve bir somun
        kutu(mas, x, 10, x + 10, 14, (196, 190, 168))
        kutu(mas, x + 1, 9, x + 9, 10, (120, 84, 56))
    kutu(mas, 76, 7, 94, 14, (196, 138, 78))
    kutu(mas, 78, 6, 92, 8, (222, 170, 104))
    tuf = bos(44, 52)
    for x0, eg in ((6, 0.16), (24, 0.2)):
        for y in range(52):
            x = x0 + int((51 - y) * eg)
            c = (60, 66, 70) if y < 26 else (112, 72, 46)
            kutu(tuf, x, y, x + (2 if y < 26 else 4 if y > 36 else 3), y + 1, c)
    raf = bos(64, 26)
    kutu(raf, 0, 18, 64, 21, TAHTA)
    kutu(raf, 0, 18, 64, 19, ACT)
    for x in (6, 54):
        kutu(raf, x, 21, x + 3, 26, KOYUT)
    kutu(raf, 28, 8, 36, 18, (240, 246, 242))                              # tek şişe
    kutu(raf, 30, 4, 34, 8, (196, 104, 48))
    kutu(raf, 29, 12, 35, 15, (196, 104, 48))
    return pen, cam, yan(rn), img(mas), img(tuf), img(raf)


def main():
    for ad, c in (('uzak', salon), ('orman_yakin', kolon), ('tavan', tavan), ('zemin_ot', zemin_ot), ('on_plan', on_plan)):
        yaz(img(c()), f'ortam_yeralti/{ad}.png')
    yaz(img(zemin()), 'ortam_yeralti/zemin.png')
    yaz(lamba(), 'dunya/yer_lamba.png')
    yaz(img(koni()), 'efekt/yer_koni.png')
    yaz(img(kapi_isigi()), 'efekt/yer_kapi_isik.png')
    kul, ki, kon, koi, isk, yik = vardiya()
    for ad, a in (('kulube', kul), ('kulube_isik', ki), ('konak', kon), ('konak_isik', koi), ('iskelet', isk), ('yikinti', yik)):
        yaz(img(a), f'yapi/yer_{ad}.png')
    yaz(img(jenerator()), 'yapi/yer_jenerator.png')
    yaz(pano(), 'dunya/yer_pano.png')
    yaz(makara(), 'dunya/yer_makara.png')
    yaz(bobin(), 'dunya/yer_bobin.png')
    yaz(hucre(), 'dunya/yer_hucre.png')
    yaz(dolap(), 'dunya/yer_dolap.png')
    yaz(img(yayin()), 'yapi/yayin.png')
    yaz(kapi(), 'dunya/yer_kapi.png')
    yaz(kapi_cam(), 'dunya/yer_kapi_cam.png')
    yaz(img(kulube()), 'dunya/yer_kulube.png')
    yaz(kamyon(), 'dunya/yer_kamyon.png')
    for ad, yeni in (('kaynak_metal_a', 'borular'), ('kaynak_metal_b', 'dolaplar'), ('sus_moloz', 'moloz'), ('sus_varil', 'varil')):
        yaz(img(soguk(f'{Y}/{ad}.png')), f'dunya/yer_{yeni}.png')
    yaz(gocuk(), 'dunya/yer_gecis.png')
    denek()
    yaz(img(ufuk()), 'dunya/son_ufuk.png')
    for ad, a in zip(('pencere', 'cam', 'ranza', 'masa', 'tufek', 'raf'), ic()):
        yaz(img(a) if isinstance(a, np.ndarray) else a, f'dunya/son_{ad}.png')


if __name__ == '__main__':
    main()
