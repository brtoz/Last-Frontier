#!/usr/bin/env python3
"""5. bölgenin (Atlas'ın yer altı) çizimleri: beton salon, tavan lambaları, vardiya odası, jeneratör, panolar ve ışığa kavuşan eşyaları,
yayın direği, kapı, sökülen kamyon, Denek 0 ve kapanışın ufku.
Kullanım: python3 yeni/tools/art/yeralti.py      (çıktı: yeni/assets/; önce `cizim.py`, `hastane.py`, `kontrol.py`, `sanayi.py` çalışmış olmalı)
Kök dosyalar yalnız okunur, sadeleştirilir: kızıl leke, kablo kalabalığı ve gereksiz lamba çıkar. Kural: sıcak ışık yalnız bizim yaktığımızdır."""
import os
import random

import numpy as np
from PIL import Image

import hastane as hs
from hastane import C, KOK, ac, soldur, yaz

Y = os.path.join(KOK, 'assets/environment/yeralti/ortam')
SG = os.path.join(KOK, 'assets/environment/siginak/ortam')
D0 = os.path.join(KOK, 'assets/zombies/denek0')
KOYU, GRI, ACIK, KENAR = (30, 32, 31), (62, 66, 64), (96, 101, 96), (138, 143, 134)
SICAK, SARI = (245, 196, 96), (255, 232, 168)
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


def salon():
    return grile(dizi(f'{Y}/salon.png'), 0.45)


def kolon():
    """Yalnız iki kolon ve alttaki boru: asılı kablo, kapı ve kızıl lamba çıkar."""
    a = dizi(f'{Y}/kolon.png')
    kal = np.zeros(a.shape[:2], bool)
    kal[:, 143:209] = kal[:, 633:706] = True
    kal[264:] = True
    a[~kal] = 0
    kapi = a[264:, 398:464]
    kapi[:] = a[264:, 330:396]
    ust = a[:252]
    grile(ust, 0.8)
    return a


def tavan():
    a = dizi(f'{Y}/tavan.png')
    return a[:42]


def zemin_ot():
    a = dizi(f'{Y}/zemin_ot.png')
    return np.array(soldur(img(a), 0.75, (0.95, 1.0, 0.96), 0.7))


def on_plan():
    """Öndeki karaltı alçalır: moloz yığınları kişileri örtmez."""
    a = dizi(f'{Y}/on_plan.png')
    o = bos(a.shape[1], 60)
    o[:] = a[-60:]
    o[:14] = 0
    return grile(o, 0.8)


def lamba():
    """Tavan lambası, iki kare: sönük, yanık. Işığını `lamba_koni` verir."""
    k = []
    for yanik in (0, 1):
        a = bos(40, 34)
        for x in (12, 27):
            kutu(a, x, 0, x + 1, 24, KOYU)
        kutu(a, 5, 23, 35, 24, KENAR)
        kutu(a, 3, 24, 37, 28, GRI)
        kutu(a, 3, 27, 37, 28, KOYU)
        kutu(a, 7, 28, 33, 31, SARI if yanik else (72, 76, 72))
        if yanik:
            kutu(a, 9, 29, 31, 30, (255, 246, 214))
        k.append(img(a))
    return yan(k)


def koni():
    """Lambanın altındaki geniş, soluk ışık (toplanarak çizilir)."""
    w, h = 300, 262
    a = bos(w, h)
    bay = np.array(hs.BAYER)
    for y in range(h):
        f = y / h
        g = 16 + 132 * f ** 0.8
        for x in range(w):
            d = abs(x - w / 2 + 0.5) / g
            if d < 1:
                v = (1 - d) ** 0.8 * (0.62 - 0.4 * f)
                k = np.floor(v * 9 + bay[y % 4, x % 4]) / 9
                if k > 0:
                    a[y, x] = (*SARI, int(min(1, k) * 74))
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
        kutu(a, x0 + 15, 18, x0 + 29, 19, SARI)
        for y in range(19, 44):
            g = 7 + (y - 19) // 2
            for x in range(max(x0, x0 + 22 - g), min(x1, x0 + 22 + g)):
                if (x + y) % 2 == 0 and (y % 3 or x % 3):
                    a[y, x, :3] = (92, 94, 82)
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
    kutu(a, 5, 14, 39, 54, SOGUK)
    for y in (27, 40, 53):
        kutu(a, 5, y, 39, y + 1, BUZ)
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
    """Kapı, iki kare: kapalı, açık. Sığınağın kapısından; kaya yerine beton."""
    a = dizi(f'{SG}/kapi.png')[62:178, 656:828].copy()
    h, w = a.shape[:2]
    for y in range(22):                                                    # pahlı köşelerin dışındaki kaya
        n = 22 - y
        a[y, :n] = 0
        a[y, w - n:] = 0
    acik = a.copy()
    govde = np.ones((h, w), bool)
    govde[24:, 63:107] = False
    s = np.array(soldur(img(a), 0.85, (0.95, 1.0, 0.97), 0.72))
    acik[govde] = s[govde]
    kapali = s.copy()
    sol = s[28:114, 28:67]
    kapali[28:114, 67:106] = sol
    kutu(kapali, 86, 28, 87, 114, KOYU)
    kapali[22:28, 63:107] = kapali[22:28, 58:59]
    kapali[28:52, 55:106] = kapali[84:108, 55:106]                          # sol kanadın pahlı köşesi kopyalanmaz
    acik[108:116, 63:107][sicak_mi(acik[108:116, 63:107])] = (*SARI, 255)
    kar = (acik[..., 0].astype(int) + acik[..., 1] < 90) & ~govde          # kapıdaki iki karaltı: henüz kimse yok
    acik[kar] = (*SARI, 255)
    for k in (kapali, acik):
        k[114:] = np.where(k[114:, :, 3:] > 0, (*KOYU, 255), 0)
    return yan([img(kapali), img(acik)])


def kulube():
    a = np.array(soldur(ac(f'{Y}/sus_kulube.png'), 0.7, (0.92, 1, 0.98), 0.62))
    return grile(a, 0.8)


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
    return np.array(soldur(img(a), 0.45, (0.96, 1.0, 0.97), 0.9))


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
    """Kapının ardı: yuvarlak pencere, ranza, uzun masa."""
    pen = bos(120, 120)
    for y in range(120):
        for x in range(120):
            d = ((x - 59.5) ** 2 + (y - 59.5) ** 2) ** 0.5
            if d < 59.5:
                pen[y, x] = (*(KENAR if d > 57 else ACIK if d > 50 else KOYU if d > 48 else (20, 26, 32)), 255)
    for i in range(12):
        q = i * np.pi / 6
        x, y = int(59.5 + 53.5 * np.cos(q)), int(59.5 + 53.5 * np.sin(q))
        kutu(pen, x - 1, y - 1, x + 2, y + 2, KOYU)
    ran = bos(84, 62)
    for x in (2, 79):
        kutu(ran, x, 0, x + 3, 62, (104, 78, 58))
    for y in (18, 46):
        kutu(ran, 2, y, 82, y + 3, (128, 98, 72))
        kutu(ran, 5, y - 6, 79, y, (150, 132, 104))
        kutu(ran, 5, y - 9, 20, y - 3, (214, 204, 176))
    mas = bos(150, 34)
    kutu(mas, 0, 8, 150, 12, (150, 112, 78))
    kutu(mas, 0, 12, 150, 14, (92, 66, 48))
    for x in (8, 138):
        kutu(mas, x, 14, x + 4, 34, (92, 66, 48))
    for x in (28, 62, 104):
        kutu(mas, x, 4, x + 7, 8, (196, 190, 168))
    kutu(mas, 82, 1, 88, 8, SICAK)
    return pen, ran, mas


def main():
    for ad, c in (('uzak', salon), ('orman_yakin', kolon), ('tavan', tavan), ('zemin_ot', zemin_ot), ('on_plan', on_plan)):
        yaz(img(c()), f'ortam_yeralti/{ad}.png')
    yaz(soldur(img(grile(dizi(f'{Y}/zemin.png'), 0.85)), 0.35, (1.0, 1.0, 0.96), 0.95), 'ortam_yeralti/zemin.png')
    yaz(lamba(), 'dunya/yer_lamba.png')
    yaz(img(koni()), 'efekt/yer_koni.png')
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
    yaz(img(kulube()), 'dunya/yer_kulube.png')
    yaz(kamyon(), 'dunya/yer_kamyon.png')
    for ad, yeni in (('kaynak_metal_a', 'borular'), ('kaynak_metal_b', 'dolaplar'), ('sus_moloz', 'moloz'), ('sus_varil', 'varil'), ('gecis', 'gecis')):
        yaz(img(soguk(f'{Y}/{ad}.png')), f'dunya/yer_{yeni}.png')
    for ad in ('idle', 'walk', 'attack', 'hit', 'death'):
        yaz(ac(f'{D0}/denek0_{ad}.png'), f'karakter/denek_{ad}.png')
    yaz(img(ufuk()), 'dunya/son_ufuk.png')
    for ad, a in zip(('pencere', 'ranza', 'masa'), ic()):
        yaz(img(a), f'dunya/son_{ad}.png')


if __name__ == '__main__':
    main()
