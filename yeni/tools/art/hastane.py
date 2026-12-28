#!/usr/bin/env python3
"""2. bölgenin (Hastane) çizimleri: arka plan katmanları, kapı evi, revir, yatanlar, hastane kanadı, acil rampası, araç.
Kullanım: python3 yeni/tools/art/hastane.py      (çıktı: yeni/assets/; önce `cizim.py` çalışmış olmalı)
Kök dosyalar yalnız okunur. Dil `yerlesim.py` ile aynıdır; fark malzemededir: soluk sıva, arduvaz, demir, yapraksız ağaç."""
import importlib.util
import inspect
import math
import os
import random
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw

BURASI = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.normpath(os.path.join(BURASI, '../../..'))
C = os.path.join(KOK, 'yeni/assets')
H = os.path.join(KOK, 'assets/environment/hastane/ortam')
sys.dont_write_bytecode = True
sys.path[:0] = [BURASI, os.path.join(KOK, 'tools/art/ortam')]
import olaylar  # noqa: E402
import yerlesim as ye  # noqa: E402
from cizim import yan, yaz  # noqa: E402
from ortam_cizim import AILE, BAYER, W, Tuval, agac, gurultu, ot, tas, tek, uc_kare  # noqa: E402,F401
from yapi_cizim import siva, ton  # noqa: E402

_s = importlib.util.spec_from_file_location('kok_hastane', os.path.join(KOK, 'tools/art/ortam/hastane.py'))
kh = importlib.util.module_from_spec(_s)
_s.loader.exec_module(kh)
import baslangic  # noqa: E402

G, K, A_, O, T, S_, M, P, GO, LA, KU = (AILE[k] for k in (
    'govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba', 'kumas'))
B = [(66, 72, 74), (112, 120, 120), (156, 163, 159), (196, 201, 193), (228, 230, 220)]      # soluk sıva
AR = [(26, 30, 36), (42, 49, 57), (60, 70, 79), (84, 96, 104), (116, 129, 134)]             # arduvaz çatı
YS = [(43, 58, 57), (66, 88, 90), (100, 128, 124), (144, 166, 156)]                         # solmuş hastane yeşili
DG = [(28, 27, 28), (46, 44, 44), (68, 65, 62), (92, 88, 83), (124, 119, 110)]              # ıslak çıplak gövde
OT = [(34, 38, 32), (50, 56, 45), (72, 78, 60), (98, 103, 80), (128, 131, 104)]             # sararmamış, donuk ot
KIZIL = [(122, 44, 46), (176, 66, 62)]


def ac(yol):
    return Image.open(yol).convert('RGBA')


def al(kaynak, yol):
    os.makedirs(os.path.dirname(os.path.join(C, yol)), exist_ok=True)
    shutil.copyfile(kaynak, os.path.join(C, yol))


def soldur(im, doy=0.42, renk=(0.93, 1.0, 1.04), k=0.94):
    """Rengi çekilmiş, hafif soğuk kopya: sonbahar kızılı bu bölgede yok."""
    if isinstance(im, Tuval):
        im = Image.fromarray(im.a, 'RGBA')
    a = np.array(im).astype(float)
    g = a[..., :3] @ np.array([0.35, 0.5, 0.15])
    a[..., :3] = np.clip((g[..., None] + (a[..., :3] - g[..., None]) * doy) * np.array(renk) * k, 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def uyarla(modul, ad, *degis):
    s = inspect.getsource(getattr(modul, ad))
    for a, b in degis:
        assert a in s, (ad, a)
        s = s.replace(a, b)
    d = dict(vars(modul))
    exec(s, d)
    return d[ad]


def arti(t, x, y, b, c):
    kh.arti(t, x, y, b, c)


# --- arka plan ---
def bulut():
    """Gökyüzünü kapatan alçak bulut: üstü dolu, altı yatay uzayan yumuşak kütleler."""
    r = random.Random(601)
    h = 144

    def yatik(olcek, kat):                                                 # yatayda `kat` kez uzatılmış, iki ucu birleşen gürültü
        n = gurultu(W // kat, h, olcek, r, True)
        x = np.arange(W) / kat
        return np.stack([np.interp(x, np.arange(W // kat + 1), np.append(q, q[0])) for q in n])
    n, n2 = yatik(34, 4), yatik(11, 4)
    t = Tuval(W, h, True)
    for y in range(h):
        for x in range(W):
            v = 1.06 - y / h * 1.0 + (n[y, x] - 0.5) * 0.75 + (n2[y, x] - 0.5) * 0.22
            if v < 0.42 + 0.30 * (BAYER[y % 4, x % 4] - 0.5):
                continue
            i = 0.72 - (v - 0.42) * 0.62 + (n2[y, x] - 0.5) * 0.35 + (n[y, x] - 0.5) * 0.3
            t.nokta(x, y, ton([(120, 130, 138), (140, 149, 155), (160, 168, 171), (182, 187, 187)], max(0, min(1, i)), x, y))
    return t


def orman_uzak():
    return uyarla(kh, 'semt', ('z < 0.3:', 'z < 0.16:'), ('z < 0.75:', 'z < 0.0:'), ('P[1] if k < 12 else P[2]', 'S_[1] if k < 12 else S_[2]'))()


def orman_orta():
    """Hastanenin kendisi: çevresinde yapraksız ağaç, dibinde donuk çalı."""
    return uyarla(kh, 'bina', ('(50, 142, 7, A_), (128, 118, 5, None), (660, 152, 7, O), (724, 122, 5, K), (900, 156, 8, None), (972, 120, 5, A_)',
                               '(60, 142, 7, None), (128, 108, 5, None), (690, 152, 7, None), (912, 156, 8, None)'),
                  ('((800, 100), (826, 78), (1010, 84))', '((800, 100), (826, 78))'),
                  ('[A_[0], A_[1], A_[2]]', '[O[0], O[1], O[2]]'), ('O[2], K[2]]', 'O[2]]'),
                  ('((214, 40, 30), (222, 78, 24), (438, 60, 20), (520, 70, 40), (560, 50, 30))', '((222, 60, 24), (560, 50, 30))'))()


def parmaklik(t, x0, x1, taban, h, r, bosluk=()):
    """Demir parmaklık: ince çubuk, sivri uç, iki kuşak, sıvalı ayaklar; `bosluk` arasındaki çubuklar yatmış ya da kopmuş."""
    for i, x in enumerate(range(x0 + 6, x1 - 2, 7)):
        egik = bosluk and bosluk[0] < x < bosluk[1]
        if egik and i % 2:
            continue
        for k in range(3, h):
            t.nokta(x + (k * 0.22 if egik else 0), taban - k, M[1])
        t.kutu(x - 1 + (h * 0.22 if egik else 0), taban - h + 3, 3, 1, M[1])
    for k in (8, h - 8):
        for x in range(x0, x1):
            if not (bosluk and bosluk[0] + 6 < x < bosluk[1] - 4 and k > 10):
                t.nokta(x, taban - k, M[2])
                t.nokta(x, taban - k + 1, M[0])
    for x in (x0 - 5, x1 - 5):
        for k in range(h + 5):
            for q in range(11):
                t.nokta(x + q, taban - k, ton(B, 0.72 - 0.42 * q / 11 - (0.2 if k < 7 else 0), x + q, k))
        t.kutu(x - 1, taban - h - 6, 13, 3, B[4])
        t.kutu(x - 1, taban - h - 3, 13, 1, B[0])


def orman_yakin():
    """Oyun düzleminin arkası: çıplak ağaç kümeleri, aralarda bahçe parmaklığı. Açıklık yerleşimin, aracın ve yuvanın arkasında."""
    r = random.Random(612)
    w, h = 2048, 250
    t = Tuval(w, h, True)
    taban = h - 10
    for x, b, k in ((604, 176, 9), (668, 120, 5), (1150, 184, 10), (1216, 132, 5), (1640, 158, 8)):
        agac(t, x, taban, b, k, random.Random(x), None, 0, DG)
    parmaklik(t, 742, 1010, taban, 46, r, (860, 902))
    parmaklik(t, 1330, 1560, taban, 46, r)
    for x in range(0, w, 3):
        if r.random() < 0.8:
            ot(t, x, taban + 3, r.uniform(4, 11), OT[:4], r, 4, 4)
    for x in range(w):
        for y in range(taban + 1, h):
            t.nokta(x, y, OT[0])
    return t


def zemin():
    """Islak yol: toprağın üstünde uzun beton döşeme parçaları, derzinden donuk ot."""
    t = baslangic.zemin()
    t.a = np.array(soldur(t, 0.34, (0.95, 1.0, 1.05), 0.9))
    r = random.Random(633)
    yuz = [int((t.a[:, x, 3] > 0).argmax()) for x in range(W)]
    kh.kaplama(t, r, yuz, ((20, 372), (430, 700), (738, 1000)), [(44, 50, 53), (66, 73, 75), (90, 98, 98), (116, 124, 121), (146, 153, 147)], 7, 34)
    for x in range(W):                                                     # ıslaklık: üstte ara ara tek piksellik açık çizgi
        if math.sin(x * 0.11) + math.sin(x * 0.037 + 2) > 1.15:
            t.nokta(x, yuz[x] + 1, (168, 178, 178))
    return t


def zemin_ot():
    r = random.Random(634)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 60, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.4) * 0.6:
            ot(t, x, 11, r.uniform(3, 7), OT[1:5], r, 3, 2)
    return t


def agaclar():
    baslangic.kertik = lambda *a: None
    baslangic.yigin = lambda *a: None
    for ad, w, h, tohum in (('a', 128, 150, 705), ('b', 132, 138, 733), ('c', 116, 128, 105), ('d', 148, 156, 747), ('e', 124, 150, 233)):
        f = baslangic.odun_kuru(4, None)
        yaz(soldur(yan([tek(w, h, lambda t, r, i=i: f(t, r, i), tohum + i) for i in (0, 2)]), 0.22, (0.94, 0.98, 1.05), 0.8), f'dunya/hst_agac_{ad}.png')


def gecis():
    return uyarla(kh, 'gecis', ('(92, 146, 7, A_), (206, 178, 9, None), (326, 152, 8, O)', '(92, 146, 7, None), (206, 178, 9, None), (326, 152, 8, None)'),
                  (', A_[:4])', ', O[:4])'))()


# --- kapı evi: hastanenin yarım kalmış kapı binası; ölçüleri 1. bölgenin karargâhıyla aynı ---
def sivali(t, x0, x1, y0, y1, r, dokuk=0.80):
    """`tomruk_duvar`ın yerine geçen sıvalı duvar: dökülen yerinden tuğla görünür, köşesinde kesme taş."""
    d = Tuval(x1 - x0, y1 - y0)
    siva(d, 0, y1 - y0, lambda q: y1 - y0, x1 - x0, r, B, dokuk, [(112, 72, 62), (98, 62, 56), (84, 54, 50)])
    t.koy(d, x0, y0)
    for s in range((y1 - y0) // 8):
        for u in (x0 - 3, x1 - 5):
            t.kutu(u + s % 2, y0 + s * 8, 8 - s % 2, 7, B[2])
            t.kutu(u + s % 2, y0 + s * 8, 8 - s % 2, 1, B[4])
            t.kutu(u + s % 2, y0 + s * 8 + 7, 8, 1, B[0])


def arduvaz(t, tepe, x0, x1, kal, r, yosun=0.56):
    for x in range(x0, x1):
        y0 = int(tepe(x))
        for k in range(kal):
            s = (k + (x // 6) % 2 * 2) % 4
            c = AR[4] if k == 0 else AR[[3, 2, 2, 1][s]]
            if x % 6 == 0 and k:
                c = AR[1]
            t.nokta(x, y0 + k, AR[0] if k > kal - 3 else c)


def yamali(islev, *degis):
    """Karargâh çizimini aynı ölçüyle, malzemesi değişmiş olarak çalıştırır."""
    s = inspect.getsource(getattr(ye, islev))
    for a, b in degis:
        assert a in s, (islev, a)
        s = s.replace(a, b)
    d = dict(vars(ye))
    d.update(tomruk_duvar=sivali, cati=arduvaz, B=B, AR=AR, O=OT)
    exec(s, d)
    return d[islev]


def ev_iskelet():
    """Kaba inşaat: iki taş ayak, yıkık beyaz duvar, üstünde yeni konmuş çıplak çatı kirişleri."""
    t = yamali('iskelet', ('direk(t, x, 42, tb, 6)', 'tas_orgu(t, x - 3, x + 9, 46, tb, r)'))()
    r = random.Random(9)
    for x in range(20, 62):                                                # yıkığın tepesi tırtıklı
        for y in range(70, 78 + int(3 * math.sin(x * 0.9)) + (x - 20) // 9):
            t.sil(x, y) if tuple(int(v) for v in t.a[y, x, :3]) in B else None
    for x in (30, 46, 92, 102):
        tas(t, x, 99, r.randint(7, 11), r.randint(4, 7), r, B)
    return t


def ev_kulube():
    """Karargâh 1: tek katlı kapı evi. Kapı, pencere ve fener 1. bölgenin kulübesiyle aynı yerde."""
    r = random.Random(17)
    w, h = 130, 100
    t, isik = Tuval(w, h), Tuval(w, h)
    tb = h - 1
    def tepe(x):
        return 12 + 26 * (abs(x - w / 2) / (w / 2)) ** 1.05
    ye.tas_orgu(t, 98, 108, 4, 40, r)                                      # baca
    t.kutu(96, 2, 14, 3, S_[3])
    for x in range(14, 117):                                               # kalkan
        for y in range(int(tepe(x)) + 8, 48):
            t.nokta(x, y, ton(B, 0.62 - 0.2 * x / w, x, y))
    sivali(t, 13, 118, 44, tb - 4, r)
    t.kutu(10, tb - 5, 111, 6, S_[1])
    for x in range(10, 120, 9):
        t.kutu(x, tb - 5, 8, 4, S_[2])
        t.kutu(x, tb - 5, 7, 1, S_[3])
    arduvaz(t, tepe, 2, w - 2, 12, r)
    for y in range(47, 52):                                                # saçak gölgesi
        for x in range(13, 118):
            if y < tepe(x) + 16:
                t.nokta(x, y, B[1])
    for a in range(0, 360, 6):                                             # kalkanda yuvarlak pencere
        x, y = 65 + 6 * math.cos(math.radians(a)), 33 + 6 * math.sin(math.radians(a))
        t.nokta(round(x), round(y), B[0])
    for yy in range(-5, 6):
        for xx in range(-5, 6):
            if math.hypot(xx, yy) < 5.6:
                t.nokta(65 + xx, 33 + yy, B[1] if xx == 0 or yy == 0 else ye.CAM[0])
                if xx and yy:
                    isik.nokta(65 + xx, 33 + yy, LA[2] if yy > 0 else LA[3])
    ye.pencere(t, isik, 29, 60, 16, 12)
    parmak(t, 29, 60, 16, 12)
    kx = 66
    t.kutu(kx - 3, 54, 26, tb - 57, B[0])
    t.kutu(kx - 3, 54, 26, 1, B[4])
    t.kutu(kx - 2, 56, 24, tb - 59, YS[0])
    for x in range(20):
        t.kutu(kx + x, 58, 1, tb - 61, YS[1] if x % 7 == 6 else YS[2 if x % 7 else 3])
    for y in (66, 84):
        t.kutu(kx, y, 20, 2, M[1])
        t.kutu(kx, y, 20, 1, M[2])
    t.kutu(kx + 16, 74, 2, 3, LA[1])
    t.kutu(kx - 4, tb - 4, 28, 2, S_[3])
    t.kutu(kx - 6, tb - 2, 32, 2, S_[2])
    t.kutu(kx + 25, 60, 4, 1, GO[0])
    t.kutu(kx + 27, 61, 3, 5, KU[2])
    t.nokta(kx + 28, 63, KU[3])
    isik.kutu(kx + 27, 61, 3, 5, LA[2])
    for x in list(range(4, 60, 9)) + list(range(98, 126, 8)):
        ot(t, x, tb, r.uniform(3, 8), OT[1:5], r, 3, 3)
    return t, isik


def parmak(t, x, y, w, h):
    """Pencere demiri."""
    for q in range(1, w, 4):
        t.kutu(x + q, y - 1, 1, h + 2, M[0])
    t.kutu(x - 1, y + h // 2, w + 2, 1, M[1])


def ev_konak():
    """Karargâh 2: ikinci kat ve saçak; taş alt kat, sıvalı üst kat, kapıda soluk artı."""
    t, i = yamali('konak', ('t.nokta(x, y, G[[2, 1, 1, 1, 0][x % 5]])', 't.nokta(x, y, B[2 if (x + y) % 2 and x < w / 2 else 1 if y > 60 or x > w * 0.7 else 2])'),
                  ('in (G[2], G[3])', 'in B[1:]'), ('t.nokta(x, y, G[1])\n    # kapı', 't.nokta(x, y, B[1])\n    # kapı'),
                  ('G[1] if x % 5 == 4 or x == 12 else G[3 if x % 5 == 0 else 2]', '(43, 58, 57) if x == 12 else ((66, 88, 90) if x % 6 == 5 else (100, 128, 124))'))()
    for x, y in ((40, 106), (126, 106)):
        parmak(t, x, y, 18, 15)
    return t, i


# --- revir ---
RW, RH = 136, 74
YATAK = (45, 92)                                                           # iki yatağın ortası (çizimde); oyunda -23 ve +24


def karyola(t, cx, tb, carsaf=True):
    """Demir karyola: iki başlık, yaylı kasa, şilte, yastık."""
    x0 = cx - 20
    for x, h in ((x0, 21), (x0 + 39, 16)):
        t.kutu(x, tb - h, 2, h, M[3])
        t.kutu(x + 1, tb - h, 1, h, M[1])
        t.nokta(x, tb - h - 1, M[5])
    for k in (18, 14):
        t.kutu(x0, tb - k, 3, 1, M[4])
    t.kutu(x0, tb - 7, 41, 2, M[3])
    t.kutu(x0, tb - 5, 41, 1, M[0])
    if carsaf:
        t.kutu(x0 + 2, tb - 11, 37, 4, B[3])
        t.kutu(x0 + 2, tb - 11, 37, 1, B[4])
        t.kutu(x0 + 2, tb - 8, 37, 1, B[1])
        t.kutu(x0 + 3, tb - 14, 9, 3, B[4])
        t.kutu(x0 + 3, tb - 12, 9, 1, B[2])
        for x in range(x0 + 16, x0 + 38, 1):                               # sarkan battaniye ucu
            t.kutu(x, tb - 8, 1, 3 + (x % 5 == 0), YS[1 if x % 5 else 0])
    else:
        for x in range(x0 + 3, x0 + 39, 4):
            t.nokta(x, tb - 8, M[2])
            t.nokta(x + 2, tb - 9, M[2])


def bileklik(t, x, y, uzun=7):
    """Hasta bilekliği: ince beyaz şerit, ucunda aracın kapısındaki amblem, burada bütün."""
    t.kutu(x, y, 1, uzun, B[4])
    for a, b in ((-1, 0), (0, -1), (1, 0), (-2, 1), (2, 1), (-2, 2), (2, 2), (-1, 3), (0, 3), (1, 3), (0, 1)):
        t.nokta(x + a, y + uzun + b + 1, KIZIL[1])
    t.nokta(x, y + uzun + 3, B[4])


def revir_kaba():
    """İnşaatı: kazıklar, kirişler, serilmemiş bez topu, bir boş karyola."""
    r = random.Random(3)
    t = Tuval(RW, RH)
    tb = RH - 1
    karyola(t, YATAK[0], tb, False)
    for x, h in ((8, 58), (66, 64), (124, 52)):
        ye.direk(t, x, tb - h, tb, 4)
    ye.kiris(t, 2, tb - 56, 68, tb - 65, 4)
    ye.kiris(t, 66, tb - 65, 134, tb - 53, 4)
    ye.kiris(t, 10, tb - 40, 30, tb - 58, 3)
    ye.kiris(t, 126, tb - 36, 108, tb - 55, 3)
    for y in range(9):                                                     # serilmeyi bekleyen bez topu ve kalaslar
        for x in range(26):
            if y in (0, 8) and x in (0, 25):
                continue
            t.nokta(80 + x, tb - 9 + y, B[max(0, 4 - y // 2)] if x < 22 else B[1 if (x + y) % 3 else 3])
    for k in range(3):
        t.kutu(76, tb - 13 - k * 0 + k, 34, 1, G[4 - k])
    for x in (12, 60, 120):
        ot(t, x, tb, 6, OT[1:5], r, 4, 4)
    return t


def revir():
    """Önü açık revir: bez çatı, soluk perde duvar, iki yatak, ortada lamba, sağ direkte bileklik."""
    r = random.Random(4)
    t, isik = Tuval(RW, RH), Tuval(RW, RH)
    tb = RH - 1
    def ust(x):
        return tb - 57 - 8 * (1 - abs(x - 68) / 68) + 1.6 * math.sin(x * 0.18)
    for x in range(9, 127):                                                # arka perde: dikey kat, ortada soluk artı
        kat = (x - 9) % 12
        for y in range(int(ust(x)) + 5, tb - 1):
            v = 0.50 - 0.16 * (kat > 8) + 0.10 * (kat < 2) - 0.22 * (y < ust(x) + 16) - 0.10 * (y > tb - 14)
            t.nokta(x, y, ton(B, v, x, y))
    arti(t, 60, tb - 46, 15, YS[1])
    t.kutu(10, tb - 2, 116, 3, G[1])                                       # tahta döşeme
    t.kutu(10, tb - 2, 116, 1, G[3])
    for x in range(18, 124, 13):
        t.nokta(x, tb - 2, G[1])
    for cx in YATAK:
        karyola(t, cx, tb - 1)
    for x, h in ((5, 56), (127, 54)):
        ye.direk(t, x, tb - h, tb + 1, 4)
    for x in range(0, RW):                                                 # çatı bezi: açık üst, koyu etek, fistolu kenar
        y0 = int(ust(x))
        kal = 9 + (2 if (x // 5) % 2 else 0)
        for k in range(kal):
            v = 0.98 if k == 0 else 0.86 - 0.05 * k - 0.12 * x / RW - (0.18 if x % 27 == 0 else 0)
            t.nokta(x, y0 + k, ton(B, max(0, v), x, y0 + k) if k < kal - 1 else B[0])
    for x in range(0, RW, 27):
        t.kutu(x, int(ust(x)) + 6, 2, 3, YS[1])
    t.kutu(68, tb - 50, 1, 8, M[1])                                        # asılı lamba
    t.kutu(65, tb - 43, 7, 1, M[2])
    t.kutu(66, tb - 42, 5, 4, KU[2])
    isik.kutu(66, tb - 42, 5, 4, LA[3])
    bileklik(t, 123, tb - 40)
    for x in (2, 133, 108):
        ot(t, x, tb, 5, OT[1:5], r, 3, 3)
    return t, isik


SAC = [(30, 20, 17), (67, 48, 42), (95, 68, 51)]
TEN = [(138, 82, 54), (201, 138, 94), (238, 187, 144)]
CEKET = {'worker': [(74, 53, 38), (110, 78, 52), (154, 116, 72)], 'soldier': [(46, 62, 84), (72, 96, 126), (108, 136, 164)]}


def yatan(rol, kare):
    """Yataktaki yaralı: 0-1 uyur (battaniye iner kalkar), 2 doğrulmuş oturur. Aleti yatağın ayakucuna dayalıdır."""
    w, h = 48, 44
    t = Tuval(w, h)
    x0, yt = 4, h - 12                                                     # karyolanın sol ucu ve şiltenin üstü
    alet = ac(os.path.join(C, 'dunya/yer_%s.png' % ('cekic' if rol == 'worker' else 'silah')))
    if rol == 'worker':
        alet = alet.rotate(90, expand=True)
        yer = (x0 + 33, h - alet.height - 1)
    else:
        a = np.array(alet)                                                 # altındaki taş gelmesin
        a[-7:, :4] = 0
        a[-7:, 9:] = 0
        alet = Image.fromarray(a, 'RGBA')
        kutu = alet.getbbox()
        alet = alet.crop(kutu)
        yer = (x0 + 34, h - alet.height)
    nefes = kare == 1
    if kare < 2:                                                           # baş yastıkta, yüzü yukarı; alnında sargı
        for y, s in enumerate(("..kkkkk..", ".kdttTTk.", "kdbbTTTTk", "kdbbtTTTTk", "kddttTTTk", ".kdddttk.", "..kkkkk..")):
            for x, c in enumerate(s):
                if c != '.':
                    t.nokta(x0 + 4 + x, yt - 7 + y, {'k': SAC[0], 'd': SAC[1], 't': TEN[1], 'T': TEN[2], 'b': B[4]}[c])
        t.nokta(x0 + 10, yt - 7, TEN[2])                                   # burun
        bas = x0 + 12
    else:                                                                  # doğrulmuş: gövdenin üst yarısı kendi çiziminden
        im = ac(os.path.join(C, 'karakter/%s_idle.png' % rol)).crop((24, 24, 44, 49))
        a = np.array(im)
        for y in range(im.height):
            for x in range(im.width):
                if a[y, x, 3] and x < 19:
                    t.nokta(x0 + 5 + x, yt - 22 + y, tuple(int(v) for v in a[y, x, :3]))
        bas = x0 + 9
    renk = CEKET[rol]
    son = x0 + 37
    for x in range(bas, son):                                              # battaniye: omuzda rolün rengi, sonrası solgun yeşil
        f = (x - bas) / (son - bas)
        yuk = 5.2 + 2.2 * math.sin(f * math.pi) + (1 if nefes and f < 0.55 else 0) + (3 * max(0, 1 - abs(f - 0.62) / 0.2) if kare == 2 else 0) + (1.6 if f > 0.86 else 0)
        if kare == 2 and f < 0.3:
            yuk = 3.5
        for k in range(int(yuk) + 1):
            y = yt + 3 - k
            if f < 0.16 and kare < 2:
                c = renk[2 if k > yuk - 1.5 else 1]
            elif 0.16 <= f < 0.24 and kare < 2:
                c = B[4 if k > 2 else 3]
            else:
                c = YS[3 if k > yuk - 1 else (2 if k > 2 else 1)]
                if int(f * 24) % 7 == 0:
                    c = YS[1]
            t.nokta(x, y, c)
        t.nokta(x, yt + 2 - int(yuk), GO[0])
    im = Image.fromarray(t.a, 'RGBA')
    im.alpha_composite(alet, (max(0, min(w - alet.width, yer[0])), max(0, yer[1])))
    return im


# --- hastane kanadı: Leyla'nın kapısı ve duvarı çökmüş koğuş ---
KW, KH = 268, 124
KX = 46                                                                    # kapının ortası


def kanat(acik):
    r = random.Random(41)
    t, isik = Tuval(KW, KH), Tuval(KW, KH)
    tb = KH - 1
    def ust(x):
        if x < 14:
            return 98 - (14 - x) * 2.5 + 3 * math.sin(x)
        if x > 176:
            return max(16, 104 - (x - 176) * 1.25 - 5 * abs(math.sin(x * 0.4)) - 4 * math.sin(x * 0.13))
        return 104
    siva(t, 4, tb + 1, lambda q: ust(q + 4), KW - 10, r, B, 0.79, [(112, 72, 62), (98, 62, 56), (84, 54, 50)])
    t.kutu(6, tb - 106, 172, 4, B[4])                                      # saçak
    t.kutu(6, tb - 103, 172, 1, B[0])
    # çökmüş duvar: içi karanlık koğuş
    x0, x1 = 104, 226
    n = gurultu(KW, KH, 9, r)
    for x in range(x0, x1):
        u = min(x - x0, x1 - x)
        yuk = min(78, 34 + u * 3.2) - (max(0, x - 170) * 0.85) + 13 * (n[3, x] - 0.5) + 2 * math.sin(x * 0.9)
        yuk = min(yuk, ust(x) - 9)
        for k in range(int(yuk)):
            y = tb - k
            if k < 5:
                c = S_[1] if (x // 11 + k // 3) % 2 else S_[0]             # karo döşeme
            else:
                c = ton([GO[0], (34, 36, 38), (52, 58, 58), (70, 78, 76)], 0.52 - 0.35 * k / 78 - 0.2 * abs(x - 165) / 60, x, y)
            t.nokta(x, y, c)
        for k in range(2):
            t.nokta(x, tb - int(yuk) + k, B[4] if k == 0 else (112, 72, 62))
    for y in range(tb - 54, tb - 50):                                      # içeride solmuş yeşil kuşak
        for x in range(x0 + 6, 186):
            if tuple(int(v) for v in t.a[y, x, :3]) not in B:
                t.nokta(x, y, YS[0])
    for x in range(212, 250, 8):                                           # moloz
        tas(t, x, tb + 1, r.randint(8, 15), r.randint(5, 11), r, B)
    for x in (108, 118):
        tas(t, x, tb + 1, 9, 5, r, B)
    # kapı
    d = KX
    t.kutu(d - 20, tb - 76, 40, 77, B[0])
    t.kutu(d - 19, tb - 75, 38, 1, B[4])
    t.kutu(d - 16, tb - 88, 32, 10, GO[0])                                 # kapı üstü penceresi: ışık buradan sızar
    t.kutu(d - 17, tb - 89, 34, 1, B[1])
    for x in range(d - 14, d + 16, 5):
        t.kutu(x, tb - 88, 1, 10, M[1])
    if acik:
        t.kutu(d - 15, tb - 72, 30, 73, (62, 46, 32))
        for y in range(73):
            for x in range(30):
                t.nokta(d - 15 + x, tb - 72 + y, ton([GO[0], GO[2], (92, 66, 40), (150, 108, 60)], 0.75 - 0.5 * abs(x - 15) / 15 - 0.25 * (1 - y / 73), x, y))
        t.kutu(d - 24, tb - 72, 8, 73, YS[2])                              # açılmış kanat, dışa
        t.kutu(d - 24, tb - 72, 1, 73, YS[3])
        t.kutu(d - 17, tb - 72, 1, 73, YS[0])
        t.kutu(d - 22, tb - 64, 4, 12, YS[0])
    else:
        t.kutu(d - 15, tb - 72, 30, 73, YS[2])
        t.kutu(d - 15, tb - 72, 30, 1, YS[3])
        t.kutu(d - 15, tb - 72, 1, 73, YS[3])
        t.kutu(d + 14, tb - 72, 1, 73, YS[0])
        t.kutu(d - 8, tb - 64, 16, 12, GO[0])                              # demirli göz
        for x in range(d - 6, d + 8, 4):
            t.kutu(x, tb - 64, 1, 12, M[3])
        isik.kutu(d - 8, tb - 64, 16, 12, LA[2])
        for x in range(d - 6, d + 8, 4):
            for y in range(12):
                isik.sil(x, tb - 64 + y)
        t.kutu(d - 17, tb - 42, 34, 5, M[2])                               # sürgü ve asma kilit
        t.kutu(d - 17, tb - 42, 34, 1, M[4])
        t.kutu(d - 17, tb - 38, 34, 1, M[0])
        t.kutu(d + 3, tb - 40, 9, 8, LA[1])
        t.kutu(d + 3, tb - 40, 9, 1, LA[3])
        t.kutu(d + 5, tb - 44, 5, 1, M[4])
        t.kutu(d + 5, tb - 44, 1, 4, M[3])
        t.kutu(d + 9, tb - 44, 1, 4, M[3])
        t.kutu(d + 7, tb - 37, 1, 3, GO[0])
        for x, y in ((d - 10, 20), (d + 8, 26), (d - 4, 12)):
            t.kutu(x, tb - y, 2, 5, P[2])
    for x in range(d - 16, d + 16):
        for y in range(10):
            if (x - d + 14) % 5:
                isik.nokta(x, tb - 88 + y, LA[3] if y > 4 else LA[2])
    arti(t, d + 26, tb - 92, 15, KIZIL[0])                                 # duvarda solmuş artı
    t.kutu(d - 20, tb - 1, 40, 2, S_[3])
    kh.sarmasik(t, 78, tb - 100, 20, 60, r, OT[:4], 10)
    for x in list(range(2, 24, 6)) + list(range(70, 104, 8)) + list(range(200, KW - 4, 9)):
        ot(t, x, tb, r.uniform(4, 10), OT[1:5], r, 3, 3)
    return t, isik


def bos_yatak():
    """Koğuşta boş karyola: çarşafı sıyrılmış, başlığında hasta bilekliği sallanır."""
    r = random.Random(6)
    t = Tuval(52, 32)
    karyola(t, 26, 31, False)
    for x in range(10, 44):                                                # sıyrılmış, kirli çarşaf
        b = 2 + round(1.2 * math.sin(x * 0.7)) + (3 if x < 19 else 0)
        for k in range(b):
            t.nokta(x, 31 - 9 - k, B[4 if k == b - 1 else 3])
    for q in range(9):
        t.kutu(32 + q, 22, 1, 5 + q % 4, B[3 if q % 3 else 2])
    bileklik(t, 45, 13, 5)
    ot(t, 4, 31, 5, OT[1:5], r, 3, 3)
    return t


# --- acil servis rampası: bu bölgenin yuvası (ölçüsü ve ağzının ortası 1. bölgeninkiyle aynı) ---
RCX, YW, YH = ye.YUVA_CX, ye.YUVA_W, ye.YUVA_H


def rampa(faz):
    r = random.Random(88)
    w, h, cx = YW, YH, RCX
    t = Tuval(w, h)
    tb = h - 1
    for x, b, k in ((20, 104, 6), (232, 124, 7)):
        agac(t, x, tb, b, k, random.Random(x + 3), None, 0, DG)
    def ust(x):                                                            # yıkık beyaz kanat: sola doğru çöker
        if x < 74:
            return 96 - (74 - x) * 1.0 - 4 * abs(math.sin(x * 0.33)) - 3 * math.sin(x * 0.7)
        return 100 if x < 208 else 100 - (x - 208) * 2.2
    siva(t, 26, tb + 1, lambda q: max(6, ust(q + 26)), 196, r, B, 0.76, [(100, 66, 58), (84, 54, 50), (72, 48, 46)])
    t.kutu(74, tb - 102, 136, 4, B[3])
    t.kutu(74, tb - 102, 136, 1, B[4])
    t.kutu(74, tb - 98, 136, 1, B[0])
    for x in (178,):                                                       # tek demirli pencere
        t.kutu(x - 2, tb - 86, 22, 20, B[0])
        t.kutu(x, tb - 84, 18, 16, GO[0])
        for q in range(2, 18, 5):
            t.kutu(x + q, tb - 85, 1, 18, M[2])
    # saçak: ağzın üstünde, bir ucu düşmüş
    for x in range(cx - 60, cx + 58):
        y = tb - 76 + max(0, x - cx - 14) * 0.24
        t.kutu(x, y, 1, 8, B[2])
        t.kutu(x, y, 1, 1, B[4])
        t.kutu(x, y + 3, 1, 3, KIZIL[1] if n_ok(x) else KIZIL[0])
        t.kutu(x, y + 8, 1, 2, GO[0])
    # tabela: sönük artı, bir yanından asılı
    for y in range(20):
        for x in range(20):
            u, v = x * 0.97 - y * 0.24, y * 0.97 + x * 0.24
            t.kutu(cx - 16 + u, tb - 100 + v, 2, 2, B[4] if 0 < x < 19 and 0 < y < 19 else GO[1])
            if (7 <= x <= 12 and 3 <= y <= 16) or (7 <= y <= 12 and 3 <= x <= 16):
                t.kutu(cx - 16 + u, tb - 100 + v, 2, 2, KIZIL[1])
    # ağız: aşağı inen rampa. Yan duvarlar içeri doğru daralır, dibi karanlık
    yar, yuk = 40, 64
    for x in range(cx - yar, cx + yar):
        for y in range(tb - yuk, tb + 1):
            u, v = abs(x - cx) / yar, (tb - y) / yuk
            c = GO[0]
            if v < 0.30 and u < 1 - v * 1.5:                                # inen zemin, basamak basamak kararır
                c = ton([GO[0], GO[1], S_[0], S_[1], S_[2]], 0.92 - v * 3.0 + (0.08 if (y // 3) % 2 else 0), x, y)
            elif u > 0.80 - v * 0.0:
                c = ton([GO[0], GO[1], B[0]], (u - 0.80) * 3.6 * (1 - v * 0.8), x, y)
            t.nokta(x, y, c)
            if u > 0.62 + 0.05 * faz and v > 0.3 and BAYER[y % 4, x % 4] < 0.35 and u < 0.8:
                t.nokta(x, y, GO[1])
    for x in (cx - yar - 7, cx + yar):                                     # beton ayaklar, sarı-kara koruma şeridi solmuş
        for y in range(tb - 68, tb + 1):
            for q in range(7):
                c = ton(B, 0.7 - q * 0.08, x + q, y)
                if tb - 20 < y:
                    c = (150, 124, 66) if (y + q) // 5 % 2 else GO[1]
                t.nokta(x + q, y, c)
    # yırtık şerit perde
    for i, x in enumerate(range(cx - yar + 1, cx + yar - 3, 6)):
        u = (30, 14, 40, 9, 22, 34, 8, 26, 12, 37, 18, 28, 10, 33)[i % 14]
        for k in range(u):
            t.kutu(x + round(math.sin(k * 0.12 + i + faz * 0.5)), tb - 66 + k, 4 if k < u - 3 else 2, 1, YS[1 if k % 9 else 0] if i % 3 else YS[0])
    # yerde sürünme izi, devrik sedye, paçavra
    for _ in range(46):
        x = cx + r.gauss(0, 44)
        t.cizgi(x, tb - r.randint(0, 2), x + r.randint(4, 12), tb - r.randint(0, 2), (54, 36, 36) if r.random() < 0.4 else S_[0])
    t.cizgi(186, tb - 2, 220, tb - 16, M[3], 2)
    t.cizgi(196, tb - 6, 200, tb - 20, M[2])
    t.cizgi(214, tb - 13, 218, tb - 28, M[2])
    for x, y in ((200, 21), (218, 29)):
        t.kutu(x - 2, tb - y, 4, 4, GO[1])
        t.nokta(x, tb - y + 1, M[4])
    for x in (40, 52, 62):
        tas(t, x, tb + 1, r.randint(9, 16), r.randint(6, 12), r, B)
    for x in range(4, w - 4, 8):
        if abs(x - cx) > yar + 10:
            ot(t, x, tb, r.uniform(4, 9), OT[:4], r, 3, 3)
    return t


def n_ok(x):
    return (x // 9) % 4 != 3


def rampa_acik():
    """Patlamadan sonra: kanat ortadan yarılmış, aradan yol ve açık gökyüzü görünür."""
    t = rampa(0)
    r = random.Random(14)
    w, h, cx = YW, YH, RCX
    n = gurultu(w, h, 7, r)
    for y in range(h):
        aci = 46 + (h - y) * 0.24 + 9 * (n[y, 30] - 0.5) + 4 * math.sin(y * 0.4)
        sag = 50 + (h - y) * 0.26 + 9 * (n[y, 90] - 0.5) + 4 * math.sin(y * 0.33 + 1)
        for x in range(w):
            if cx - aci < x < cx + sag:
                t.a[y, x] = 0
        for i in range(5):
            for x in (int(cx - aci) - i, int(cx + sag) + i):
                if 0 <= x < w and t.dolu(x, y):
                    t.nokta(x, y, GO[min(2, i)] if i < 3 or r.random() < 0.5 else (84, 54, 50))
    for x in list(range(cx - 72, cx - 42, 8)) + list(range(cx + 46, cx + 80, 8)):
        tas(t, x, h, r.randint(10, 18), r.randint(6, 14), r, B)
    for a, u in ((-58, -1), (60, 1)):                                      # betondan fırlamış demirler
        for k in range(3):
            t.cizgi(cx + a, h - 40 - k * 14, cx + a - u * r.randint(9, 16), h - 46 - k * 14 - r.randint(0, 6), P[2])
    ex, ey = cx + 62, h - 10                                               # kopan duvarda amblem
    for y in range(17):
        t.kutu(ex - 9, ey - 9 + y, 19, 1, B[3 if y else 4])
    for a in range(0, 360, 20):
        t.nokta(round(ex + 6 * math.cos(math.radians(a))), round(ey - 1 + 6 * math.sin(math.radians(a))), KIZIL[0])
    for x, y in ((-3, 2), (-2, 1), (-1, 0), (0, -1), (1, 0), (2, 1), (3, 2)):
        t.nokta(ex + x, ey - 1 + y, KIZIL[0])
    return t


# --- araç: yolda çamurlanmış, bozulmuş; hastaneden bulunan parçalarla onarılır ---
def arac(asama, tur=0):
    s = inspect.getsource(ye.arac)
    for a, b in (('        kiris(t, 65, 22, 84, 28, 3)\n', ''), ('    for _ in range(40):', '    for _ in range(0):'),
                 ('for x in range(4, w - 4, 5):', 'for x in []:')):
        assert a in s, a
        s = s.replace(a, b)
    d = dict(vars(ye))
    exec(s, d)
    t = d['arac'](asama, tur)[0]
    r = random.Random(55)
    n = gurultu(150, 70, 6, r)
    for y in range(40, 60):                                                # etekte ıslak çamur
        for x in range(12, 139):
            c = tuple(int(v) for v in t.a[y, x, :3])
            if t.dolu(x, y) and c != GO[1] and c not in M and n[y, x] + (y - 58) * 0.045 > 0.42 and math.hypot(x - 34, y - 59) > 10 and math.hypot(x - 120, y - 59) > 10:
                t.nokta(x, y, T[2] if n[y, x] < 0.6 else T[3])
    if asama >= 1:                                                         # ambulansın tekeri: jantı beyaz
        for y in range(-5, 6):
            for x in range(-5, 6):
                if 2.2 < math.hypot(x, y) < 5.2 and not (asama == 3 and (abs(x) < 1 or abs(y) < 1 if tur == 0 else abs(abs(x) - abs(y)) < 1)):
                    t.nokta(120 + x, 59 + y, B[3 if x + y < 0 else 2])
    if asama >= 2:                                                         # ambulansın kaputu: beyaz, şeritli
        for x in range(114, 138):
            y0 = next(y for y in range(30, 60) if t.dolu(x, y))
            for y in range(y0 + 1, 41):
                t.nokta(x, y, B[4 if y == y0 + 1 else 3] if y != 39 else KIZIL[1])
    if asama == 3:
        t.kutu(114, 17, 0, 0, B[3])
    return t


def aku():
    """Akü el arabasında: fıçı arabasının boşu üstünde."""
    a = ac(os.path.join(C, 'dunya/fici_araba.png'))
    for i in (0, 48):
        for y in range(0, 25):
            for x in range(i + 19, i + 38):
                a.putpixel((x, y), (0, 0, 0, 0))
    d = ImageDraw.Draw(a)
    for i in (0, 48):
        d.rectangle((i + 21, 15, i + 36, 26), fill=(46, 50, 56, 255), outline=(24, 22, 24, 255))
        d.line((i + 22, 18, i + 35, 18), fill=(96, 110, 116, 255))
        d.rectangle((i + 24, 20, i + 33, 23), fill=B[3] + (255,))
        d.line((i + 28, 20, i + 28, 23), fill=KIZIL[1] + (255,))
        d.rectangle((i + 23, 13, i + 25, 14), fill=(190, 78, 48, 255))
        d.rectangle((i + 32, 13, i + 34, 14), fill=(150, 156, 150, 255))
    return a


# --- Tüküren'in uçan tükürüğü ve yerdeki izi ---
SARI = [(63, 82, 22), (120, 148, 36), (178, 208, 62), (228, 240, 130)]


def tukuruk():
    """Dört kare: çekirdeği parlak, arkasında damlayan kuyruk (sola uzar)."""
    kareler = []
    for i in range(4):
        t = Tuval(22, 14)
        for y in range(14):
            for x in range(22):
                d = math.hypot((x - 15) / (1.15 if i % 2 else 1.0), (y - 7) * (1.1 if i % 2 else 1.0))
                if d < 5.6:
                    t.nokta(x, y, SARI[0 if d > 4.6 else (1 if d > 3.4 else (2 if d > 1.8 else 3))])
        for k in range(8):
            if (k + i) % 4 != 3:
                t.kutu(9 - k, 7 + round(math.sin(k * 0.9 + i * 1.6) * 1.4), 2, 2 if k < 4 else 1, SARI[2 if k < 3 else 1])
        kareler.append(t)
    return yan(kareler)


def leke():
    """Tükürüğün düştüğü yer: kabarcıklı yeşil iz."""
    r = random.Random(9)
    t = Tuval(38, 6)
    for x in range(38):
        k = 4.2 * (1 - ((x - 18.5) / 19) ** 2) + r.uniform(-0.8, 0.8)
        for y in range(max(0, int(k))):
            t.nokta(x, 2 + y, SARI[2 if y == 0 and x % 5 else (1 if y < 2 else 0)])
    for x in (8, 17, 26, 30):
        t.kutu(x, 1, 2, 2, SARI[3])
    return t


def rotus():
    """Leyla'nın önlüğü dizine iner ve `point`te elinden bileklik sarkar; Tüküren'in ışıyan kesesi ayrı katmandır."""
    P3 = [(44, 51, 56), (66, 76, 82), (93, 106, 112)]
    onluk = [(141, 137, 125), (198, 194, 178), (239, 234, 218)]
    for ad in ('idle', 'walk', 'point'):
        yol = os.path.join(C, 'karakter/leyla_%s.png' % ad)
        a = np.array(ac(yol))
        for i in range(a.shape[1] // 72):
            f = a[:, i * 72:i * 72 + 72]
            pant = [min(range(3), key=lambda q: sum(abs(int(f[y, x, c]) - P3[q][c]) for c in range(3))) if f[y, x, 3] and sum(
                min(abs(int(f[y, x, c]) - P3[q][c]) for q in range(3)) for c in range(3)) < 14 else -1 for y in range(72) for x in range(72)]
            pant = np.array(pant).reshape(72, 72)
            satir = [y for y in range(72) if (pant[y] >= 0).sum() >= 4]
            if not satir:
                continue
            for y in range(satir[0], satir[0] + 7):
                xs = np.nonzero(pant[y] >= 0)[0]
                for x in xs:
                    f[y, x, :3] = (92, 88, 82) if y == satir[0] + 6 else onluk[pant[y, x]]
            if ad == 'point' and i > 0:                                    # el: en sağdaki ten pikselleri
                yy, xx = max(((y, x) for y in range(72) for x in range(72) if f[y, x, 3]), key=lambda p: p[1])
                t = Tuval(72, 72)
                bileklik(t, xx - 2, yy + 2, 6)
                m = t.a[..., 3] > 0
                f[m] = t.a[m]
        Image.fromarray(a, 'RGBA').save(yol, optimize=True)
    a = np.array(ac(os.path.join(C, 'karakter/spitter_hazir.png')))
    q = a[..., :3].astype(int)
    a[~((q[..., 0] > 120) & (q[..., 1] > 150) & (q[..., 1] - q[..., 2] > 72))] = 0
    Image.fromarray(a, 'RGBA').save(os.path.join(C, 'karakter/spitter_kese.png'), optimize=True)


def main():
    for ad in ('bulut', 'orman_uzak', 'orman_orta', 'orman_yakin', 'zemin', 'zemin_ot'):
        t = globals()[ad]()
        yaz(soldur(t, *{'orman_uzak': (0.4,), 'orman_orta': (0.5, (0.98, 1.0, 1.02), 1.04)}[ad]) if ad in ('orman_uzak', 'orman_orta') else t, f'ortam_hastane/{ad}.png')
    yaz(soldur(ac(f'{H}/uzak.png'), 0.4), 'ortam_hastane/uzak.png')
    yaz(soldur(ac(os.path.join(C, 'ortam/on_plan.png')), 0.2), 'ortam_hastane/on_plan.png')
    agaclar()
    yaz(soldur(gecis(), 0.4), 'dunya/hst_gecis.png')
    for a in ('cali_a', 'cali_b', 'ot', 'taslar', 'egrelti_a', 'kaya', 'yer'):
        yaz(soldur(ac(os.path.join(C, f'dunya/sus_{a}.png')), 0.3), f'dunya/hst_{a}.png')
    for a, b in [('sus_bank', 'hst_bank'), ('sus_saksi', 'hst_saksi'), ('kaynak_ilac_a', 'hst_ambulans'), ('kaynak_metal_a', 'hst_karyola'), ('sus_sedye', 'hst_sedye')]:
        yaz(soldur(ac(f'{H}/{a}.png'), 0.75), f'dunya/{b}.png')
    yaz(ev_iskelet(), 'yapi/hst_iskelet.png')
    for ad, f in (('kulube', ev_kulube), ('konak', ev_konak)):
        t, i = f()
        yaz(t, f'yapi/hst_{ad}.png')
        yaz(i, f'yapi/hst_{ad}_isik.png')
    y = ye.yikinti()
    r = random.Random(2)
    for x in range(6, 140, 11):
        tas(y, x, 62, r.randint(9, 17), r.randint(6, 14), r, B)
    yaz(y, 'yapi/hst_yikinti.png')
    yaz(revir_kaba(), 'yapi/revir_kaba.png')
    t, i = revir()
    yaz(t, 'yapi/revir.png')
    yaz(i, 'yapi/revir_isik.png')
    for rol in ('worker', 'soldier'):
        k = [yatan(rol, i) for i in range(3)]
        o = Image.new('RGBA', (48 * 3, 44))
        for i, im in enumerate(k):
            o.paste(im, (48 * i, 0))
        yaz(o, f'karakter/{rol}_yatan.png')
    t, i = kanat(False)
    yaz(t, 'dunya/hst_kapi.png')
    yaz(i, 'dunya/hst_kapi_isik.png')
    yaz(kanat(True)[0], 'dunya/hst_kapi_acik.png')
    yaz(bos_yatak(), 'dunya/hst_yatak.png')
    yaz(yan([rampa(0), rampa(1)]), 'dunya/hst_yuva.png')
    yaz(ye.yuva_goz(), 'dunya/hst_yuva_goz.png')
    yaz(yan([olaylar.yuva_uyan(k, 60, 60, 30) for k in range(7)]), 'dunya/hst_yuva_uyan.png')
    yaz(rampa_acik(), 'dunya/hst_yuva_acik.png')
    yaz(yan([arac(a, t) for a, t in ((0, 0), (1, 0), (2, 0), (3, 0), (3, 1))]), 'dunya/hst_arac.png')
    yaz(aku(), 'dunya/aku_araba.png')
    yaz(tukuruk(), 'efekt/tukuruk.png')
    yaz(leke(), 'efekt/leke.png')
    if '--rotus' in sys.argv:                                              # `karakter.sh` yeni çizim ürettiğinde bir kez
        rotus()


if __name__ == '__main__':
    main()
