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
sys.path[:0] = [BURASI, os.path.join(KOK, 'tools/art/ortam')]
import baslangic  # noqa: E402
import olaylar  # noqa: E402
import orman  # noqa: E402
import yerlesim as ye  # noqa: E402
from ortam_cizim import AILE, Tuval, ot, tek  # noqa: E402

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


# --- hurda: tek para birimi. Dişli, somun, bükük boru; koyu kontur, tek parlak nokta ---
HURDA = [
    ["....kkkk....", ".kkkTRRkkkk.", ".kRTQQQQRPk.", ".kTQQQQQQPk.", "kkQQQkkQQPkk", "kTQQk..kQPPk", "kRQQk..kQPPk", "kkQQQkkQPPkk", ".kQQQQQPPPk.", ".kPPQQPPPPk.",
     ".kkkkPPkkkk.", "....kkkk...."],
    ["............", "...kkkkkk...", "..kZZYYYSk..", ".kZYYYYYYSk.", ".kYYkkkkYSk.", "kYYk....kYSk", "kYYk....kSSk", ".kYYkkkkSSk.", ".kSYYYYSSXk.", "..kSSSSXXk..",
     "...kkkkkk...", "............"],
    ["............", ".kkkkk......", "kZYYYSk.....", "kYSkSXkk....", "kSk.kYYXk...", ".k...kYYXk..", "......kYYXk.", ".......kYYk.", "...kkkkkYSk.", "..kTRQQQSXk.",
     "..kQPPPPXk..", "...kkkkkk..."],
]
HR = {'k': (30, 20, 17), 'P': P[2], 'Q': P[3], 'R': P[4], 'T': A_[5], 'X': M[1], 'S': M[2], 'Y': M[3], 'Z': M[5]}


def yuva():
    """Boş ödeme yuvası 16x16: iki kare. Koyu göz, açık halka; dolunca hurdanın kendisi oturur."""
    kareler = []
    for parlak in (0, 1):
        t = Tuval(16, 16)
        for y in range(16):
            for x in range(16):
                d = math.hypot(x - 7.5, y - 7.5)
                if d < 8.1:
                    t.nokta(x, y, GO[0] if d > 7.1 or d < 5.7 else (A_[5] if parlak else KU[3]))
        kareler.append(t)
    return yan(kareler)


# --- çanta (gösterge): ağzı açık bez çanta; hurda ağzından yığılır ---
C1 = [(46, 36, 24), (79, 62, 42), (125, 100, 66), (168, 138, 92), (196, 168, 120)]


def canta():
    w, h = 74, 78
    arka, on = Tuval(w, h), Tuval(w, h)
    cx, ag = (w - 1) / 2, 38                                               # ağız çizgisi
    for y in range(h):                                                     # arka: iç karanlık ve arka dudak
        for x in range(w):
            d = math.hypot((x - cx) / 31, (y - ag) / 8)
            if d < 1:
                arka.nokta(x, y, C1[0] if d > 0.93 else (C1[2] if y < ag - 4 and d > 0.76 else GO[0]))
    for y in range(ag, h):                                                 # ön yüz: ağızda büzülen, dibe doğru sarkan torba
        f = (y - ag) / (h - 1 - ag)
        yar = 31 + 5.5 * math.sin(f * 2.3) ** 1.2 - 16 * max(0, f - 0.7) ** 1.7 * 4
        for x in range(w):
            u = (x - cx) / yar
            if abs(u) > 1:
                continue
            ust = ag + 8 * math.sqrt(max(0, 1 - ((x - cx) / 31.2) ** 2)) if abs(x - cx) < 31 else ag + 1
            if y < ust:
                continue
            kenar = abs(u) > 0.965 or y == h - 1
            kat = math.sin(x * 0.55 + y * 0.09) * max(0.0, 1 - f * 1.8)    # ağızdaki büzgü kıvrımı
            isik = 3.1 - 1.9 * max(0, u + 0.2) + 0.7 * kat - 1.0 * max(0, f - 0.75) * 4
            c = 0 if kenar else (4 if y < ust + 1 else max(1, min(4, round(isik))))
            on.nokta(x, y, C1[c])
    for x in range(8, w - 8):                                              # ağzı çevreleyen ip
        y = ag + 13 + round(5 * math.sqrt(max(0, 1 - ((x - cx) / 33) ** 2))) - 4
        on.nokta(x, y, KU[3] if x % 4 else KU[0])
        on.nokta(x, y + 1, C1[0])
    for i in range(9):                                                     # sarkan iki ip ucu
        on.nokta(round(cx + 6 + i * 0.3), 56 + i, KU[3])
        on.nokta(round(cx + 9 + i * 0.55), 56 + i - 1, KU[2])
    on.kutu(cx + 5, 54, 5, 3, KU[2])
    for x in range(17, 29):                                                # yama: turuncu atkının kumaşı
        for y in range(59, 69):
            on.nokta(x, y, K[1] if x in (17, 28) or y in (59, 68) else K[3 if (x + y) % 5 else 4])
    return arka, on


# --- küçük kuş: 0-1 yerde, 2-4 uçuş ---
KUS = [["............", "............", "............", "............", "........kk..", "......kkkkA.", "...kkkkkkk..", "..kkkGGkk...", "kkkkGGkk....", "......k....."],
       ["............", "............", "............", "............", "............", "............", "...kkkkkk...", "..kkkGGkkk..", "kkkkGGkkkk..", "......k..A.."],
       ["....kk......", "....kkk.....", ".....kkk....", ".....kGk....", ".kkkkkkkkk..", "...kkkkkkkA.", "............", "............", "............", "............"],
       ["............", "............", "............", "............", ".kkkkkkkkk..", "..kkGGGkkkA.", "............", "............", "............", "............"],
       ["............", "............", "............", "............", ".kkkkkkkkk..", "...kkkkkkkA.", "....kGGk....", "....kGk.....", "...kkk......", "...kk......."]]


# --- onarılmış kulübe: çakma pencere yerine cam, kapı kapalı, boynuz yok ---
def kulube():
    s = inspect.getsource(orman.sus_kulube)
    i, j = s.index('    # boynuz'), s.index('    # soba borusu')
    s = s[:i] + s[j:]
    d = dict(vars(orman))
    exec(s, d)
    t = tek(130, 100, d['sus_kulube'], 309)
    isik = Tuval(130, 100)
    ye.pencere(t, isik, 29, 60, 16, 12)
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
    t.kutu(kx + 27, 61, 3, 5, KU[2])
    t.nokta(kx + 28, 63, KU[3])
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


CR = {'k': (30, 20, 17), 'm': M[2], 'M': M[4], 'w': G[4], 'W': G[3]}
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


def el_salla():
    """Araç giderken kalanlar: duruşun ilk karesine, gövdenin arkasından kalkan kol; iki kare."""
    for ad in ('villager', 'worker', 'soldier'):
        a = Image.open(os.path.join(CIKTI, 'karakter/%s_idle.png' % ad)).convert('RGBA').crop((0, 0, 72, 72))
        renk = [tuple(a.getpixel(p)[:3]) for p in ((31, 48), (29, 50), (35, 58))]
        kareler = []
        for ux, uy in ((45, 29), (49, 33)):
            t = Tuval(72, 72)
            for k in range(13):
                f = k / 12
                x, y = round(39 + (ux - 39) * f), round(47 + (uy - 47) * f)
                t.kutu(x - 2, y - 1, 5, 3, GO[1])
            for k in range(13):
                f = k / 12
                x, y = round(39 + (ux - 39) * f), round(47 + (uy - 47) * f)
                t.kutu(x - 1, y - 1, 3, 2, renk[0] if k % 3 else renk[1])
            t.kutu(ux - 2, uy - 5, 5, 5, GO[1])
            t.kutu(ux - 1, uy - 4, 3, 4, renk[2])
            kareler.append(Image.alpha_composite(Image.fromarray(t.a, 'RGBA'), a))
        o = Image.new('RGBA', (144, 72))
        for i, k in enumerate(kareler):
            o.paste(k, (72 * i, 0))
        yaz(o, 'karakter/%s_el.png' % ad)


def cadir_bayraksiz():
    a = np.array(Image.open(os.path.join(KOK, 'assets/environment/survivor_camp/survivor_camp.png')).convert('RGBA'))
    a[0:9, 37:48] = 0
    return Image.fromarray(a, 'RGBA')


def agaclar():
    baslangic.kertik = lambda *a: None
    baslangic.yigin = lambda *a: None
    for ad, w, h, y, tohum in (('a', 148, 150, K[1:6], 101), ('b', 148, 138, A_[1:6], 131), ('c', 116, 128, None, 105),
                              ('d', 132, 122, K[1:6], 217), ('e', 124, 150, None, 233), ('f', 184, 156, A_[1:6], 251)):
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
        d = desen(HURDA[0], HR).a.repeat(3, 0).repeat(3, 1)
        y0 = 16 if basili else 13
        m = d[..., 3] > 0
        t.a[y0:y0 + 36, 14:50][m] = d[m]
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
        'ortam': ['environment/baslangic/ortam/%s' % a for a in ('uzak', 'zemin', 'zemin_ot')]
        + ['environment/ortak/ortam/%s' % a for a in ('bulut',)] + ['environment/orman/ortam/sis'],
        'dunya': ['environment/baslangic/ortam/%s' % a for a in ('gecis', 'sus_cali_a', 'sus_cali_b', 'sus_cali_c', 'sus_ot', 'sus_kutuk', 'sus_taslar', 'sus_yer')]
        + ['environment/orman/ortam/%s' % a for a in ('sus_egrelti_a', 'sus_egrelti_b', 'sus_fidan_b', 'sus_kaya', 'sus_ates')]
        + ['environment/supply_cache/tahta'],
        'efekt': ['effects/%s/%s' % (a, a) for a in ('campfire', 'muzzle_flash', 'hit_spark', 'blood_zombie', 'dust', 'explosion')],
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
    yaz(yan([desen(s, {'k': GO[0], 'G': S_[1], 'A': A_[2]}) for s in KUS]), 'dunya/kus.png')
    yaz(yan([ye.yuva_zombi(0), ye.yuva_zombi(1)]), 'dunya/yuva.png')
    yaz(ye.yuva_goz(), 'dunya/yuva_goz.png')
    yaz(ye.yuva_acik(), 'dunya/yuva_acik.png')
    yaz(yan([ye.arac(a, t)[0] for a, t in ((0, 0), (1, 0), (2, 0), (3, 0), (3, 1))]), 'dunya/arac.png')
    i = ye.arac()[1]
    yaz(ye.arac_ic(), 'dunya/arac_ic.png')
    yaz(ye.direk_bayrak(), 'yapi/direk.png')
    yaz(yan([ye.fici_araba(k) for k in range(2)]), 'dunya/fici_araba.png')
    yaz(yan([olaylar.bayrak(k) for k in range(3)]), 'yapi/bayrak.png')
    yaz(olaylar.fener(), 'dunya/fener.png')
    yaz(yan([olaylar.patlama(k) for k in range(olaylar.PK)]), 'efekt/patlama.png')
    yaz(yan([olaylar.patlama(k, 15) for k in range(olaylar.PK)]), 'efekt/patlama_b.png')
    yaz(yan([olaylar.aski(k) for k in range(4)]), 'yapi/aski.png')
    yaz(yan([olaylar.alev(k) for k in range(3)]), 'efekt/alev.png')
    yaz(olaylar.duman(), 'efekt/duman.png')
    yaz(olaylar.yanik(), 'dunya/yanik.png')
    yaz(yan([olaylar.yuva_uyan(k, 60, 60, 30) for k in range(7)]), 'dunya/yuva_uyan.png')
    yaz(yan([olaylar.arac_parca(k) for k in range(3)]), 'dunya/arac_parca.png')
    yaz(olaylar.far_huzme(), 'dunya/far_huzme.png')
    for yol, im in olaylar.simge():
        yaz(im, yol)
    el_salla()
    yaz(i, 'dunya/arac_isik.png')
    k, i = kulube()
    yaz(k, 'yapi/kulube.png')
    yaz(i, 'yapi/kulube_isik.png')
    k, i = ye.konak()
    yaz(k, 'yapi/konak.png')
    yaz(i, 'yapi/konak_isik.png')
    yaz(ye.iskelet(), 'yapi/iskelet.png')
    yaz(ye.iskele(), 'yapi/iskele.png')
    yaz(ye.yikinti(), 'yapi/yikinti.png')
    for ad, dis in (('duvar_ic', 0), ('duvar_dis', 1)):
        yaz(yan([ye.duvar(k, dis) for k in range(5)] + [ye.duvar_yikik(dis)]), 'yapi/%s.png' % ad)
    for ad, silah in (('cekic', 0), ('silah', 1)):
        yaz(yan([ye.tezgah(silah, n) for n in range(4)]), 'yapi/tezgah_%s.png' % ad)
    yaz(desen(CEKIC_YER, CR), 'dunya/yer_cekic.png')
    yaz(kopya_kare('environment/dropped_weapon/dropped_weapon.png', [(0, 0, 24, 36)]), 'dunya/yer_silah.png')
    yaz(kaziklar(), 'yapi/kaziklar.png')
    yaz(cadir_bayraksiz(), 'dunya/kamp_cadir.png')
    for ad in ('orman_uzak', 'orman_orta', 'orman_yakin', 'on_plan'):
        yaz(getattr(ye, ad)(), 'ortam/%s.png' % ad)
    agaclar()
    # yapılar: her dosya yan yana kareler
    yaz(kopya_kare('buildings/watchtower/watchtower.png', [(48 * i, 0, 48, 168) for i in range(3)] + [(0, 168, 48, 168)]), 'yapi/kule.png')
    yaz(kopya_kare('environment/baslangic/ortam/kaynak_metal_a.png', [(110 * i, 0, 110, 42) for i in range(3)]), 'dunya/enkaz_a.png')
    yaz(kopya_kare('environment/orman/ortam/kaynak_metal_a.png', [(124 * i, 0, 124, 56) for i in range(3)]), 'dunya/enkaz_b.png')


if __name__ == '__main__':
    main()
