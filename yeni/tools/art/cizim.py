#!/usr/bin/env python3
"""Yeni oyunun kendine özgü küçük çizimleri ve eski çizimlerin temizlenmiş kopyaları.
Kullanım: python3 yeni/tools/art/cizim.py      (çıktı: yeni/assets/)
Kök `tools/art/ortam` araçlarını yalnız okur; kök dosyalar değişmez."""
import inspect
import math
import os
import random
import shutil
import sys

import numpy as np
from PIL import Image

BURASI = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.normpath(os.path.join(BURASI, '../../..'))
CIKTI = os.path.join(KOK, 'yeni/assets')
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(KOK, 'tools/art/ortam'))
import baslangic  # noqa: E402
import orman  # noqa: E402
from ortam_cizim import AILE, Tuval, gurultu, kume, ot, tek  # noqa: E402

G, K, A_, O, T, S_, M, P, GO, LA, KU = (AILE[k] for k in (
    'govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba', 'kumas'))


def yaz(t, yol):
    yol = os.path.join(CIKTI, yol)
    os.makedirs(os.path.dirname(yol), exist_ok=True)
    (Image.fromarray(t.a, 'RGBA') if isinstance(t, Tuval) else t).save(yol, optimize=True)


def yan(kareler):
    w, h = kareler[0].w, kareler[0].h
    t = Tuval(w * len(kareler), h)
    for i, k in enumerate(kareler):
        t.koy(k, i * w, 0)
    return t


def desen(satirlar, renk):
    t = Tuval(max(len(s) for s in satirlar), len(satirlar))
    for y, s in enumerate(satirlar):
        for x, c in enumerate(s):
            if c != '.':
                t.nokta(x, y, renk[c])
    return t


# --- hurda: tek para birimi. Dişli, somun, kırık sac; koyu kontur, tek parlak nokta ---
HURDA = [
    ["...kk.....", "..kPPk.kk.", ".kkPQPkPk.", "kPPQRQPPk.", "kPQkkQQPkk", ".kQkkQPQPk", "kPPQQQPPPk", "kPkPPPkkk.", ".k.kPk....", "....k....."],
    ["..........", "...kkkk...", "..kSTTSk..", ".kSTSSSRk.", ".kTSkkSRk.", ".kSSkkSRk.", ".kRSSSRRk.", "..kRRRRk..", "...kkkk...", ".........."],
    ["..........", ".kk.......", ".kTkkkk...", ".kSTSSTkk.", "..kPSSSSTk", "..kPPSSSSk", ".kPQPPSSRk", ".kkkPQPRk.", "....kkkk..", ".........."],
]
HR = {'k': (30, 20, 17), 'P': P[2], 'Q': P[4], 'R': M[1], 'S': M[2], 'T': M[5]}


def yuva():
    """Boş ödeme yuvası: hurdanın kaba silueti, içi koyu, kenarı açık."""
    s = ["...oooooo...", "..o......o..", ".o........o.", "o..........o", "o..........o", "o..........o", "o..........o",
         "o..........o", "o..........o", ".o........o.", "..o......o..", "...oooooo..."]
    t = desen(s, {'o': KU[3]})
    for y in range(1, 11):
        xs = [x for x in range(12) if s[y][x] == 'o']
        for x in range(xs[0] + 1, xs[-1]):
            t.a[y, x] = (*GO[0], 150)
    return t


# --- çanta (gösterge): içi görünen bez sırt çantası ---
C1 = [(46, 36, 24), (79, 62, 42), (125, 100, 66), (168, 138, 92), (196, 168, 120)]


def canta():
    w, h = 60, 52
    arka, on = Tuval(w, h), Tuval(w, h)
    for y in range(8, h - 1):
        e = 3 if y < 12 else (2 if y > h - 5 else 1)
        for x in range(e + 2, w - e - 2):
            arka.nokta(x, y, GO[0] if 12 <= y < h - 6 and 8 <= x < w - 8 else C1[1])
    for x in range(8, w - 8):                                              # içerinin üst gölgesi
        arka.nokta(x, 12, (12, 9, 8))
    # ön çerçeve: kenar dikişi, alt cep, askı
    for y in range(8, h):
        for x in range(w):
            d = min(x - 2, w - 3 - x, h - 1 - y)
            if d < 0 or (y < 11 and d < 2 - (y - 8)):
                continue
            ic = 8 <= x < w - 8 and 13 <= y < h - 7
            if ic:
                continue
            c = C1[0] if d == 0 or y == 8 else (C1[4] if x < 5 or y == 9 else (C1[3] if x < w * 0.55 else C1[2]))
            if (y == 12 or y == h - 7) and 7 < x < w - 8:
                c = C1[0]
            if x in (7, w - 8) and 12 < y < h - 6:
                c = C1[0]
            on.nokta(x, y, c)
    for x in range(10, w - 10, 4):                                         # dikiş
        on.nokta(x, h - 4, C1[1])
        on.nokta(x + 1, h - 4, C1[1])
    for i in range(22):                                                    # sap
        a = math.pi * i / 21
        x, y = w / 2 - math.cos(a) * 11, 9 - math.sin(a) * 8
        on.kutu(round(x), round(y), 2, 2, C1[0])
        on.nokta(round(x), round(y), C1[2])
    for x in (12, w - 16):                                                 # kayış ve toka
        on.kutu(x, 7, 4, 7, C1[0])
        on.kutu(x + 1, 7, 2, 6, C1[2])
        on.kutu(x, 12, 4, 3, M[1])
        on.kutu(x + 1, 13, 2, 1, M[4])
    return arka, on


# --- zombi yuvası: devrilmiş kökün altında açılmış çukur ---
def yuva_zombi(faz):
    r = random.Random(77)
    w, h = 190, 104
    t = Tuval(w, h)
    n = gurultu(w, h, 9, r)
    cx = w / 2
    def ust(x):
        f = abs(x - cx) / (w / 2)
        return h - 1 - (74 - 6 * faz) * max(0, 1 - f ** 2.1) - 5 * math.sin(x * 0.21) * (1 - f)
    for x in range(w):
        for y in range(max(0, int(ust(x))), h):
            d = y - ust(x)
            v = 4.2 - d / 15 + (n[y, x] - 0.5) * 2.4 - (x - cx) / w
            t.nokta(x, y, T[max(0, min(5, int(v)))])
    rx, ry = 33, 45 - 2 * faz                                              # ağız
    for x in range(w):
        for y in range(h):
            e = math.hypot((x - cx + 4) / (rx + 5 * n[y, x]), (y - h + 1) / (ry + 5 * n[y, x]))
            if e < 1.0:
                t.nokta(x, y, GO[0] if e < 0.8 else (GO[1] if e < 0.92 else T[1]))
    for i in range(17):                                                    # kökler: ağızdan dışa saçılır
        a = math.pi * (0.06 + 0.88 * i / 16) + r.uniform(-0.06, 0.06)
        x, y = cx - 4 + math.cos(a) * (rx - 2), h - 1 - math.sin(a) * (ry - 1)
        kal, yon = r.choice((3, 4, 5)), a
        for j in range(r.randint(16, 40)):
            k = max(1, round(kal * (1 - j / 42)))
            t.kutu(round(x), round(y), k, k, G[1])
            t.nokta(round(x), round(y), G[3])
            yon += r.uniform(-0.16, 0.16) - (0.02 if a < math.pi / 2 else -0.02)
            x, y = x + math.cos(yon), y - math.sin(yon)
        if i % 3 == 1:                                                     # ağza sarkan ince kök
            x, y = cx - 4 + math.cos(a) * (rx - 1), h - 1 - math.sin(a) * (ry - 1)
            for j in range(r.randint(5, 13)):
                t.nokta(round(x + math.sin(j * 0.6)), round(y + j), G[2])
    for _ in range(9):                                                     # kumaş paçavrası ve kurumuş leke
        x = round(r.gauss(cx, 46))
        y = min(h - 2, int(ust(min(w - 1, max(0, x)))) + r.randint(6, 26))
        t.kutu(x, y, r.randint(2, 5), 1, r.choice((K[0], K[1], KU[0], KU[1])))
    for x in range(4, w - 4, 9):
        if abs(x - cx) > rx + 6:
            ot(t, x, h - 1, r.uniform(5, 11), [O[0], O[1], O[1], O[2]], r, 4, 3)
    return t


def yuva_goz():
    t = Tuval(190, 104)
    for x, y in ((82, 78), (87, 78), (98, 86), (102, 86)):
        t.nokta(x, y, LA[2])
        t.nokta(x + 1, y, LA[1])
    return t


# --- onarılmış kulübe: çakma pencere yerine cam, kapı kapalı, boynuz yok ---
def kulube():
    s = inspect.getsource(orman.sus_kulube)
    i, j = s.index('    # boynuz'), s.index('    # soba borusu')
    s = s[:i] + s[j:]
    d = dict(vars(orman))
    exec(s, d)
    t = tek(130, 100, d['sus_kulube'], 309)
    isik = Tuval(130, 100)
    def pencere(x, y, w, h):
        t.kutu(x - 3, y - 3, w + 6, h + 6, G[1])
        t.kutu(x - 2, y - 2, w + 4, 1, G[4])
        t.kutu(x, y, w, h, LA[1])
        t.kutu(x, y, w, h // 2, LA[2])
        t.kutu(x + w // 2, y, 1, h, G[1])
        t.kutu(x, y + h // 2, w, 1, G[1])
        t.kutu(x - 3, y + h + 3, w + 6, 2, G[3])
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if xx != x + w // 2 and yy != y + h // 2:
                    isik.nokta(xx, yy, LA[2])
    pencere(29, 60, 16, 12)
    kx, tb = 66, 99
    t.kutu(kx - 2, 56, 24, tb - 59, G[0])
    for x in range(20):
        t.kutu(kx + x, 58, 1, tb - 61, G[1] if x % 5 == 4 else G[3 if x % 5 == 0 else 2])
    for y in (64, 84):
        t.kutu(kx, y, 16, 2, M[1])
        t.kutu(kx, y, 16, 1, M[2])
    t.kutu(kx + 16, 74, 2, 3, LA[1])
    # kapı önü: iki basamak ve asılı fener
    t.kutu(kx - 4, tb - 4, 28, 2, S_[3])
    t.kutu(kx - 6, tb - 2, 32, 2, S_[2])
    t.kutu(kx + 25, 60, 4, 1, G[0])
    t.kutu(kx + 27, 61, 3, 5, LA[1])
    t.nokta(kx + 28, 63, LA[3])
    isik.kutu(kx + 27, 61, 3, 5, LA[2])
    return t, isik


def kopya_kare(yol, kutular):
    """Eski çizimden kareler keser: [(x, y, w, h), ...] yan yana."""
    im = Image.open(os.path.join(KOK, 'assets', yol)).convert('RGBA')
    w, h = kutular[0][2:]
    c = Image.new('RGBA', (w * len(kutular), h))
    for i, (x, y, ww, hh) in enumerate(kutular):
        c.paste(im.crop((x, y, x + ww, y + hh)), (i * w, 0))
    return c


def tezgahlar():
    """Tezgâh: 0 boş raf, 1..3 asılı alet. Alet sayısı çizimden okunur."""
    kap = np.array(Image.open(os.path.join(KOK, 'assets/environment/stand_tool/stand_tool.png')).convert('RGBA'))
    kap2 = kap.copy()
    kap2[6:23, 7:42] = (*GO[1], 255)
    kap2[6:7, 7:42] = (*GO[0], 255)
    cekic = np.array(Image.fromarray(desen(CEKIC_DIK, CR).a, 'RGBA'))
    kareler = []
    for n in range(4):
        k = kap2.copy()
        for i in range(n):
            x = 9 + i * 11
            m = cekic[..., 3] > 0
            k[7:7 + cekic.shape[0], x:x + cekic.shape[1]][m] = cekic[m]
        kareler.append(k)
    yaz(Image.fromarray(np.concatenate(kareler, 1), 'RGBA'), 'yapi/tezgah_cekic.png')
    sil = np.array(Image.open(os.path.join(KOK, 'assets/environment/stand_weapon/stand_weapon.png')).convert('RGBA'))
    # tüfekler x=11, 18.., 26.., 33..: bir tüfeğin sütunlarını silip arkadaki tezgâhı yeniden çizer
    bos = sil.copy()
    bos[0:41, 11:38] = 0
    bos[0:12, 0:12] = sil[0:12, 0:12]
    for y in range(11, 16):
        bos[y, 9:42] = sil[y, 8]
    for y in range(30, 33):
        bos[y, 9:41] = (*G[1], 255)
    bos[36:46, 14:33] = sil[36:46, 14:33]
    kareler = []
    for n in range(4):
        k = bos.copy()
        for i in range(n):
            a, b = (11, 15) if i == 0 else ((18, 23) if i == 1 else (26, 31))
            p = sil[0:36, a:b]
            m = p[..., 3] > 0
            k[0:36, a:b][m] = p[m]
        kareler.append(k)
    yaz(Image.fromarray(np.concatenate(kareler, 1), 'RGBA'), 'yapi/tezgah_silah.png')


CR = {'k': (30, 20, 17), 'm': M[2], 'M': M[4], 'w': G[4], 'W': G[3]}
CEKIC_DIK = [".kkkkkkk.", "kMMMMMMmk", "kmmmmmmmk", ".kkkWwkk.", "...kWwk..", "...kWwk..", "...kWwk..", "...kWwk..", "...kWwk..", "...kWwk..",
             "...kWwk..", "....kk..."]
CEKIC_YER = ["..........kkk.", ".........kMMmk", ".kkkkkkkkkMMmk", "kwwwwwwwwwMMmk", "kWWWWWWWWWMmmk", ".kkkkkkkkkMmmk", ".........kMmmk", "..........kkk."]


def kaziklar():
    """Açılan inşaat yeri: iki kazık, aralarında sarkan ip, bir kırmızı çaput."""
    t = Tuval(56, 20)
    for x in (4, 48):
        for y in range(4, 20):
            t.kutu(x, y, 3, 1, G[2])
            t.nokta(x, y, G[4])
            t.nokta(x + 2, y, G[1])
        t.kutu(x, 3, 3, 1, G[4])
    for x in range(7, 48):
        y = 7 + 5 * (1 - ((x - 27.5) / 20.5) ** 2)
        t.nokta(x, round(y), KU[3])
    for x in range(26, 31):
        t.kutu(x, 12, 1, 5 - (x - 26) % 2, K[3])
    r = random.Random(4)
    for x in (4, 50, 28):
        ot(t, x, 19, 5, O[1:4], r, 4, 4)
    return t


def cadir_bayraksiz():
    a = np.array(Image.open(os.path.join(KOK, 'assets/environment/survivor_camp/survivor_camp.png')).convert('RGBA'))
    a[0:9, 37:48] = 0
    return Image.fromarray(a, 'RGBA')


def kamyonet():
    """Bozuk araç; kapısında yarısı kazınmış Atlas amblemi (daire içinde dağ)."""
    im = kopya_kare('environment/kasaba/ortam/kaynak_metal_a.png', [(0, 0, 126, 42)])
    a = np.array(im)
    for x, y in ((62, 20), (63, 19), (64, 19), (65, 20), (61, 21), (61, 22), (62, 23), (63, 22), (64, 21), (63, 24), (65, 22)):
        a[y, x] = (*S_[5], 255)
    return Image.fromarray(a, 'RGBA')


def orman_yakin():
    s = inspect.getsource(baslangic.orman_yakin).replace('((210, 330), (505, 585), (842, 900))', '()')
    d = dict(vars(baslangic))
    exec(s, d)
    return d['orman_yakin']()


def agaclar():
    baslangic.kertik = lambda *a: None
    baslangic.yigin = lambda *a: None
    for ad, w, h, y, tohum in (('a', 148, 150, K[1:6], 101), ('b', 148, 138, A_[1:6], 131), ('c', 116, 128, None, 105)):
        f = baslangic.odun_kuru(3 if y else 4, y)
        yaz(yan([tek(w, h, lambda t, r, i=i: f(t, r, i), tohum + i) for i in (0, 2)]), f'dunya/agac_{ad}.png')


def dugmeler():
    """Öde düğmesi (boş, basılı) ve duraklat: sade, piksel kenarlı yuvarlak."""
    def disk(cap, basili):
        t = Tuval(cap, cap)
        m = (cap - 1) / 2
        for y in range(cap):
            for x in range(cap):
                e = math.hypot(x - m, y - m) / (cap / 2)
                if e <= 1:
                    c = GO[0] if e > 0.95 else ((KU[1] if basili else KU[3]) if e > 0.87 else (GO[0] if e > 0.81 else (GO[2] if basili else GO[1])))
                    t.nokta(x, y, c)
        return t
    kareler = []
    for basili in (False, True):
        t = disk(64, basili)
        d = (np.array(Image.fromarray(desen(HURDA[0], HR).a, 'RGBA')).repeat(3, 0).repeat(3, 1))
        y0 = 18 if basili else 16
        m = d[..., 3] > 0
        t.a[y0:y0 + 30, 17:47][m] = d[m]
        kareler.append(t)
    yaz(yan(kareler), 'arayuz/ode.png')
    t = disk(28, False)
    for x in (10, 15):
        t.kutu(x, 9, 3, 10, KU[3])
    yaz(t, 'arayuz/duraklat.png')


def kopyalar():
    for hedef, adlar in {
        'karakter': ['characters/player/player_%s' % a for a in ('idle', 'walk', 'run', 'interact', 'injured', 'death')]
        + ['units/worker/worker_%s' % a for a in ('idle', 'walk', 'work', 'injured')]
        + ['units/soldier/soldier_%s' % a for a in ('idle', 'walk', 'attack', 'injured')]
        + ['zombies/walker/walker_%s' % a for a in ('idle', 'walk', 'attack', 'hit', 'death')]
        + ['zombies/runner/runner_%s' % a for a in ('run', 'walk', 'attack', 'hit', 'death')],
        'ortam': ['environment/baslangic/ortam/%s' % a for a in ('uzak', 'orman_uzak', 'orman_orta', 'zemin', 'zemin_ot', 'on_plan')]
        + ['environment/ortak/ortam/%s' % a for a in ('bulut', 'bulut_alcak', 'isik_yer')] + ['environment/orman/ortam/sis'],
        'dunya': ['environment/baslangic/ortam/%s' % a for a in ('gecis', 'sus_cali_a', 'sus_cali_b', 'sus_cali_c', 'sus_ot', 'sus_kutuk', 'sus_taslar', 'sus_yer')]
        + ['environment/orman/ortam/%s' % a for a in ('sus_egrelti_a', 'sus_egrelti_b', 'sus_fidan_a', 'sus_fidan_b', 'sus_kaya', 'sus_devrik', 'sus_ates')]
        + ['environment/siginak/ortam/sus_cadir', 'environment/supply_cache/tahta'],
        'efekt': ['effects/%s/%s' % (a, a) for a in ('campfire', 'muzzle_flash', 'hit_spark', 'blood_zombie', 'dust')],
    }.items():
        os.makedirs(os.path.join(CIKTI, hedef), exist_ok=True)
        for a in adlar:
            shutil.copyfile(os.path.join(KOK, 'assets', a + '.png'), os.path.join(CIKTI, hedef, os.path.basename(a) + '.png'))


def main():
    kopyalar()
    yaz(yan([desen(s, HR) for s in HURDA]), 'arayuz/hurda.png')
    yaz(yuva(), 'arayuz/yuva.png')
    dugmeler()
    a, o = canta()
    yaz(a, 'arayuz/canta_arka.png')
    yaz(o, 'arayuz/canta_on.png')
    yaz(yan([yuva_zombi(0), yuva_zombi(1)]), 'dunya/yuva.png')
    yaz(yuva_goz(), 'dunya/yuva_goz.png')
    k, i = kulube()
    yaz(k, 'yapi/kulube.png')
    yaz(i, 'yapi/kulube_isik.png')
    tezgahlar()
    yaz(desen(CEKIC_YER, CR), 'dunya/yer_cekic.png')
    yaz(kopya_kare('environment/dropped_weapon/dropped_weapon.png', [(0, 0, 24, 36)]), 'dunya/yer_silah.png')
    yaz(kaziklar(), 'yapi/kaziklar.png')
    yaz(cadir_bayraksiz(), 'dunya/kamp_cadir.png')
    yaz(kamyonet(), 'dunya/kamyonet.png')
    yaz(orman_yakin(), 'ortam/orman_yakin.png')
    agaclar()
    # yapılar: her dosya yan yana kareler
    yaz(kopya_kare('buildings/headquarters/headquarters.png', [(144 * i, 0, 144, 108) for i in range(3)] + [(0, 108, 144, 108)]), 'yapi/karargah.png')
    yaz(kopya_kare('buildings/headquarters/headquarters_light.png', [(0, 0, 144, 108)]), 'yapi/karargah_isik.png')
    yaz(kopya_kare('buildings/headquarters/headquarters.png', [(144 * i, 540, 144, 108) for i in range(1, 6)]), 'yapi/karargah_yikik.png')
    D = 'buildings/wall/wall.png'
    # duvar: inşaat 0-2, kazık, taş dipli, hasarlı kazık, yıkık
    yaz(kopya_kare(D, [(0, 0, 24, 72), (24, 0, 24, 72), (48, 0, 24, 72), (0, 72, 24, 72), (0, 144, 24, 72), (0, 288, 24, 72), (96, 360, 24, 72)]), 'yapi/duvar.png')
    yaz(kopya_kare('buildings/watchtower/watchtower.png', [(48 * i, 0, 48, 168) for i in range(3)] + [(0, 168, 48, 168)]), 'yapi/kule.png')
    yaz(kopya_kare('environment/baslangic/ortam/kaynak_metal_a.png', [(110 * i, 0, 110, 42) for i in range(3)]), 'dunya/enkaz_a.png')
    yaz(kopya_kare('environment/orman/ortam/kaynak_metal_a.png', [(124 * i, 0, 124, 56) for i in range(3)]), 'dunya/enkaz_b.png')


if __name__ == '__main__':
    main()
