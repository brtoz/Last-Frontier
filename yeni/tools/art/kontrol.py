#!/usr/bin/env python3
"""3. bölgenin (Kontrol noktası) çizimleri: arka plan katmanları, nöbet evi, projektör, Kemal, İri, hangar, kamyon, yer altı kapısı.
Kullanım: python3 yeni/tools/art/kontrol.py      (çıktı: yeni/assets/; önce `cizim.py` ve `hastane.py` çalışmış olmalı)
Kök dosyalar yalnız okunur. Dil öteki bölgelerinkidir; malzeme haki sac, pas, beton ve koyu çam."""
import importlib.util
import math
import os
import random

import numpy as np
from PIL import Image

import hastane as hs
from hastane import AILE, BAYER, C, KOK, Tuval, W, ac, gurultu, ot, soldur, tas, ton, uyarla, yan, yaz
import olaylar
import yerlesim as ye
from ortam_cizim import agac, cam
from yapi_cizim import akinti, paslandir

_s = importlib.util.spec_from_file_location('kok_askeri', os.path.join(KOK, 'tools/art/ortam/askeri.py'))
ka = importlib.util.module_from_spec(_s)
_s.loader.exec_module(ka)

AS = os.path.join(KOK, 'assets/environment/askeri/ortam')
K, A_, O, T, S_, M, P, GO, LA = (AILE[k] for k in ('kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba'))
G = AILE['govde']
HK = [(34, 38, 32), (50, 57, 46), (70, 78, 60), (94, 101, 77), (122, 128, 100)]               # solmuş haki sac
BT = [(48, 50, 50), (74, 77, 75), (101, 104, 99), (130, 132, 124), (158, 159, 149)]           # beton
CM = [(22, 32, 30), (32, 45, 40), (46, 61, 50)]                                               # koyu çam
OT = [(36, 42, 32), (52, 60, 44), (76, 82, 58), (104, 108, 78), (132, 132, 100)]


def im_(t):
    return Image.fromarray(t.a, 'RGBA') if isinstance(t, Tuval) else t


# --- arka plan ---
def uzak():
    return uyarla(ka, 'uzak', ('((214, 62), (236, 48), (742, 70))', '()'))()


def orman_uzak():
    """Baraka sırası ve tek kule; çit, anten ve kızıl ağaç yok."""
    return uyarla(ka, 'ordugah', ('z < 0.45:', 'z < 0.86:'), ('z < 0.6:', 'z < 0.0:'), ('    kule(t, 836, int(y0[836]) + 12, 92, 22, [G[0], G[1], G[1], G[2], G[2]], r)\n', ''),
                  ('    anten(t, 806, int(y0[806]) + 10, 112, G[1], G[1])\n', ''), ('for x in range(0, W):   ', 'for x in ():   '))()


def orman_orta():
    """Sık çamlık ve tek gözetleme kulesi; hangar oyun düzlemindedir."""
    return uyarla(ka, 'karargah', ('((30, 146, 7, K), (90, 112, 5, None), (590, 150, 7, None), (650, 124, 5, A_), (962, 156, 7, K))', '((590, 140, 6, None),)'),
                  ('((150, 96), (172, 74), (560, 92), (1000, 88), (905, 70))',
                   '((40, 128), (78, 96), (150, 112), (176, 84), (262, 132), (300, 90), (560, 100), (640, 126), (676, 84), (760, 118), (905, 90), (946, 136), (1000, 104))'),
                  ('    baraka(t, 226, taban + 6, 208, 92, H, r)\n', ''), ('for xx in range(330, 392):', 'for xx in ():'),
                  ('    kamuflaj(t, 716, taban + 5, 130, 52, r)\n', ''), ('for x in (738, 762, 806):', 'for x in ():'),
                  ('pal = [O[0], O[1], O[2], O[3]] if z < 0.8', 'pal = [O[0], O[1], O[2], O[3]] if z < 2'))()


def orman_yakin():
    """Oyun düzleminin arkası: ikili üçlü çamlar, aralarında geniş açıklık ve birkaç beton blok."""
    r = random.Random(812)
    w, h = 2048, 250
    t = Tuval(w, h, True)
    taban = h - 10
    for x, b in ((560, 150), (604, 204), (650, 132), (1130, 188), (1174, 140), (1610, 196), (1650, 120), (1690, 164)):
        cam(t, x, taban + 2, b, CM, random.Random(x), 0.2)
    for x, e in ((800, 0.0), (824, 0.0), (858, 0.1), (1420, 0.0), (1450, 0.06)):
        ka.tduvar(t, x, taban, 44, r, e)
    for x in range(0, w, 3):
        if r.random() < 0.8:
            ot(t, x, taban + 3, r.uniform(4, 11), OT[:4], r, 4, 4)
    for x in range(w):
        for y in range(taban + 1, h):
            t.nokta(x, y, OT[0])
    return t


def zemin():
    """Toprak yol, üstünde çatlak asfalt parçaları."""
    t = Tuval(W, 120, True)
    t.a = np.array(soldur(ac(f'{AS}/zemin.png'), 0.5, (0.97, 1.0, 1.0), 0.94))
    r = random.Random(833)
    yuz = [int((t.a[:, x, 3] > 0).argmax()) for x in range(W)]
    n = gurultu(W, 12, 7, r, True)
    for x0, x1 in ((0, 330), (390, 640), (700, 1010)):
        for x in range(x0, x1):
            u = min(x - x0, x1 - x)
            for k in range(min(7, 2 + u // 3)):
                y = yuz[x] + k
                if n[k, x] > 0.80 and k < 5:                               # çatlaktan toprak
                    continue
                t.nokta(x, y, ton([(40, 42, 43), (55, 58, 58), (74, 77, 75), (98, 101, 96)], 0.92 - k * 0.13 + (n[k, x] - 0.5) * 0.3, x, y))
            if (x // 26) % 3 == 0 and u > 20:                              # silinmiş yol çizgisi
                t.nokta(x, yuz[x] + 1, (140, 134, 104)) if (x * 7) % 5 else None
    return t


# --- nöbet evi: önceki bölgenin evinin haki sac ve beton hâli ---
def ev(ad):
    """Aynı siluet, başka malzeme: soluk sıva yerine haki sac, arduvaz yerine paslı çatı; kapıdaki artı silinir."""
    a = np.array(ac(os.path.join(C, f'yapi/hst_{ad}.png')))
    esle = {}
    for q, z in ((hs.B, HK), (hs.AR, [P[0], P[0], P[1], P[2], P[3]]), (hs.YS, [M[0], M[1], M[2], M[3]]), (hs.KIZIL, [M[1], M[2]]),
                 ([(112, 72, 62), (98, 62, 56), (84, 54, 50)], [P[1], P[2], P[1]])):
        for c, d in zip(q, z):
            esle[tuple(c)] = d
    h, w = a.shape[:2]
    for y in range(h):
        for x in range(w):
            c = tuple(int(v) for v in a[y, x, :3])
            if a[y, x, 3] and c in esle:
                d = esle[c]
                if d in HK and x % 7 == 0:                                 # oluklu sac
                    d = HK[max(0, HK.index(d) - 1)]
                a[y, x, :3] = d
    t = Tuval(w, h)
    t.a = a
    return t


# --- projektör ---
def projektor():
    """Çam tomruğundan üç ayak, dibinde küçük jeneratör. Kafa ve kol ayrıdır."""
    r = random.Random(3)
    t = Tuval(72, 98)
    tb = 97
    for x0, x1, k in ((10, 32, 1), (60, 38, 1), (35, 34, 3)):
        for i in range(90):
            f = i / 89
            x = x0 + (x1 - x0) * f
            y = tb - i
            t.kutu(x, y, 4, 1, G[k])
            t.nokta(x, y, G[min(4, k + 1)])
            t.nokta(x + 3, y, G[0])
    for y in (tb - 30, tb - 60):                                           # bağ kirişleri
        g = 24 - (tb - y) * 0.24
        t.kutu(36 - g, y, g * 2, 3, G[2])
        t.kutu(36 - g, y, g * 2, 1, G[3])
        for s in (-1, 1):
            t.kutu(36 + s * (g - 2) - 1, y - 1, 3, 5, M[1])
    t.kutu(28, tb - 92, 18, 4, M[2])                                       # tabla
    t.kutu(28, tb - 92, 18, 1, M[4])
    jx = 44                                                                # jeneratör
    t.kutu(jx, tb - 3, 26, 4, GO[1])
    t.kutu(jx + 1, tb - 16, 24, 13, HK[2])
    t.kutu(jx + 1, tb - 16, 24, 1, HK[4])
    t.kutu(jx + 1, tb - 4, 24, 1, HK[0])
    for q in range(4):
        t.kutu(jx + 4 + q * 3, tb - 12, 1, 7, HK[0])
    t.kutu(jx + 18, tb - 13, 5, 5, M[1])
    t.nokta(jx + 20, tb - 11, LA[2])
    t.kutu(jx + 3, tb - 24, 3, 8, P[1])
    paslandir(t, jx, tb - 16, 26, 14, r, 0.62)
    t.cizgi(jx + 2, tb - 10, 39, tb - 40, GO[0])                           # kablo
    t.cizgi(39, tb - 40, 38, tb - 88, GO[0])
    for x in range(4, 70, 8):
        ot(t, x, tb, r.uniform(3, 7), OT[1:], r, 3, 3)
    return t


def kafa():
    """Doğuya bakan paslı kafa; ortası dönme noktası. Camı sağda."""
    t = Tuval(40, 30)
    for x in range(5, 33):
        yuk = 7 + 6 * min(1, (x - 5) / 16) if x < 29 else 13
        for y in range(int(15 - yuk), int(15 + yuk)):
            t.nokta(x, y, ton(HK, 0.85 - 0.62 * (y - 15 + yuk) / (2 * yuk), x, y))
    t.kutu(29, 1, 4, 28, M[2])
    t.kutu(29, 1, 1, 28, M[4])
    for y in range(3, 27):
        t.nokta(33, y, LA[2] if 6 < y < 22 else LA[1])
        t.nokta(34, y, LA[3] if 8 < y < 20 else LA[2]) if 5 < y < 24 else None
    for x in (11, 15, 19):
        t.kutu(x, 10, 1, 10, HK[0])
    t.kutu(17, 13, 5, 17, M[1])                                            # çatal
    t.kutu(17, 13, 1, 17, M[3])
    paslandir(t, 5, 2, 24, 26, random.Random(8), 0.6)
    return t


def kol():
    """Dört kare: kırmızı kollu çark."""
    kareler = []
    for i in range(4):
        t = Tuval(24, 24)
        for a in range(0, 360, 6):
            for q in (6.0, 6.8):
                t.nokta(12 + q * math.cos(math.radians(a)), 12 + q * math.sin(math.radians(a)), M[3 if a > 180 else 1])
        a = math.radians(-50 + i * 90)
        t.cizgi(12, 12, 12 + 9 * math.cos(a), 12 + 9 * math.sin(a), K[2], 2)
        x, y = 12 + 9 * math.cos(a), 12 + 9 * math.sin(a)
        t.kutu(x - 2, y - 2, 5, 5, K[1])
        t.kutu(x - 1, y - 2, 3, 3, K[4] if len(K) > 4 else K[-1])
        t.kutu(11, 11, 3, 3, M[4])
        kareler.append(t)
    return yan(kareler)


def huzme():
    """Kafadan (0, 10) yere inen basamaklı ışık; yerde 370-770 arasını tutar."""
    w, h = 790, 110
    a = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(14, w):
            ust = 10 + 94 * max(0.0, (x - 40) / 750) ** 1.9 - 6 * min(1, x / 60)
            alt = 10 + 96 * min(1.0, x / 380) + 6 * min(1, x / 60)
            if ust <= y <= alt:
                u = min(y - ust, alt - y) / max(1.0, (alt - ust) * 0.5)
                v = (0.42 * (1 - 0.72 * x / w)) * min(1, u * 1.8)
                k = math.floor(v * 16 + BAYER[y % 4, x % 4]) / 16
                a[y, x] = (255, 236, 190, int(255 * max(0, k) * 0.62))
    return Image.fromarray(a, 'RGBA')


def isik_yer():
    w, h = 440, 18
    a = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            d = math.hypot((x - w / 2) / (w / 2), (y - 9) / 9)
            v = math.floor(max(0, 1 - d) * 8 + BAYER[y % 4, x % 4]) / 8
            a[y, x] = (255, 232, 176, int(150 * min(1, v * 1.4)))
    return Image.fromarray(a, 'RGBA')


def cevir():
    """Öde düğmesinin kollu hâli: aynı çerçeve, hurda yerine çark."""
    im = ac(os.path.join(C, 'arayuz/ode.png'))
    k = im_(ac(os.path.join(C, 'yapi/projektor_kol.png'))).crop((0, 0, 24, 24)).resize((48, 48), 0)
    zemin_ = im.getpixel((13, 32))
    for i in range(2):
        for y in range(64):
            for x in range(64):
                if math.hypot(x - 32, y - 32) < 21:
                    im.putpixel((i * 64 + x, y), zemin_)
        im.alpha_composite(k, (i * 64 + 8, 8 + 2 * i))
    return im


# --- kişiler ---
def kemal():
    """Kök oyunun mühendisi: şapka yerine kır saç, kır bıyık, kahverengi sırt çantası."""
    U = os.path.join(KOK, 'assets/units/engineer')
    kir = [(92, 92, 92), (140, 140, 136), (184, 183, 176), (214, 212, 204)]
    def isle(im):
        a = np.array(im)
        for i in range(a.shape[1] // 72):
            f = a[:, i * 72:i * 72 + 72]
            def turuncu(c):
                r, g, b = (int(v) for v in c[:3])
                return r > g + 24 and g > b and r < 250 and b < 90
            tepe = next(y for y in range(72) if sum(bool(f[y, x, 3]) and turuncu(f[y, x]) for x in range(72)) >= 5)
            for y in range(tepe - 1, tepe + 7):
                for x in range(72):
                    if f[y, x, 3] and turuncu(f[y, x]):
                        v = int(f[y, x, 0])
                        f[y, x, :3] = kir[0 if v < 110 else (1 if v < 170 else (2 if v < 205 else 3))]
            for y in range(tepe + 11, tepe + 14):                          # bıyık: ağzın üstü
                ten = [x for x in range(72) if f[y, x, 3] and int(f[y, x, 0]) > 195 and int(f[y, x, 2]) > 85]
                if ten and y < tepe + 13:
                    for x in range(max(ten) - 4, max(ten) + 1):
                        f[y, x, :3] = kir[2 if y == tepe + 11 else 1]
            for y in range(72):                                            # çanta: gri mavi -> deri
                for x in range(32):
                    r, g, b = (int(v) for v in f[y, x, :3])
                    if f[y, x, 3] and b > r + 8 and y > tepe + 12:
                        k = (r + g + b) / 3
                        f[y, x, :3] = (int(k * 1.05), int(k * 0.78), int(k * 0.56))
        return Image.fromarray(a, 'RGBA')
    for ad in ('idle', 'walk', 'work'):
        yaz(isle(ac(f'{U}/engineer_{ad}.png')), f'karakter/kemal_{ad}.png')
    s = isle(ac(f'{U}/engineer_attack.png'))
    o = Image.new('RGBA', (288, 72))
    for i, k in enumerate((5, 0, 0, 0)):
        o.paste(s.crop((k * 72, 0, k * 72 + 72, 72)), (i * 72, 0))
    yaz(o, 'karakter/kemal_point.png')


def iri():
    """İri: kök oyunun iri zombisi. Işıkta koluyla gözünü kapatır: gövdesi vuruş karesinden, bacakları yürüyüşten."""
    B = os.path.join(KOK, 'assets/zombies/brute')
    for ad in ('idle', 'walk', 'attack', 'hit', 'death'):
        yaz(ac(f'{B}/brute_{ad}.png'), f'karakter/brute_{ad}.png')
    ust = ac(f'{B}/brute_attack.png').crop((96, 0, 192, 96))
    def kare(im, dy):
        a = np.array(im)
        for y in range(56, 88):
            for x in range(96):
                r, g, b = (int(v) for v in a[y, x, :3])
                if a[y, x, 3] and g > r + 5:
                    a[y, x] = (74, 68, 62, 255) if 39 <= x <= 56 and y < 84 else (0, 0, 0, 0)
        a[:60] = 0
        o = Image.fromarray(a, 'RGBA')
        g = ust.crop((0, 0, 96, 62 + dy))
        t = Image.new('RGBA', (96, 96))
        t.alpha_composite(g, (0, max(0, 1 - dy)))
        o.alpha_composite(t)
        return o
    w, d = ac(f'{B}/brute_walk.png'), ac(f'{B}/brute_idle.png')
    for ad, s, n in (('walk_goz', w, 6), ('idle_goz', d, 4)):
        o = Image.new('RGBA', (96 * n, 96))
        for i in range(n):
            o.paste(kare(s.crop((i * 96, 0, i * 96 + 96, 96)), 1 if i % 3 == 1 else 0), (i * 96, 0))
        yaz(o, f'karakter/brute_{ad}.png')


# --- hangar: Kemal'in kapısı ---
def hangar(acik):
    r = random.Random(52)
    w, h = 270, 118
    t, isik = Tuval(w, h), Tuval(w, h)
    tb = h - 1
    ka.baraka(t, 6, tb, 256, 112, HK, r, False, 0.66)
    x0, x1, y0 = 46, 222, tb - 78
    t.kutu(x0 - 4, y0 - 5, x1 - x0 + 8, 5, M[1])                           # ray
    t.kutu(x0 - 4, y0 - 5, x1 - x0 + 8, 1, M[3])
    for x in range(x0, x1):
        for y in range(y0, tb + 1):
            if acik:
                v = 0.62 - 0.45 * abs(x - 128) / 90 - 0.3 * (1 - (y - y0) / 78)
                t.nokta(x, y, ton([GO[0], GO[1], (62, 50, 38), (92, 70, 46)], max(0, v), x, y))
            else:
                k = (x - x0) % 8
                t.nokta(x, y, HK[3 if k == 0 else (1 if k == 7 else 2)] if y > y0 + 1 else HK[4])
    if acik:
        for u in (x0 - 34, x1 - 6):                                        # iki yana sürülmüş kanat
            for x in range(40):
                for y in range(y0, tb + 1):
                    t.nokta(u + x, y, HK[3 if x % 8 == 0 else (1 if x % 8 == 7 else 2)])
            paslandir(t, u, y0, 40, 78, r, 0.6)
        for q in range(3):                                                 # içeride asılı takım
            t.kutu(104 + q * 16, y0 + 10, 2, 9 + q * 3, M[2])
        t.kutu(126, y0, 2, 7, GO[0])
        t.kutu(122, y0 + 7, 10, 3, LA[2])
    else:
        paslandir(t, x0, y0, x1 - x0, 78, r, 0.6)
        akinti(t, x0, y0, x1 - x0, 50, r, 16, [P[1], P[2], HK[1]])
        m = 86
        t.kutu(m - 3, y0, 6, 79, GO[0])                                    # aralık: içeriden kaynak ışığı
        for y in range(y0 + 4, tb):
            isik.kutu(m - 1, y, 3 if y > y0 + 30 else 2, 1, LA[3] if (y // 3) % 2 else LA[2])
        t.kutu(m - 14, tb - 38, 28, 4, M[2])
        t.kutu(m - 14, tb - 38, 28, 1, M[4])
        t.kutu(m - 4, tb - 36, 8, 8, LA[1])
        t.kutu(m - 4, tb - 36, 8, 1, LA[3])
    for x in list(range(4, x0 - 4, 7)) + list(range(x1 + 6, w - 4, 7)):
        ot(t, x, tb, r.uniform(4, 11), OT[1:], r, 3, 3)
    return t, isik


# --- kontrol kapısı ---
def gecit():
    """Kulübe, inik bariyer ve üstünde içeriye bakan sönük projektör."""
    t = Tuval(150, 150)
    r = random.Random(64)
    k = ac(f'{AS}/sus_kulube.png')
    o = Image.new('RGBA', (150, 150))
    for q in range(3):
        for y in range(4, 150):
            t.nokta(30 + q, y, M[3 - q])
    paslandir(t, 28, 10, 6, 138, r, 0.55)
    for s in (0, 1):
        t.kutu(33 + s * 15, 4, 13, 11, HK[2])
        t.kutu(33 + s * 15, 4, 13, 1, HK[4])
        t.kutu(44 + s * 15, 5, 3, 9, M[3])
    t.kutu(31, 14, 32, 2, M[1])
    o.alpha_composite(im_(t))
    o.alpha_composite(k, (52, 94))
    return soldur(o, 0.62)


def eski_arac():
    """Kontrol kapısında kalan aracımız: lastikleri inmiş; camsız ve kapaksız; iskelet."""
    s = ac(os.path.join(C, 'dunya/hst_arac.png'))
    w = 150
    ks = []
    for i, k in enumerate((3, 0, 0)):
        q = s.crop((k * w, 0, k * w + w, 70))
        t = Tuval(w, 70)
        govde = q.crop((0, 0, w, 60))
        o = Image.new('RGBA', (w, 70))
        o.alpha_composite(q.crop((0, 54, w, 66)), (0, 58))
        o.alpha_composite(govde, (0, 4))
        t.a = np.array(o)
        for cx in (34, 120):                                               # yere yayılmış lastik
            if i == 2 or (i == 1 and cx == 120):
                t.kutu(cx - 8, 62, 16, 8, GO[1])
                t.kutu(cx - 11, 66, 22, 4, S_[1])
                continue
            for x in range(-13, 14):
                t.kutu(cx + x, 67 + (abs(x) > 11), 1, 3 - (abs(x) > 11), GO[1])
        if i == 2:                                                         # iskelet: saclar gitmiş
            for y in range(12, 50):
                for x in range(10, 142):
                    if t.dolu(x, y) and (x % 22 > 3) and 16 < y < 46:
                        t.sil(x, y)
            paslandir(t, 0, 0, w, 66, random.Random(5), 0.42)
        for x in range(76, 148, 5):                                        # çivili şerit
            t.nokta(x, 68, M[3])
            t.nokta(x + 1, 67, M[4])
            t.kutu(x, 69, 5, 1, GO[0])
        for x in range(4, 146, 9):
            ot(t, x, 69, 3 + x % 4, OT[1:], random.Random(x), 2, 2)
        ks.append(t)
    return yan(ks)


# --- kamyon: ölçüleri ve teker yerleri minibüsle aynı ---
def kamyon(asama, tur=0):
    r = random.Random(77)
    t = Tuval(150, 70)
    t.kutu(10, 50, 128, 5, GO[1])                                          # şasi
    t.kutu(10, 50, 128, 1, M[1])
    # açık kasa: tahta yanlık, demir dikme
    for x in range(8, 82):
        for y in range(34, 50):
            s = (y - 34) % 5
            t.nokta(x, y, G[3] if s == 0 else (G[1] if s == 4 else G[2]))
    for x in (8, 26, 44, 62, 79):
        t.kutu(x, 31, 3, 20, M[1])
        t.kutu(x, 31, 1, 20, M[3])
    paslandir(t, 8, 34, 74, 16, r, 0.68)
    # kabin
    for x in range(84, 114):
        y0 = 18 + max(0, x - 108)
        for y in range(y0, 52):
            t.nokta(x, y, ton(HK, 0.82 - 0.5 * (y - y0) / 34 - (0.2 if x == 113 else 0), x, y))
    t.kutu(83, 17, 27, 2, HK[4])
    for x in range(88, 111):                                               # cam boşluğu: içi ayrı katman
        for y in range(23 + max(0, x - 108), 36):
            t.sil(x, y)
    t.kutu(99, 37, 1, 15, HK[0])
    t.kutu(102, 41, 5, 1, M[4])
    if asama >= 3:                                                         # cam: iki parıltı çizgisi
        for k in range(12):
            t.nokta(103 - k * 0.6, 24 + k, (150, 170, 172))
            t.nokta(107 - k * 0.6, 24 + k, (112, 132, 136))
    # burun
    for x in range(114, 143):
        y0 = 35 + (x - 114) * 0.12
        for y in range(int(y0), 52):
            if asama < 2 and y < 47 and 117 < x < 139:                     # açık motor bölmesi
                t.nokta(x, y, GO[0] if (x + y) % 5 else M[1])
                continue
            t.nokta(x, y, ton(HK, 0.86 - 0.6 * (y - y0) / 17, x, y))
    if asama < 2:                                                          # kalkık kaput
        t.cizgi(116, 35, 128, 14, HK[3], 3)
        t.cizgi(117, 35, 129, 14, HK[1])
    else:
        for x in range(120, 138, 4):
            t.kutu(x, 41, 2, 6, HK[0])
    t.kutu(141, 38, 3, 13, M[1])
    t.kutu(139, 51, 8, 4, M[2])
    t.kutu(139, 51, 8, 1, M[4])
    if asama >= 3:
        t.kutu(143, 42, 4, 6, LA[2])
        t.kutu(143, 42, 4, 1, LA[3])
    else:
        t.kutu(143, 42, 3, 6, GO[0])
    paslandir(t, 84, 18, 60, 33, r, 0.7)
    t.kutu(16, 55, 4, 5, GO[1])
    # tekerler
    for cx in (34, 120):
        for a in range(-14, 15):
            t.kutu(cx + a, 50 - round(math.sqrt(max(0, 196 - a * a)) * 0.35), 1, 2, HK[1])
        if cx == 120 and asama < 1:
            t.kutu(cx - 9, 60, 18, 5, G[2])                                # takoz
            t.kutu(cx - 11, 65, 22, 5, G[1])
            t.kutu(cx - 9, 60, 18, 1, G[4])
            t.kutu(cx - 2, 53, 5, 7, M[1])
            continue
        for y in range(-11, 12):
            for x in range(-11, 12):
                d = math.hypot(x, y)
                if d < 11:
                    c = GO[0] if d > 9.4 else GO[1]
                    if d > 9.4 and int(math.degrees(math.atan2(y, x)) + 360 + tur * 15) % 30 < 12:
                        c = GO[2]
                    if d < 5.6:
                        c = HK[2 if x + y < 0 else 1]
                        if abs(x) < 1 or abs(y) < 1 if tur == 0 else abs(abs(x) - abs(y)) < 1:
                            c = M[3]
                    t.nokta(cx + x, 59 + y, c)
    return t


def kamyon_ic():
    t = Tuval(150, 70)
    t.kutu(87, 22, 25, 15, GO[0])
    t.kutu(87, 33, 25, 4, GO[1])
    t.kutu(10, 48, 70, 3, GO[0])
    return t


def kamyon_isik():
    t = Tuval(150, 70)
    t.kutu(143, 42, 4, 6, LA[3])
    return t


# --- iki fıçılı araba ---
def fici2():
    im = ac(os.path.join(C, 'dunya/fici_araba.png'))
    o = Image.new('RGBA', im.size)
    for i in (0, 48):
        k = im.crop((i, 0, i + 48, 40))
        f = k.crop((19, 0, 38, 26))
        o.alpha_composite(f, (i + 4, 2))                                   # öndekinin arkasında, bir parmak aşağıda
        o.alpha_composite(k, (i, 0))
    return o


# --- yer altı kapısı: ölçüsü ve ağzının ortası öteki yuvalarınkiyle aynı ---
CX, YW, YH = ye.YUVA_CX, ye.YUVA_W, ye.YUVA_H


def amblem(t, x, y, b, c):
    for a in range(0, 360, 5):
        t.nokta(round(x + b * math.cos(math.radians(a))), round(y + b * math.sin(math.radians(a))), c)
    for k in range(int(b * 1.2)):
        for s in (-1, 1):
            t.nokta(round(x + s * k * 0.5), round(y - b * 0.6 + k), c)
    t.kutu(x - b * 0.4, y + 1, b * 0.8, 1, c)


def kapi(faz):
    """Toprağa gömülü beton ağız; yarı açık çelik kapı."""
    r = random.Random(91)
    t = Tuval(YW, YH)
    tb = YH - 1
    n = gurultu(YW, YH, 12, r)
    for x in range(4, YW - 4):                                             # toprak sırt
        u = 1 - abs(x - 125) / 122
        yuk = 92 * math.sin(min(1, u * 1.25) * math.pi / 2) ** 1.3 + 7 * (n[3, x] - 0.5)
        for k in range(int(yuk)):
            t.nokta(x, tb - k, ton([T[0], T[1], T[2], OT[1], OT[2]], 0.28 + 0.5 * k / 92 + (n[k, x] - 0.5) * 0.5 - 0.15 * x / YW, x, k))
    yar, yuk = 40, 66
    for x in range(CX - yar - 24, CX + yar + 24):                          # beton çerçeve
        for y in range(tb - yuk - 20, tb + 1):
            v = 0.86 - 0.35 * (x - CX + yar + 24) / 128 - 0.35 * (y - tb + yuk + 20) / 90 + (n[y % YH, x] - 0.5) * 0.22
            t.nokta(x, y, ton(BT, max(0, min(1, v)), x, y))
    t.kutu(CX - yar - 26, tb - yuk - 23, 2 * yar + 52, 4, BT[4])
    t.kutu(CX - yar - 26, tb - yuk - 19, 2 * yar + 52, 1, BT[0])
    akinti(t, CX - yar - 24, tb - yuk - 18, 2 * yar + 48, 50, r, 18, [BT[1], P[1], BT[0]])
    amblem(t, CX, tb - yuk - 9, 6, BT[0])
    for x in range(CX - yar, CX + yar):                                    # karanlık ağız
        for y in range(tb - yuk, tb + 1):
            v = (tb - y) / yuk
            t.nokta(x, y, ton([GO[0], GO[1], S_[0], S_[1]], 0.75 - v * 2.6, x, y) if v < 0.28 else GO[0])
    for x in range(26):                                                    # aralık kalmış ağır kanat
        for y in range(tb - yuk + 1, tb + 1):
            c = ton(M[:4], 0.82 - 0.5 * x / 26, x, y)
            if (tb - y) % 22 < 2 or x in (0, 25):
                c = M[1]
            t.nokta(CX + yar - 26 + x, y, c)
    paslandir(t, CX + yar - 26, tb - yuk, 26, yuk, r, 0.6)
    for y in range(tb - 14, tb + 1):                                       # solmuş uyarı şeridi
        for x in range(CX - yar - 8, CX - yar):
            t.nokta(x, y, (142, 118, 62) if (x + y) // 5 % 2 else GO[1])
        for x in range(CX + yar, CX + yar + 8):
            t.nokta(x, y, (142, 118, 62) if (x + y) // 5 % 2 else GO[1])
    for _ in range(40):                                                    # sürünme izi
        x = CX + r.gauss(0, 44)
        t.cizgi(x, tb - r.randint(0, 2), x + r.randint(4, 12), tb - r.randint(0, 2), (54, 36, 36) if r.random() < 0.4 else S_[0])
    for x in (30, 46, 214, 226):
        tas(t, x, tb + 1, r.randint(9, 16), r.randint(6, 12), r, BT)
    for x in range(4, YW - 4, 7):
        if abs(x - CX) > yar + 14:
            ot(t, x, tb, r.uniform(4, 10), OT[:4], r, 3, 3)
    return t


def kapi_acik():
    """Patlamadan sonra: beton çökmüş, ardında ikinci, sağlam bir kapı ve üstünde bütün amblem."""
    t = kapi(0)
    r = random.Random(23)
    tb = YH - 1
    n = gurultu(YW, YH, 7, r)
    for y in range(YH):
        g = 47 + (YH - y) * 0.13 + 9 * (n[y, 40] - 0.5) + 3 * math.sin(y * 0.4)
        for x in range(YW):
            if abs(x - CX) < g:
                t.a[y, x] = 0
        for i in range(4):
            for x in (int(CX - g) - i, int(CX + g) + i):
                if t.dolu(x, y):
                    t.nokta(x, y, GO[min(2, i)])
    x0, x1, y0 = CX - 36, CX + 36, tb - 76
    for x in range(x0 - 12, x1 + 12):                                      # geride kalan ikinci duvar
        for y in range(y0 - 10, tb + 1):
            t.nokta(x, y, ton(BT, 0.42 - 0.2 * (y - y0) / 76 + (n[y, x] - 0.5) * 0.2, x, y))
    for x in range(x0, x1):
        for y in range(y0, tb + 1):
            v = 0.62 - 0.3 * abs(x - CX) / 36
            c = ton(M[:4], v, x, y)
            if x == CX or (y - y0) % 25 < 2:
                c = M[0]
            t.nokta(x, y, c)
    for y in range(y0 + 8, tb, 25):
        for x in (x0 + 4, x1 - 7):
            t.kutu(x, y, 3, 3, M[4])
    for b in (14, 15):
        amblem(t, CX, tb - 44, b, LA[1])
    for x in list(range(CX - 66, CX - 34, 8)) + list(range(CX + 34, CX + 70, 8)) + [CX - 20, CX + 12]:
        tas(t, x, YH, r.randint(10, 18), r.randint(6, 15), r, BT)
    for a, u in ((-50, -1), (52, 1)):
        for k in range(3):
            t.cizgi(CX + a, YH - 44 - k * 14, CX + a - u * r.randint(9, 16), YH - 50 - k * 14 - r.randint(0, 6), P[2])
    return t


def direk(yanik):
    """Kapıya bakan eski projektör direği; `yanik` yalnız ışığı verir."""
    t = Tuval(210, 130)
    if not yanik:
        r = random.Random(12)
        for y in range(16, 130):
            for q in range(4):
                t.nokta(30 + q, y, M[[3, 2, 2, 1][q]])
        paslandir(t, 28, 16, 8, 114, r, 0.52)
        for y in (6, 20):
            t.kutu(26, y, 16, 11, HK[2])
            t.kutu(26, y, 16, 1, HK[4])
            t.kutu(41, y + 1, 3, 9, M[3])
            paslandir(t, 26, y, 16, 11, r, 0.6)
        for x in range(20, 48, 6):
            ot(t, x, 129, r.uniform(4, 9), OT[1:], r, 3, 3)
        return im_(t)
    a = np.zeros((130, 210, 4), np.uint8)
    for x in range(44, 210):
        ust = 8 + (x - 44) * 0.22
        alt = 28 + (x - 44) * 0.75
        for y in range(int(ust), min(130, int(alt))):
            v = 0.5 * (1 - (x - 44) / 190)
            k = math.floor(v * 8 + BAYER[y % 4, x % 4]) / 8
            a[y, x] = (255, 236, 190, int(150 * k))
    for y in (6, 20):
        a[y + 1:y + 10, 41:46] = (255, 246, 214, 255)
    return Image.fromarray(a, 'RGBA')


def agaclar():
    for ad, b, en, tohum in (('a', 146, 0.21, 3), ('b', 128, 0.23, 9), ('c', 150, 0.18, 14), ('d', 112, 0.25, 22), ('e', 138, 0.2, 31)):
        t = Tuval(128, 150)
        r = random.Random(tohum)
        cam(t, 64, 149, b - 3, CM + [(62, 78, 60)], r, en)
        for x in range(48, 82, 7):
            ot(t, x, 149, r.uniform(3, 7), OT[1:], r, 3, 3)
        kutuk = ac(os.path.join(C, 'dunya/hst_agac_a.png')).crop((128, 0, 256, 150))
        k = Tuval(128, 150)
        k.a = np.array(kutuk)
        yaz(yan([t, k]), f'dunya/knt_agac_{ad}.png')


def main():
    yaz(soldur(uzak(), 0.4, (0.95, 1.0, 1.03)), 'ortam_kontrol/uzak.png')
    yaz(soldur(orman_uzak(), 0.55, (0.92, 1.0, 1.0)), 'ortam_kontrol/orman_uzak.png')
    yaz(soldur(orman_orta(), 0.6, (0.92, 1.0, 1.0)), 'ortam_kontrol/orman_orta.png')
    yaz(orman_yakin(), 'ortam_kontrol/orman_yakin.png')
    yaz(zemin(), 'ortam_kontrol/zemin.png')
    yaz(hs.zemin_ot(), 'ortam_kontrol/zemin_ot.png')
    yaz(soldur(ac(os.path.join(C, 'ortam/on_plan.png')), 0.3), 'ortam_kontrol/on_plan.png')
    g = uyarla(ka, 'gecis', ('((84, 140, 7, K), (330, 158, 8, None), (258, 174, 8, A_))', '((330, 158, 8, None),)'), (', K[:4])', ', O[:4])'))()
    yaz(soldur(g, 0.6, (0.92, 1.0, 1.0)), 'dunya/knt_gecis.png')
    agaclar()
    for a, b in (('sus_beton', 'knt_beton'), ('sus_kum', 'knt_kum'), ('kaynak_yakit_b', 'knt_romork'), ('kaynak_metal_a', 'knt_hurdalik')):
        yaz(soldur(ac(f'{AS}/{a}.png'), 0.72), f'dunya/{b}.png')
    for ad in ('iskelet', 'kulube', 'konak', 'yikinti'):
        yaz(ev(ad), f'yapi/knt_{ad}.png')
    for ad in ('kulube_isik', 'konak_isik'):
        yaz(ac(os.path.join(C, f'yapi/hst_{ad}.png')), f'yapi/knt_{ad}.png')
    yaz(projektor(), 'yapi/projektor.png')
    yaz(kafa(), 'yapi/projektor_kafa.png')
    yaz(kol(), 'yapi/projektor_kol.png')
    yaz(huzme(), 'efekt/huzme.png')
    yaz(isik_yer(), 'efekt/isik_yer.png')
    yaz(cevir(), 'arayuz/cevir.png')
    kemal()
    iri()
    t, i = hangar(False)
    yaz(t, 'dunya/knt_kapi.png')
    yaz(i, 'dunya/knt_kapi_isik.png')
    yaz(hangar(True)[0], 'dunya/knt_kapi_acik.png')
    yaz(gecit(), 'dunya/knt_gecit.png')
    yaz(eski_arac(), 'dunya/knt_eski_arac.png')
    yaz(yan([kamyon(a, q) for a, q in ((0, 0), (1, 0), (2, 0), (3, 0), (3, 1))]), 'dunya/knt_arac.png')
    yaz(kamyon_ic(), 'dunya/knt_arac_ic.png')
    yaz(kamyon_isik(), 'dunya/knt_arac_isik.png')
    yaz(fici2(), 'dunya/fici_araba2.png')
    yaz(yan([kapi(0), kapi(1)]), 'dunya/knt_yuva.png')
    yaz(kapi_acik(), 'dunya/knt_yuva_acik.png')
    yaz(ye.yuva_goz(), 'dunya/knt_yuva_goz.png')
    yaz(yan([olaylar.yuva_uyan(k, 60, 60, 30) for k in range(7)]), 'dunya/knt_yuva_uyan.png')
    yaz(direk(False), 'dunya/knt_direk.png')
    yaz(direk(True), 'dunya/knt_direk_isik.png')


if __name__ == '__main__':
    main()
