"""Yeni oyunun yapıları, aracı, zombi yuvası ve sakinleştirilmiş orman katmanları.
`cizim.py` çağırır; eski çizim araçlarından yalnız palet, tuval, ağaç, ot ve taş işlevlerini kullanır.
Kural: tek ahşap dili (yuvarlak tomruk + sivri kazık), ışık sol üstten, lamba sarısı yalnız yanan yerde."""
import inspect
import math
import random

import baslangic
from ortam_cizim import AILE, BAYER, Tuval, agac, cali, gurultu, ot, tas

G, K, A_, O, T, S_, M, P, GO, LA, KU = (AILE[k] for k in (
    'govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba', 'kumas'))


CAM = [(44, 52, 54), (84, 98, 96)]


# --- ortak ahşap parçalar ---
def tomruk_duvar(t, x0, x1, y0, y1, r):
    """Yatay tomruk sıraları ve köşede taşan yuvarlak uçlar."""
    for y in range(y0, y1):
        s = (y - y0) % 6
        for x in range(x0, x1):
            k = [3, 2, 2, 2, 1, 0][s]
            t.nokta(x, y, G[max(0, k - (r.random() < 0.08))])
    for s in range((y1 - y0) // 6):
        for u in (x0 - 5, x1):
            for yy in range(5):
                for xx in range(6):
                    if math.hypot((xx - 2.5) / 3.2, (yy - 2) / 2.7) < 1.03:
                        t.nokta(u + xx, y0 + s * 6 + yy, G[3] if (xx + yy) % 4 == 1 and yy < 3 else G[1])


def direk(t, x, y0, y1, k=5, r=None):
    for y in range(y0, y1):
        for j in range(k):
            c = G[3] if j == 0 else (G[2] if j < k * 0.6 else (G[1] if j < k - 1 else G[0]))
            t.nokta(x + j, y, c)
    t.kutu(x, y0, k, 1, G[4])


def kiris(t, x0, y0, x1, y1, k=4):
    dik = abs(y1 - y0) > abs(x1 - x0)                                      # dik kirişin kalınlığı yatay ölçülür
    for j in range(k):
        t.cizgi(x0 + j * dik, y0 + j * (not dik), x1 + j * dik, y1 + j * (not dik), G[4] if j == 0 else (G[2] if j < k - 1 else G[0]))


def tas_orgu(t, x0, x1, y0, y1, r):
    """Dere taşı örgü: sıra sıra, aralıkları koyu."""
    t.kutu(x0, y0, x1 - x0, y1 - y0, S_[0])
    y = y0
    while y < y1:
        h = min(r.choice((5, 6, 6, 7)), y1 - y)
        x = x0 - r.randint(0, 5)
        while x < x1:
            w = r.randint(7, 13)
            a, b = max(x, x0), min(x + w - 1, x1)
            k = r.choice((1, 2, 2, 2, 3))
            for yy in range(y, y + h - 1):
                for xx in range(a, b):
                    if (yy in (y, y + h - 2)) and xx in (a, b - 1):
                        continue
                    t.nokta(xx, yy, S_[min(5, k + 1) if yy == y else (k if yy < y + h - 2 else max(0, k - 1))])
            x += w
        y += h


def pencere(t, isik, x, y, w, h):
    t.kutu(x - 3, y - 3, w + 6, h + 6, G[0])
    t.kutu(x - 2, y - 2, w + 4, h + 4, G[2])
    t.kutu(x - 2, y - 2, w + 4, 1, G[4])
    t.kutu(x, y, w, h, CAM[0])                                             # gündüz koyu cam; ışığı ayrı katmanda
    for i in range(h):
        t.nokta(x + w - 2 - i * w // (h + 4), y + i, CAM[1])
        t.nokta(x + w - 3 - i * w // (h + 4), y + i, CAM[1])
    t.kutu(x + w // 2, y, 1, h, G[1])
    t.kutu(x, y + h // 2, w, 1, G[1])
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if xx != x + w // 2 and yy != y + h // 2:
                isik.nokta(xx, yy, LA[2] if yy > y + 2 else LA[3])


def fener(t, isik, x, y):
    t.kutu(x, y, 5, 1, G[0])
    t.kutu(x + 1, y + 1, 3, 6, KU[2])
    t.kutu(x + 2, y + 2, 1, 4, KU[3])
    t.kutu(x, y + 7, 5, 1, G[0])
    isik.kutu(x + 1, y + 1, 3, 6, LA[3])


def cati(t, tepe, x0, x1, kal, r, yosun=0.56):
    n = gurultu(t.w, 60, 9, r)
    for x in range(x0, x1):
        y0 = int(tepe(x))
        for k in range(kal):
            s = (k + (x // 5) % 2) % 5
            c = G[3] if k == 0 else G[[2, 2, 1, 1, 0][s]]
            if n[k, x] > yosun + k * 0.012:
                c = O[3 if k == 0 else (2 if k < 5 else 1)]
            t.nokta(x, y0 + k, GO[0] if k > kal - 3 else c)


def dip_ot(t, r, x0=0, x1=None, adim=8, boy=7):
    for x in range(x0, x1 or t.w, adim):
        if r.random() < 0.75:
            ot(t, x + r.randint(-2, 2), t.h - 1, r.uniform(3, boy), O[1:5], r, 3, 3)


# --- karargâh ---
def iskelet():
    """Karargâh 0, kaba inşaat: dikmeler, üç sıra tomruk, yarım kalmış çatı makası; önünde tomruk yığını."""
    r = random.Random(5)
    w, h = 130, 100
    t = Tuval(w, h)
    tb = h - 1
    def tepe(x):
        return 16 + 28 * (abs(x - w / 2) / (w / 2)) ** 1.1
    direk(t, 62, 16, tb, 5)                                                # arka orta dikme
    for x in (16, 109):
        direk(t, x, 42, tb, 6)
    kiris(t, 10, 42, 121, 42, 5)
    for x in range(14, 66):                                                # sol çatı kirişi tam, sağdaki yarım
        t.kutu(x, tepe(x), 1, 4, G[2])
        t.nokta(x, tepe(x), G[4])
    for x in range(65, 92):
        t.kutu(x, tepe(x), 1, 4, G[2])
        t.nokta(x, tepe(x), G[4])
    for x in (28, 44):
        kiris(t, x, int(tepe(x)) + 3, x, 43, 1)
        t.kutu(x, int(tepe(x)) + 3, 3, 42 - int(tepe(x)) - 3, G[2])
        t.kutu(x, int(tepe(x)) + 3, 1, 42 - int(tepe(x)) - 3, G[3])
    tomruk_duvar(t, 22, 60, tb - 22, tb - 4, r)
    tomruk_duvar(t, 88, 109, tb - 16, tb - 4, r)
    t.kutu(12, tb - 4, 106, 4, S_[1])
    for x in range(12, 116, 7):
        t.kutu(x, tb - 4, 6, 3, S_[2])
        t.kutu(x, tb - 4, 5, 1, S_[3])
    # kapı boşluğunun söveleri
    direk(t, 62, 54, tb - 3, 3)
    direk(t, 85, 54, tb - 3, 3)
    kiris(t, 60, 52, 89, 52, 3)
    # yaslanmış tomruk ve yığın
    kiris(t, 96, tb - 40, 124, tb - 6, 4)
    for i, (x, y) in enumerate(((112, 5), (119, 5), (126, 5), (115, 11), (122, 11))):
        for yy in range(7):
            for xx in range(7):
                d = math.hypot(xx - 3, yy - 3)
                if d < 3.6:
                    t.nokta(x - 3 + xx, tb - y - 2 + yy, G[4] if d < 1.2 else (A_[1] if d < 2.6 else G[1]))
    dip_ot(t, r)
    return t


def konak():
    """Karargâh 2: aynı tomruk dilinin büyümüşü. Taş alt kat, tomruk üst kat, dik çatı, Ece'nin anteni."""
    r = random.Random(12)
    w, h = 184, 142
    t, isik = Tuval(w, h), Tuval(w, h)
    tb = h - 1
    dl, dr = 20, w - 20
    def tepe(x):
        return 28 + 42 * (abs(x - w / 2) / (w / 2)) ** 1.08
    # anten: direk, iki kol, gergi
    direk(t, 40, 2, 60, 3)
    t.kutu(32, 8, 19, 1, M[3])
    t.kutu(35, 14, 13, 1, M[3])
    t.cizgi(41, 6, 72, 40, M[1])
    # taş baca
    tas_orgu(t, 128, 142, 14, 60, r)
    t.kutu(126, 12, 18, 3, S_[3])
    t.kutu(126, 14, 18, 1, S_[1])
    # kalkan
    for x in range(dl + 4, dr - 4):
        for y in range(int(tepe(x)) + 8, 70):
            t.nokta(x, y, G[[2, 1, 1, 1, 0][x % 5]])
    tomruk_duvar(t, dl + 2, dr - 2, 66, 96, r)
    tas_orgu(t, dl, dr, 98, tb, r)
    kiris(t, dl - 6, 94, dr + 6, 94, 5)
    for x in range(dl, dr, 18):                                            # kiriş altı gölge ve uçlar
        t.kutu(x + 4, 99, 5, 3, G[1])
        t.kutu(x + 4, 99, 5, 1, G[3])
    pencere(t, isik, 40, 106, 18, 15)
    pencere(t, isik, 126, 106, 18, 15)
    pencere(t, isik, 58, 74, 12, 12)
    pencere(t, isik, 114, 74, 12, 12)
    pencere(t, isik, 87, 50, 10, 9)
    cati(t, tepe, 4, w - 4, 15, r)
    for y in range(66, 74):                                                # saçak gölgesi
        for x in range(dl + 2, dr - 2):
            if y > tepe(x) + 14 and tuple(int(v) for v in t.a[y, x, :3]) in (G[2], G[3]):
                t.nokta(x, y, G[1])
    # kapı: çift kanat, sundurma, iki fener
    kx = 79
    t.kutu(kx - 3, 98, 32, tb - 98, G[0])
    for x in range(26):
        t.kutu(kx + x, 101, 1, tb - 104, G[1] if x % 5 == 4 or x == 12 else G[3 if x % 5 == 0 else 2])
    for y in (107, 126):
        t.kutu(kx, y, 26, 2, M[1])
        t.kutu(kx, y, 26, 1, M[2])
    t.kutu(kx + 10, 117, 2, 3, LA[1])
    t.kutu(kx + 14, 117, 2, 3, LA[1])
    for x in range(-12, 38):
        y = 90 + abs(x - 13) // 5
        t.kutu(kx + x, y, 1, 4, G[2])
        t.nokta(kx + x, y, G[4])
        t.nokta(kx + x, y + 4, G[0])
    direk(t, kx - 9, 98, tb, 3)
    direk(t, kx + 32, 98, tb, 3)
    fener(t, isik, kx - 15, 103)
    fener(t, isik, kx + 36, 103)
    t.kutu(kx - 8, tb - 3, 42, 2, S_[4])
    t.kutu(kx - 11, tb - 1, 48, 2, S_[2])
    # yan: odun istifi
    for i in range(4):
        for j in range(4 - i):
            x, y = 2 + j * 6 + i * 3, tb - 6 - i * 5
            for yy in range(6):
                for xx in range(6):
                    d = math.hypot(xx - 2.5, yy - 2.5)
                    if d < 3.1:
                        t.nokta(x + xx, y + yy, G[4] if d < 1.1 else (A_[1] if d < 2.2 else G[1]))
    dip_ot(t, r, 0, 70, 9, 6)
    dip_ot(t, r, 118, w, 9, 6)
    return t, isik


def iskele():
    """İnşaat iskelesi: iki dikme, çapraz, üç kat kalas."""
    t = Tuval(26, 92)
    for y in (22, 46, 70):
        kiris(t, 5, y + 20, 20, y + 3, 1)
    for x in (3, 20):
        direk(t, x, 6, 92, 3)
    for y in (20, 44, 68):
        kiris(t, 0, y, 25, y, 3)
    return t


def yikinti():
    """Yıkılmış karargâh: kömürleşmiş dikmeler, çökmüş çatı, yığılmış tomruk."""
    r = random.Random(8)
    w, h = 150, 62
    t = Tuval(w, h)
    tb = h - 1
    KG = [GO[0], GO[1], GO[2], G[1], G[2]]
    for x, b, e in ((18, 44, 0.05), (40, 30, -0.12), (72, 52, 0.02), (104, 26, 0.16), (128, 40, -0.06)):
        for i in range(b):
            for j in range(5):
                if i > b - 5 and r.random() < 0.4:
                    continue
                t.nokta(x + j + i * e, tb - i, KG[3 if j == 0 else (2 if j < 3 else 1)])
    for _ in range(34):
        x, y = r.uniform(6, w - 40), tb - r.uniform(2, 22) * (1 - abs(2 * r.random() - 1) * 0.5)
        u, e = r.uniform(18, 40), r.uniform(-0.35, 0.35)
        for j in range(4):
            t.cizgi(x, y + j, x + u, y + u * e + j, KG[[4, 3, 2, 0][j]] if r.random() < 0.8 else KG[1])
    for x in range(4, w - 4):
        b = 5 + 5 * math.sin(math.pi * x / w) + 2 * math.sin(x * 0.4)
        t.kutu(x, tb - b, 1, b + 1, KG[r.choice((0, 0, 1, 1, 2))])
    for _ in range(12):
        t.nokta(r.randint(16, w - 16), tb - r.randint(1, 8), r.choice((LA[0], K[3])))
    return t


# --- duvarlar: 56x88, dış yüz sağda; kare 0-2 inşaat, 3 sağlam, 4 hasarlı ---
def duvar(kare, dis):
    r = random.Random(31 + dis)
    w, h = 56, 88
    t = Tuval(w, h)
    tb = h - 1
    boy = 66 if dis else 54
    x0, n, gen = 15, 4, 8
    # iç yandaki payanda ve basamak
    if kare >= 2:
        kiris(t, 3, tb - 3, x0 + 6, tb - boy * 0.62, 4)
        kiris(t, 1, tb - 24, x0 + 2, tb - 24, 3)
        direk(t, 3, tb - 22, tb, 3)
    kazik = {0: 2, 1: 3}.get(kare, n)
    for i in range(kazik):
        b = boy + (0, 5, -2, 3)[i] - {0: 26, 1: 12}.get(kare, 0)
        kirik = kare == 4 and i in (1, 3)
        if kirik:
            b -= 22 if i == 1 else 12
        x = x0 + i * gen
        e = 0.05 if kare != 4 or i != 3 else 0.14
        for yy in range(b):
            uc = b - yy
            for j in range(gen):
                if uc < 9 and not kirik and abs(j - 3.5) > uc * 0.45:      # sivri uç
                    continue
                if kirik and uc < 7 and r.random() < 0.55:
                    continue
                c = 3 if j == 0 else (2 if j < 4 else (1 if j < gen - 1 else 0))
                if uc < 9 and not kirik:
                    c = min(4, c + 1)
                elif r.random() < 0.05:
                    c = max(0, c - 1)
                t.nokta(x + j + yy * e, tb - yy, G[c])
    # kuşaklar: halat ya da demir
    for y in ((tb - 18, tb - 38) if not dis else (tb - 32, tb - 52)):
        if kare == 0 or (kare == 4 and y < tb - 34):
            continue
        for x in range(x0 - 1, x0 + kazik * gen + 3):
            for j in range(3):
                c = (M[2], M[1], M[0])[j] if dis else ((KU[3], KU[2], KU[0])[j] if (x + j) % 3 else KU[1])
                if t.dolu(x, y + j):
                    t.nokta(x, y + j, c)
    if dis:                                                                # taş ayak
        yuk = {0: 10, 1: 18}.get(kare, 24)
        tas_orgu(t, x0 - 3, x0 + n * gen + 4, tb - yuk, tb + 1, r)
        if kare == 4:
            for _ in range(5):
                x = r.randint(x0, x0 + 28)
                t.kutu(x, tb - yuk + r.randint(0, 6), r.randint(3, 6), 4, S_[0])
    if kare >= 2:                                                          # dışa bakan sivri çubuklar
        for x, y in ((x0 + n * gen - 2, tb - 1), (x0 + n * gen - 4, tb - 7)):
            if kare == 4 and y == tb - 7:
                continue
            for j in range(3):
                t.cizgi(x, y - j, x + 11, y - 12 - (0 if j == 1 else 0), G[4 if j == 2 else (3 if j == 1 else 1)])
    if kare in (0, 1):                                                     # iskele ipi, dayak
        kiris(t, 4, tb - 2, x0 + 4, tb - boy * 0.5, 2)
    for x in (6, 24, 44):
        ot(t, x, tb, 6, O[1:5], r, 4, 4)
    return t


def duvar_yikik(dis):
    r = random.Random(3 + dis)
    t = Tuval(56, 88)
    for i, b in enumerate((9, 14, 5, 11)):
        for yy in range(b):
            for j in range(7):
                if yy > b - 5 and r.random() < 0.5:
                    continue
                t.nokta(15 + i * 8 + j, 87 - yy, G[(3, 2, 2, 2, 1, 1, 0)[j]])
    kiris(t, 4, 80, 30, 86, 4)
    kiris(t, 28, 84, 52, 82, 4)
    if dis:
        tas(t, 20, 87, 14, 6, r)
        tas(t, 38, 87, 12, 7, r)
    return t


# --- tezgâhlar: 60x56, küçük sundurma altında pano; n asılı alet ---
CEKIC = [".kkkkkkk.", "kMMMMMMmk", "kMmmmmmmk", ".kkkWwkk.", "...kWwk..", "...kWwk..", "...kWwk..", "...kWwk..", "...kWwk..", "...kWwk..", "....kk..."]
TUFEK = ["..k..", ".kMk.", ".kMk.", ".kMk.", ".kMk.", ".kMk.", ".kMk.", ".kWk.", ".kWk.", ".kWwk", "kMWwk", "kMWwk", ".kWwk", ".kWwk", "kWWwk", "kWWwk", "kWwwk", ".kkk."]
CR = {'k': (30, 20, 17), 'm': M[3], 'M': M[5], 'w': A_[1], 'W': A_[2]}


def _desen(t, s, x, y):
    for yy, q in enumerate(s):
        for xx, c in enumerate(q):
            if c != '.':
                t.nokta(x + xx, y + yy, CR[c])


def tezgah(silah, n):
    r = random.Random(17)
    t = Tuval(60, 56)
    tb = 55
    direk(t, 6, 12, tb, 4)
    direk(t, 50, 12, tb, 4)
    t.kutu(10, 16, 40, 22, G[2])                                           # pano: açık tahta
    for y in (16, 23, 30):
        t.kutu(10, y, 40, 1, G[3])
        t.kutu(10, y + 6, 40, 1, G[1])
    for x in range(58):                                                    # eğimli çatı
        y = 6 + round(x * 0.10)
        for k in range(6):
            t.nokta(1 + x, y + k, G[4] if k == 0 else (G[3] if k < 3 and x % 7 else G[1]) if k < 5 else GO[1])
    for i in range(3):                                                     # boş çengeller her zaman görünür
        x = 15 + i * 13
        t.kutu(x + 1, 18, 2, 2, M[1])
        t.nokta(x + 1, 18, M[4])
    for i in range(n):
        if silah:
            _desen(t, TUFEK, 14 + i * 13, 17)
        else:
            _desen(t, CEKIC, 11 + i * 13, 19)
    t.kutu(3, 38, 54, 4, G[3])                                             # tezgâh tablası
    t.kutu(3, 38, 54, 1, G[4])
    t.kutu(3, 41, 54, 1, G[0])
    t.kutu(8, 42, 44, 9, GO[1])
    t.kutu(6, 50, 48, 2, G[2])
    t.kutu(6, 50, 48, 1, G[3])
    if silah:                                                              # yeşil sandık
        t.kutu(18, 44, 20, 6, O[1])
        t.kutu(18, 44, 20, 1, O[3])
        t.kutu(27, 45, 2, 3, M[4])
    else:                                                                  # örs ve kova
        t.kutu(14, 45, 11, 2, M[3])
        t.kutu(17, 47, 5, 3, M[1])
        t.kutu(34, 44, 8, 6, M[1])
        t.kutu(34, 44, 8, 1, M[3])
    dip_ot(t, r, 2, 58, 10, 5)
    return t


# --- araç: burnu açık, tekeri inik eski minibüs; kapısında yarısı kazınmış Atlas amblemi ---
CAMLAR = (13, 31, 49, 67)


def arac(asama=0, tur=0):
    """asama 0 bozuk, 1 tekeri takılmış, 2 kaputu kapanmış, 3 camlı ve yürür (camı saydam: içi ve başlar arkadan görünür).
    `tur` yürürken jantın iki karesi."""
    r = random.Random(21)
    w, h = 150, 70
    t = Tuval(w, h)
    tb = h - 1
    G1 = [(58, 58, 50), (86, 84, 70), (122, 117, 95), (158, 151, 122), (190, 182, 148)]    # solgun krem boya
    n = gurultu(w, h, 11, r)
    def govde(x, y):
        if y > tb - 12:
            return False
        if 12 <= x <= 104:                                                 # kasa
            return y >= 14 + max(0, 6 - (x - 12)) * 0.8
        if 104 < x <= 116:
            return y >= 14 + (x - 104) * 1.6                               # ön cam eğimi
        return 116 < x <= 138 and y >= (38 if asama < 2 else 35) + (x - 116) * 0.12    # burun
    for x in range(w):
        for y in range(h):
            if not govde(x, y):
                continue
            kenar = not (govde(x - 1, y) and govde(x + 1, y) and govde(x, y - 1) and govde(x, y + 1))
            f = (y - 14) / 44
            c = G1[4] if f < 0.08 else (G1[3] if f < 0.45 else (G1[2] if f < 0.72 else G1[1]))
            if n[y, x] > 0.80 - 0.26 * f:
                c = P[2] if n[y, x] < 0.80 else P[1]
            t.nokta(x, y, GO[1] if kenar else c)
    t.kutu(13, 37, 125, 3, P[2])                                           # solmuş şerit
    t.kutu(13, 37, 125, 1, P[3])
    for x in range(13, 138):
        if n[38, x] > 0.6:
            t.kutu(x, 37, 1, 3, G1[2])
    for x in CAMLAR:                                                       # yan camlar: biri kırık, biri tahtalı
        t.kutu(x - 1, 19, 18, 15, GO[1])
        t.kutu(x, 20, 16, 13, (52, 60, 58))
        for i in range(6):
            t.nokta(x + 3 + i, 30 - i, (104, 116, 108))
            t.nokta(x + 4 + i, 30 - i, (84, 94, 88))
    if asama < 3:
        x = CAMLAR[1]
        t.kutu(x, 20, 16, 13, GO[0])
        for p, q in ((0, 27), (9, 24), (5, 33)):
            t.cizgi(x + p, q, x + p + 4, 33 if q < 30 else 27, (84, 94, 88))
        kiris(t, 65, 22, 84, 28, 3)
    for y in range(17, 36):                                                # sürücü kapısı camı ve ön cam
        a, b = 88, int(101 + (y - 17) * 0.5)
        t.kutu(a, y, b - a, 1, (52, 60, 58) if y not in (17, 35) else GO[1])
    for i in range(9):
        t.nokta(91 + i, 32 - i, (104, 116, 108))
    t.kutu(85, 17, 1, 40, GO[1])                                           # kapı çizgileri
    t.kutu(112, 36, 1, 21, GO[1])
    t.kutu(105, 42, 5, 1, M[4])
    for a in range(0, 360, 12):                                            # amblem: halka ve dağ, sağ yarısı kazınmış
        x, y = 97 + 6 * math.cos(math.radians(a)), 48 + 6 * math.sin(math.radians(a))
        if x < 99 or a % 36 == 0:
            t.nokta(round(x), round(y), S_[1])
    for x, y in ((93, 51), (94, 50), (95, 48), (96, 46), (97, 45), (97, 48), (96, 50), (98, 47), (95, 51), (99, 49)):
        t.nokta(x, y, S_[1])
    # açık burun: içi karanlık, motor, kalkık kaput
    if asama >= 2:
        t.kutu(117, 40, 20, 1, G1[1])
        t.kutu(119, 43, 16, 4, M[0])
        for x in range(120, 135, 3):
            t.kutu(x, 43, 1, 4, M[2])
    else:
        t.kutu(118, 38, 19, 9, GO[0])
        for x, y, a, b in ((120, 42, 7, 5), (128, 40, 6, 7), (124, 39, 3, 3)):
            t.kutu(x, y, a, b, M[1])
            t.kutu(x, y, a, 1, M[3])
        for j in range(3):
            t.cizgi(117, 37 - j, 134, 17 - j, (G1[1], G1[3], GO[1])[j])
        t.cizgi(130, 21, 131, 38, M[1])
    t.kutu(136, 47, 4, 5, LA[0])
    t.kutu(136, 47, 4, 1, KU[3])
    t.kutu(108, tb - 13, 33, 3, M[1])                                      # tampon
    t.kutu(108, tb - 13, 33, 1, M[3])
    # tekerler: arkadaki sağlam, öndeki inik
    for cx, inik in ((34, 0), (120, int(asama == 0))):
        for y in range(-13, 13):
            for x in range(-13, 14):
                d = math.hypot(x, y)
                yy = tb - 10 + y + inik * 3
                if d < 13 and y < 0 and yy < tb - 10:
                    t.nokta(cx + x, yy, GO[0])
        for y in range(-10, 11):
            for x in range(-10, 11):
                d = math.hypot(x, y)
                yy = tb - 10 + y + inik * 3
                if d < 10.3 and yy <= tb:
                    kol = asama == 3 and 2 < d <= 5 and (abs(x) < 1 or abs(y) < 1 if tur == 0 else abs(abs(x) - abs(y)) < 1)
                    t.nokta(cx + x, yy, GO[1] if d > 6 else (M[1] if d > 5 or kol else (P[2] if d > 2 else M[3])))
    if asama == 0:
        t.kutu(108, tb - 1, 25, 2, GO[1])
    for y in range(6, 15):                                                 # tavanda bağlı denk
        for x in range(26, 62):
            if y > 8 - 3 * math.sin((x - 26) / 36 * math.pi):
                t.nokta(x, y, KU[2 if y < 9 else 1] if (x + 2) % 13 else G[0])
    if asama == 3:                                                         # camlar saydam; yalnız parıltısı kalır
        for x0, x1, y1 in [(x, x + 16, 33) for x in CAMLAR] + [(88, 111, 35)]:
            for y in range(18 if x0 == 88 else 20, y1):
                for x in range(x0, min(x1, int(101 + (y - 17) * 0.5)) if x0 == 88 else x1):
                    c = tuple(int(v) for v in t.a[y, x, :3])
                    t.a[y, x] = (150, 165, 155, 70) if c in ((104, 116, 108), (84, 94, 88)) else (0, 0, 0, 0)
        isik = Tuval(w, h)
        isik.kutu(136, 48, 4, 4, LA[3])
        return t, isik
    # üstüne düşmüş yaprak, dibinden tırmanan ot
    for _ in range(40):
        x = r.randint(14, 104)
        t.nokta(x, 13 + r.randint(0, 1), r.choice((K[2], K[3], A_[2], A_[3])))
    for x in range(4, w - 4, 5):
        ot(t, x, tb, r.uniform(5, 15 if x < 40 or 60 < x < 100 else 8), O[1:5], r, 3, 4)
    isik = Tuval(w, h)
    isik.kutu(136, 48, 4, 4, LA[3])
    return t, isik


def arac_ic():
    """Camların ardı: ılık iç ışık ve dört boş koltuğun başlığı."""
    t = Tuval(150, 70)
    t.kutu(13, 18, 98, 18, (84, 62, 40))
    t.kutu(13, 18, 98, 4, (112, 82, 50))
    for x in CAMLAR:
        t.kutu(x + 2, 25, 8, 9, GO[1])
        t.kutu(x + 3, 25, 6, 1, KU[1])
    for y in range(18, 36):                                                # ön camın dışına taşmasın
        for x in range(int(101 + (y - 17) * 0.5), 150):
            t.a[y, x] = 0
    return t


# --- direk, bayrak, fıçı arabası ---
def direk_bayrak(kare):
    """0 çıplak direk, 1-2 dalgalanan düz turuncu bez (arma yok)."""
    r = random.Random(9)
    w, h = 44, 112
    t = Tuval(w, h)
    direk(t, 6, 4, h - 1, 3)
    t.kutu(5, 2, 5, 3, G[4])
    t.kutu(5, 4, 5, 1, G[1])
    kiris(t, 2, h - 2, 7, h - 14, 2)
    kiris(t, 13, h - 2, 8, h - 14, 2)
    for y in range(10, h - 16):                                            # ip
        if y % 3:
            t.nokta(10, y, KU[2])
    if kare:
        for x in range(30):
            for y in range(18):
                yy = 8 + y + round(1.6 * math.sin(x * 0.32 + kare * 2.6) * x / 14)
                if x > 26 and (y // 3 + kare) % 2:
                    continue
                g = math.sin(x * 0.32 + kare * 2.6 + 0.9)
                t.nokta(10 + x, yy, K[2] if y == 17 or g < -0.5 else (A_[2] if g > 0.75 and y > 1 else K[4 if y < 2 else 3]))
    for x in (3, 9, 14):
        ot(t, x, h - 1, 6, O[1:5], r, 4, 4)
    return t


def fici_araba():
    """El arabasında yakıt fıçısı. Sap solda: iten arkadan tutar."""
    t = Tuval(48, 40)
    tb = 39
    kiris(t, 0, tb - 15, 20, tb - 10, 3)
    kiris(t, 12, tb - 1, 15, tb - 10, 2)
    t.kutu(12, tb - 12, 30, 3, G[3])
    t.kutu(12, tb - 12, 30, 1, G[4])
    t.kutu(12, tb - 10, 30, 1, G[0])
    for y in range(-6, 7):                                                 # tek teker
        for x in range(-6, 7):
            q = math.hypot(x, y)
            if q < 6.4:
                t.nokta(36 + x, tb - 6 + y, GO[1] if q > 4.4 else (M[3] if q < 1.5 or x == 0 or y == 0 else GO[0]))
    for y in range(24):                                                    # fıçı: iki çember, solgun turuncu
        for x in range(17):
            if y in (0, 23) and x in (0, 16):
                continue
            c = [2, 3, 4, 4, 3, 3, 3, 3, 3, 2, 2, 2, 2, 1, 1, 1, 0][x]
            if y in (7, 8, 15, 16):
                c = min(4, c + 1) if y in (7, 15) else max(0, c - 1)
            t.nokta(19 + x, tb - 36 + y, P[c] if y not in (0, 23) else P[max(0, c - 1)])
    t.kutu(30, tb - 38, 4, 2, M[3])
    t.kutu(25, tb - 26, 5, 4, KU[3])
    t.kutu(27, tb - 25, 1, 2, K[2])
    t.cizgi(19, tb - 20, 35, tb - 20, KU[1])
    return t


# --- zombi yuvası: çökmüş menfez ağzı, üstüne devrilmiş kök ---
YUVA_W, YUVA_H = 250, 150
YUVA_CX = 118


def yuva_zombi(faz):
    r = random.Random(77)
    w, h, cx = YUVA_W, YUVA_H, YUVA_CX
    t = Tuval(w, h)
    # arkada kurumuş, eğik gövdeler
    for x, b, k in ((56, 118, 7), (196, 100, 6)):
        agac(t, x, h - 24, b, k, random.Random(x), None, 0, [GO[0], GO[1], GO[2], G[1]])
    n = gurultu(w, h, 10, r)
    n2 = gurultu(w, h, 4, r)
    def ust(x):
        f = (x - cx) / (cx if x < cx else w - cx)
        return h - 1 - 64 * max(0, 1 - abs(f) ** 1.7) - 4 * math.sin(x * 0.13) * (1 - abs(f)) - 3 * math.sin(x * 0.31)
    for x in range(w):
        for y in range(max(0, int(ust(x))), h):
            d = y - ust(x)
            v = 3.6 - d / 14 + (n[y, x] - 0.5) * 2.6 + (n2[y, x] - 0.5) - (x - cx) / w * 1.2
            t.nokta(x, y, O[1] if d < 2 and n[0, x] > 0.45 else T[max(0, min(5, int(v)))])
    # beton halka: kırık, paslı demirleri çıkmış
    rx, cy = 35, h - 24
    for y in range(h - 72, h):
        for x in range(cx - 50, cx + 50):
            d = math.hypot(x - cx, (y - cy) * 0.96)
            if y > cy:
                d = abs(x - cx)
            a = math.atan2(cy - y, x - cx)
            dis = rx + 9 - (7 if 0.5 < a < 0.95 else 0) + 2 * (n2[y, x] - 0.5)
            if d < rx:
                t.nokta(x, y, GO[0])
            elif d < dis:
                k = 3 if d > dis - 2 and x < cx + 8 else 2
                if n[y, x] > 0.6:
                    k -= 1
                if int(a * 9) % 5 == 0 and n2[y, x] > 0.4:
                    k = 0
                t.nokta(x, y, S_[max(0, k)] if d > rx + 2 else S_[0])
    for a, u in ((0.62, 12), (0.74, 16), (0.88, 9)):
        x, y = cx + math.cos(a) * (rx + 2), cy - math.sin(a) * (rx + 2)
        t.cizgi(x, y, x + u * math.cos(a + 0.3), y - u * math.sin(a + 0.3), P[2])
    # içeride soluyan karanlık: ağzın kenarı bir kare geri çekilir
    for y in range(h - 58, h):
        for x in range(cx - rx, cx + rx):
            d = math.hypot(x - cx, y - cy) if y < cy else abs(x - cx)
            if rx - 7 + 3 * faz < d < rx - 1 and BAYER[y % 4, x % 4] < 0.4:
                t.nokta(x, y, GO[1] if d < rx - 3 else GO[2])
    # kökler halkanın üstünden sarkar
    for i in range(11):
        x, y = cx - 42 + i * 8.2, 0.0
        y = max(ust(int(x)), cy - math.sqrt(max(0, (rx + 9) ** 2 - (x - cx) ** 2)) - 4)
        yon, kal = r.uniform(-0.25, 0.25), r.choice((2, 3, 4))
        for j in range(r.randint(14, 44)):
            k = max(1, round(kal * (1 - j / 46)))
            t.kutu(round(x), round(y), k, 1, G[1])
            t.nokta(round(x), round(y), G[2])
            yon += r.uniform(-0.22, 0.22)
            x, y = x + math.sin(yon), y + 1
    # sürünmüş toprak yolu, paçavra, kuru leke
    for _ in range(60):
        x = cx + r.gauss(0, 46)
        t.cizgi(x, h - 1 - r.randint(0, 3), x + r.randint(4, 12), h - 1 - r.randint(0, 2), T[r.choice((0, 1))])
    for x, y in ((74, 118), (166, 112), (150, 98), (92, 96), (186, 130)):
        t.kutu(x, y, 5, 2, KU[0])
        t.kutu(x, y, 2, 4, KU[1])
        t.nokta(x + 3, y + 1, K[1])
    for x in range(4, w - 4, 7):
        if abs(x - cx) > rx + 10:
            ot(t, x, h - 1, r.uniform(5, 13), [O[0], O[1], O[1], O[2]], r, 3, 3)
    return t


def yuva_goz():
    t = Tuval(YUVA_W, YUVA_H)
    for x, y in ((-20, 30), (-13, 30), (3, 44), (9, 44), (16, 22), (22, 22)):
        t.kutu(YUVA_CX + x, YUVA_H - y, 2, 1, LA[2])
    return t


def yuva_acik():
    """Patlamadan sonra: ağız boydan boya yarık, ardından yol ve gökyüzü görünür. Kalan betonda Atlas amblemi."""
    t = yuva_zombi(0)
    r = random.Random(13)
    w, h, cx = YUVA_W, YUVA_H, YUVA_CX
    n = gurultu(w, h, 7, r)
    for y in range(h):
        if y < h - 72:                                                     # ağaçlar yerinde kalır
            continue
        aci = 44 + (h - y) * 0.2 + 9 * (n[y, 30] - 0.5) + 4 * math.sin(y * 0.4)
        sag = 50 + (h - y) * 0.22 + 9 * (n[y, 90] - 0.5) + 4 * math.sin(y * 0.33 + 1)
        for x in range(w):
            if cx - aci < x < cx + sag:
                t.a[y, x] = 0
        for i in range(4):                                                 # kopan kenar yanık
            for x in (int(cx - aci) - i, int(cx + sag) + i):
                if 0 <= x < w and t.dolu(x, y):
                    t.nokta(x, y, GO[min(2, i)] if i < 3 or r.random() < 0.5 else T[0])
    for x0, x1, kat in ((cx - 58, cx - 44, 5), (cx + 47, cx + 64, 4)):     # iki yanda duran beton parçası
        for i in range(kat):
            for y in range(h - 9 * (i + 1), h - 9 * i):
                for x in range(x0 + (i * 2 if x0 > cx else 0), x1 - (0 if x0 > cx else i * 2)):
                    t.nokta(x, y, S_[3 if y == h - 9 * (i + 1) else (1 if x in (x0, x1 - 1) or n[y, x] > 0.62 else 2)])
    for a in range(0, 360, 20):                                            # amblem: halka ve dağ, yarısı is altında
        x, y = cx + 56 + 5 * math.cos(math.radians(a)), h - 15 + 5 * math.sin(math.radians(a))
        t.nokta(round(x), round(y), KU[3] if x < cx + 59 else S_[1])
    for x, y in ((-3, 2), (-2, 1), (-1, 0), (0, -1), (1, 0), (2, 1)):
        t.nokta(cx + 56 + x, h - 15 + y, KU[3])
    for _ in range(22):                                                    # savrulmuş toprak ve taş
        x = r.randint(20, w - 20)
        if abs(x - cx) > 30:
            t.kutu(x, h - r.randint(1, 4), r.randint(2, 5), 3, r.choice((T[1], T[2], S_[1], S_[2])))
    return t


# --- orman katmanları: eski çizimin sakinleştirilmiş hâli ---
def _uyarla(ad, *degis):
    s = inspect.getsource(getattr(baslangic, ad))
    for a, b in degis:
        assert a in s, a
        s = s.replace(a, b)
    d = dict(vars(baslangic))
    exec(s, d)
    return d[ad]()


def orman_uzak():
    """Elektrik hattı yok: yalnız ağaç tepeleri."""
    return _uyarla('orman_uzak', ('direk = [(150, 96), (520, 104), (830, 92)]', 'direk = []'), ('for i in range(3):\n        (xa', 'for i in []:\n        (xa'))


def orman_orta():
    """On bir ağaç yerine altı: ikişerli kümeler, aralarında gökyüzü."""
    s = inspect.getsource(baslangic.orman_orta)
    i, j = s.index('    yerler = ['), s.index('    for x, b, k, y in yerler')
    return _uyarla('orman_orta', (s[i:j], '    yerler = [(70, 146, 7, K), (128, 108, 4, A_), (420, 152, 7, A_), (690, 132, 6, K), (742, 104, 4, K), (905, 120, 5, None)]\n'))


YAKIN_W = 2048


def orman_yakin():
    """Oyun düzleminin arkasındaki sıra. 2048 px'te bir ağaçlık, bir açıklık: açıklık yerleşimin, aracın ve yuvanın
    arkasına düşer (yanal hız 0,82). Direk, tel, çit yok."""
    r = random.Random(52)
    h = 250
    t = Tuval(YAKIN_W, h, True)
    taban = h - 10
    for x, b, k, y, s in ((640, 180, 10, K, 0.75), (706, 128, 5, None, 0), (980, 168, 8, A_, 0.72), (1240, 190, 10, K, 0.7), (1300, 130, 6, A_, 0.7), (1530, 160, 8, None, 0)):
        agac(t, x, taban, b, k, r, y[:5] if y else None, s)
    x = 0
    while x < YAKIN_W:
        cali(t, x, taban + 2, r.randint(46, 84), r.randint(14, 24), r.choice((O[:5], O[:5], O[:4], K[:5], A_[:4])), r)
        x += r.randint(70, 190)
    for x in range(0, YAKIN_W, 3):
        if r.random() < 0.8:
            ot(t, x, taban + 3, r.uniform(5, 12), [O[0], O[1], O[1], O[2], O[3]], r, 4, 4)
    for x in range(YAKIN_W):
        for y in range(taban + 1, h):
            t.nokta(x, y, O[0])
    return t


def on_plan():
    """Ekranın altını toplayan alçak ot sırası; zemin çizgisini hiç aşmaz, oyun alanını örtmez."""
    r = random.Random(81)
    h = 60
    t = Tuval(1024, h, True)
    g = GO
    for x in range(1024):
        y0 = 34 + 4 * math.sin(math.tau * x / 1024) + 3 * math.sin(math.tau * 3 * x / 1024 + 1)
        for y in range(int(y0), h):
            t.nokta(x, y, g[1] if y - y0 < 3 + 6 * BAYER[y % 4, x % 4] else g[0])
        if x % 2 == 0:
            k = max(0.0, math.sin(math.tau * 2 * x / 1024 + 1.0) * math.sin(math.tau * 5 * x / 1024))
            ot(t, x, int(y0) + 2, r.uniform(4, 8) + 16 * k, [g[0], g[1], g[1], g[2]], r, 3, 3)
    return t
