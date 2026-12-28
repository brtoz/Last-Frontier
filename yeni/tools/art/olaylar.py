"""Baskın, patlama, araç ve yolculuk anlarının çizimleri; uygulama simgesi. `cizim.py` çağırır.
Dil `yerlesim.py` ile aynıdır: palet dizileri, düzenli noktayla geçiş, alfa yalnız 0/255 (duman ve ışık huzmesi dışında)."""
import math
import random

from PIL import Image

from ortam_cizim import AILE, BAYER, Tuval, gurultu

G, K, A_, O, T, S_, M, P, GO, LA, KU = (AILE[k] for k in (
    'govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba', 'kumas'))


def bayrak(kare):
    """Direğe çekilen düz turuncu bez (arma yok); üç kareyle dalgalanır."""
    t = Tuval(32, 24)
    f = kare * math.tau / 3
    for x in range(30):
        for y in range(18):
            if x > 26 and (y // 3 + kare) % 2:
                continue
            yy = 3 + y + round(2.0 * math.sin(x * 0.30 - f) * x / 14)
            g = math.sin(x * 0.30 - f + 0.9)
            t.nokta(x, yy, K[2] if y == 17 or g < -0.5 else (A_[2] if g > 0.75 and y > 1 else K[4 if y < 2 else 3]))
    return t


def aski(n):
    """Direğin yanındaki üç tüfeklik askı: `n` silahlı hazır. Tezgâhın panosu ve tüfeğiyle aynı dil."""
    from yerlesim import TUFEK, _desen
    t = Tuval(34, 26)
    t.kutu(0, 3, 32, 21, GO[1])
    t.kutu(1, 4, 30, 19, KU[2])                                            # soluk tahta: tomruk duvarın önünde seçilir
    for y in (9, 15, 21):
        t.kutu(1, y, 30, 1, KU[1])
    t.kutu(0, 1, 34, 3, G[3])                                              # üst kiriş direğe bağlı
    t.kutu(0, 1, 34, 1, G[4])
    for i in range(3):
        x = 5 + i * 10
        for y, s in enumerate(TUFEK):                                      # tüfeğin boş yeri: koyu gölgesi
            for xx, c in enumerate(s):
                if c != '.':
                    t.nokta(x - 1 + xx, 4 + y, G[1])
        if i < n:
            _desen(t, TUFEK, x - 1, 4)
    return t


def fener():
    """Elde ve arabada taşınan küçük fener."""
    t = Tuval(5, 8)
    t.kutu(1, 0, 3, 1, M[1])
    t.kutu(0, 1, 5, 1, GO[0])
    t.kutu(1, 2, 3, 4, LA[2])
    t.kutu(2, 3, 1, 2, LA[3])
    t.nokta(0, 3, GO[0])
    t.nokta(4, 3, GO[0])
    t.kutu(0, 6, 5, 1, GO[0])
    return t


# --- patlama: 10 kare, ateş topu yerden kabarır, dumana döner ---
PW, PH, PK = 170, 150, 10
ISI = [GO[0], GO[1], GO[2], S_[1], K[1], K[2], K[3], K[4], LA[2], LA[3]]


def patlama(kare, tohum=6):
    """İki ayrı top vardır (`tohum`), yan yana konunca birbirinin aynası çıkmaz. Sönerken tabandan yukarı, rüzgârla sağa çözülür."""
    r = random.Random(tohum)
    f = kare / (PK - 1)
    t = Tuval(PW, PH)
    n = gurultu(PW, PH, 15, r)
    n2 = gurultu(PW, PH, 6, r)
    n3 = gurultu(PW, PH, 26, r)
    toplar = []
    for i in range(13):                                                    # her top kendi yönüne açılır, ortadakiler yükselir
        a = math.pi * (0.04 + 0.92 * i / 12)
        toplar.append((math.cos(a) * r.uniform(30, 52), math.sin(a) * r.uniform(28, 60), r.uniform(17, 26)))
    toplar += [(0, 26, 34), (-14, 44, 28), (12, 58, 25)]
    ac = 1 - (1 - min(1, f * 1.5 + 0.12)) ** 3
    sicak = 1.18 - 1.42 * f ** 0.7
    dy = int(18 * f)
    for y in range(PH):
        for x in range(PW):
            en = -1.0
            for bx, by, br in toplar:
                d = math.hypot(x - (PW / 2 + bx * ac), (PH - 6 - by * ac - dy * (by > 20)) - y)
                en = max(en, 1 - d / (br * (0.45 + 0.72 * ac)))
            en += (n[y, x] - 0.5) * 0.55 + (n2[y, x] - 0.5) * 0.25
            if en <= 0.05:
                continue
            if f > 0.4:                                                    # bütün kümeler hâlinde: kenardan ve sol alttan başlar
                kalan = 0.55 * min(1, en * 1.6) + 0.5 * n3[y, x] + 0.22 * ((PH - y) / PH - 0.4) + 0.16 * (x / PW - 0.5) + 0.05 * BAYER[y % 4, x % 4]
                if kalan < (f - 0.4) * 1.5:
                    continue
            isi = sicak * (0.45 + 0.75 * min(1, en * 1.5)) + (n2[y, x] - 0.5) * 0.3 + (BAYER[y % 4, x % 4] - 0.5) * 0.09
            isi -= 0.25 * max(0, (PH - y) / PH - 0.45)                     # tepe önce kararır
            if f > 0.5:                                                    # sönen duman kapkara leke olmasın: üstü açık, altı koyu
                isi = max(isi, 0.08 + 0.34 * n2[y, x] + 0.16 * (n[y, x] - 0.5) + 0.12 * ((PH - y) / PH - 0.3) + (BAYER[y % 4, x % 4] - 0.5) * 0.09)
                isi = min(isi, 0.39) if f > 0.6 else isi
            t.nokta(x, y, ISI[max(0, min(len(ISI) - 1, int(isi * len(ISI))))])
    return t


def duman():
    """Yükselen dumanın üç topağı: yarı saydam, tırtıklı."""
    r = random.Random(3)
    u = 48
    t = Tuval(u * 3, u)
    n = gurultu(u * 3, u, 9, r)
    for i in range(3):
        for y in range(u):
            for x in range(u):
                k = n[y, i * u + x]
                d = math.hypot(x - 23.5, y - 23.5) / 22 + (k - 0.5) * 0.7
                if d < 0.92 - 0.1 * BAYER[y % 4, x % 4]:
                    t.nokta(i * u + x, y, (255, 255, 255) if y - x * 0.4 < 8 + k * 18 + 6 * BAYER[y % 4, x % 4] else (205, 200, 196))
    return t


def yanik():
    """Patlamanın yerdeki izi: ortası kömür, kenarı noktalanarak açılan is; içinde birkaç kor."""
    r = random.Random(12)
    w, h = 300, 22
    t = Tuval(w, h)
    n = gurultu(w, h, 9, r)
    for y in range(h):
        for x in range(w):
            d = math.hypot((x - w / 2) / (w / 2), y / h * 0.9) + (n[y, x] - 0.5) * 0.35
            if d < 0.55 + 0.42 * (1 - BAYER[y % 4, x % 4]):
                t.nokta(x, y, GO[0] if d < 0.5 else GO[1])
    for _ in range(26):
        x, y = w / 2 + r.gauss(0, 46), r.randint(0, 6)
        t.kutu(x, y, r.choice((1, 2)), 1, K[r.choice((2, 3, 3, 4))])
    return t


def alev(kare):
    """Patlamadan sonra yer yer süren küçük alev."""
    s = [["...a....", "...aa...", "..abba..", ".aabcba.", ".abccba.", "..bccb.."], ["....a...", "..a.a...", "..aaba..", ".abbcba.", ".abccba.", "..bccb.."],
         ["........", "...a.a..", "..abaa..", ".abcbba.", ".abccba.", "..bccb.."]][kare]
    t = Tuval(8, 6)
    for y, q in enumerate(s):
        for x, c in enumerate(q):
            if c != '.':
                t.nokta(x, y, {'a': K[3], 'b': LA[2], 'c': LA[3]}[c])
    return t


GOZLER = [(-20, 30), (3, 45), (16, 23), (-9, 52), (-4, 19), (18, 37)]


def yuva_uyan(kac, w, h, cx):
    """Baskında uyanan gözler: her çift içeride bekleyen bir paydır, zombi çıktıkça söner."""
    t = Tuval(w, h)
    for x, y in GOZLER[:kac]:
        for k in (0, 6):
            t.kutu(cx + x + k, h - y, 3, 2, LA[2])
            t.nokta(cx + x + k + (2 if k else 0), h - y, LA[0])
            t.nokta(cx + x + k + 1, h - y + 1, LA[3])
    return t


def yikik_agac(t, x0, x1, y, r):
    """Patlamanın yanında kalan gövde: `y`nin üstü kopmuş, kalanı kömür."""
    for yy in range(t.h):
        for x in range(x0, x1):
            if not t.dolu(x, yy):
                continue
            if yy < y + (x * 5) % 7 + 3 * math.sin(x):
                t.sil(x, yy)
            elif yy < t.h - 64:
                t.nokta(x, yy, GO[0] if (x + yy) % 3 else GO[2])
                if r.random() < 0.02:
                    t.nokta(x, yy, K[3])


# --- araç: onarım yerine konan parçalar ve far huzmesi ---
def arac_parca(asama):
    """0 yedek teker ve kriko, 1 motor parçası, takım çantası, 2 iki cam: işin yanında yerde durur, bitince takılır."""
    w, h = 44, 26
    t = Tuval(w, h)
    tb = h - 1
    if asama == 0:
        for y in range(-10, 11):
            for x in range(-10, 11):
                d = math.hypot(x, y)
                if d < 10.3:
                    t.nokta(12 + x, tb - 10 + y, GO[1] if d > 6 else (M[1] if d > 5 else (P[2] if d > 2 else M[3])))
                if 7 < d < 8.2 and x + y < -4:
                    t.nokta(12 + x, tb - 10 + y, GO[2])
        t.kutu(28, tb - 1, 12, 2, M[1])                                    # kriko
        t.cizgi(29, tb - 2, 38, tb - 9, M[3], 2)
        t.cizgi(38, tb - 2, 29, tb - 9, M[2], 2)
        t.kutu(27, tb - 11, 13, 2, M[4])
        t.kutu(40, tb - 6, 4, 1, M[3])
    elif asama == 1:
        t.kutu(2, tb - 3, 24, 2, G[3])                                     # kalasın üstünde motor bloğu
        t.kutu(2, tb - 1, 3, 2, G[1])
        t.kutu(22, tb - 1, 3, 2, G[1])
        t.kutu(5, tb - 13, 17, 10, M[1])
        t.kutu(5, tb - 13, 17, 1, M[4])
        for x in (7, 11, 15, 19):
            t.kutu(x, tb - 16, 2, 4, M[3])
            t.nokta(x, tb - 16, M[5])
        t.kutu(6, tb - 8, 15, 1, GO[1])
        t.kutu(6, tb - 6, 15, 1, P[2])
        t.kutu(21, tb - 11, 4, 4, P[3])
        t.kutu(30, tb - 7, 13, 8, K[2])                                    # takım çantası
        t.kutu(30, tb - 7, 13, 1, K[4])
        t.kutu(34, tb - 10, 5, 1, GO[1])
        t.kutu(34, tb - 9, 1, 2, GO[1])
        t.kutu(38, tb - 9, 1, 2, GO[1])
        t.kutu(36, tb - 5, 2, 2, M[4])
    else:
        for x0 in (3, 14):                                                 # yaslı duran iki cam
            for y in range(19):
                for x in range(18):
                    e = x0 + x + (18 - y) * 0.3
                    kenar = x in (0, 17) or y in (0, 18)
                    t.nokta(e, tb - 18 + y, GO[1] if kenar else ((176, 196, 188) if (x + y) % 9 in (0, 1) and y < 14 else (110, 128, 122)))
        t.kutu(2, tb - 1, 36, 2, G[2])
        t.kutu(2, tb - 1, 36, 1, G[3])
    return t


def far_huzme():
    """Farın açtığı ışık: burundan ileri açılan, basamaklı sönen huzme."""
    w, h = 190, 64
    im = Image.new('RGBA', (w, h))
    p = im.load()
    for x in range(w):
        yar = 3 + x * 0.17
        for y in range(h):
            d = (y - 22 - x * 0.09) / yar
            if abs(d) < 1:
                k = (1 - x / w) ** 1.3 * (1 - d * d) ** 0.7
                k = math.floor(k * 8 + BAYER[y % 4, x % 4]) / 8
                if k > 0:
                    p[x, y] = (255, 226, 150, int(150 * k))
    return im


# --- uygulama simgesi: ormanda fenerini kaldırmış lider; eski oyunun çit ve ateşinden ilk bakışta ayrılır ---
SK = 54                                                                    # 432 px = 54 kare x 8
CEYIZ = [(16, 34, 38), (24, 50, 53), (38, 74, 72), (66, 108, 96), (112, 146, 114)]
KABAN = [(27, 23, 44), (48, 42, 78), (72, 62, 112), (98, 88, 140)]
TEN = [(160, 92, 66), (214, 146, 104), (240, 184, 138)]
FX, FY = 36, 21                                                            # fenerin ortası


def simge_arka():
    t = Tuval(SK, SK)
    for y in range(SK):
        for x in range(SK):
            d = math.hypot(x - FX, y - FY)
            v = 4.7 - d / 6.0
            t.nokta(x, y, CEYIZ[max(0, min(4, int(v + BAYER[y % 4, x % 4])))])
    for x0, tepe in ((6, 14), (14, 22), (47, 15), (27, 25), (53, 24)):      # çam siluetleri
        for y in range(tepe, SK):
            yar = (y - tepe) * 0.24 + 0.4 - ((y - tepe) % 5) * 0.32
            for x in range(round(x0 - max(0, yar)), round(x0 + max(0, yar)) + 1):
                t.nokta(x, y, (11, 24, 28))
    t.kutu(0, 46, SK, 8, (11, 24, 28))
    return t


def simge_on():
    t = Tuval(SK, SK)
    GK = (13, 11, 18)
    def oval(cx, cy, rx, ry, renk):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                if math.hypot((x - cx) / rx, (y - cy) / ry) <= 1.02:
                    t.nokta(x, y, renk(x, y) if callable(renk) else renk)
    # gövde: omuzdan aşağısı maskenin dışına taşar
    for y in range(31, SK):
        yar = min(9.5, 6.5 + (y - 31) * 0.9)
        for x in range(round(21 - yar) - 1, round(21 + yar) + 2):
            u = (x - 21) / yar
            t.nokta(x, y, GK if abs(u) > 1 else KABAN[3 if u > 0.72 else (2 if u > 0.1 else 1)])
    for y in range(35, 47):                                                # sırt çantası
        for x in range(7, 14):
            t.nokta(x, y, GK if x == 7 or y in (35, 46) else KU[1 if x < 11 else 2] if y != 40 else KU[0])
    # fener kolu: omuzdan yukarı, ele
    for i in range(15):
        x, y = 25 + i * 0.72, 36 - i * 0.5
        t.kutu(x - 1, y - 2, 5, 6, GK)
    for i in range(15):
        x, y = 25 + i * 0.72, 36 - i * 0.5
        t.kutu(x, y - 1, 3, 4, KABAN[2])
        t.kutu(x, y - 1, 3, 1, KABAN[3])
    t.kutu(34, 26, 5, 5, GK)
    t.kutu(35, 27, 3, 3, TEN[2])
    # baş: sağa bakar, yüzü fenerden aydınlık
    oval(21, 21, 8.6, 9.4, GK)
    oval(22, 22, 7, 7.6, lambda x, y: TEN[2] if x > 25 else (TEN[1] if x > 21 else TEN[0]))
    for y in range(12, 30):
        for x in range(12, 31):
            if math.hypot((x - 20.5) / 7.8, (y - 20.5) / 8.4) <= 1.02 and (y < 18 or x < 19 - max(0, y - 25)):
                t.nokta(x, y, G[2] if (y < 15 and x > 18) or (x + y) % 7 == 0 else G[1])
    t.kutu(18, 21, 2, 4, TEN[0])                                           # kulak, göz, burun
    t.kutu(25, 21, 2, 3, GK)
    t.kutu(29, 22, 1, 3, TEN[2])
    # atkı
    for y in range(28, 34):
        for x in range(13, 30):
            if abs(x - 21) <= 8 - (y == 28) - (y == 33):
                t.nokta(x, y, GK if y == 33 else (K[4] if y < 30 else K[3]))
    for y in range(32, 41):
        t.kutu(14 - (y > 36), y, 4, 1, K[3 if y % 3 else 2])
    # fener
    t.kutu(FX - 1, FY - 8, 3, 1, GK)
    t.kutu(FX - 2, FY - 7, 1, 2, GK)
    t.kutu(FX + 2, FY - 7, 1, 2, GK)
    t.kutu(FX - 4, FY - 5, 9, 11, GK)
    t.kutu(FX - 3, FY - 3, 7, 7, LA[2])
    t.kutu(FX - 2, FY - 2, 5, 5, LA[3])
    t.kutu(FX - 1, FY - 1, 3, 3, (255, 250, 226))
    t.kutu(FX - 3, FY - 4, 7, 1, KU[3])
    t.kutu(FX - 3, FY + 4, 7, 1, KU[2])
    return t


def buyut(t, k):
    return Image.fromarray(t.a, 'RGBA').resize((t.w * k, t.h * k), Image.NEAREST)


def simge():
    """[(yol, görüntü)]: adaptive katmanlar, tek renk katman, eski tip 192 ve proje simgesi."""
    ar, on = simge_arka(), simge_on()
    tek_renk = Image.new('RGBA', (432, 432))
    o = buyut(on, 8)
    p, q = o.load(), tek_renk.load()
    for y in range(432):                                                   # kontur boşluk kalır: başı, kolu, feneri ayırır
        for x in range(432):
            if p[x, y][3] and sum(p[x, y][:3]) > 60:
                q[x, y] = (255, 255, 255, 255)
    tam = Image.alpha_composite(buyut(ar, 8), o).crop((72, 72, 360, 360))   # başlatıcının gösterdiği orta kare (36 kare)
    kucuk = tam.resize((36, 36), Image.NEAREST).resize((180, 180), Image.NEAREST)
    ana = Image.new('RGBA', (192, 192))
    ana.paste(kucuk, (6, 6))
    for x, y in [(i, j) for i in range(4) for j in range(4 - i)]:           # köşeler basamaklı yuvarlak
        for a, b in ((x, y), (35 - x, y), (x, 35 - y), (35 - x, 35 - y)):
            ana.paste((0, 0, 0, 0), (6 + a * 5, 6 + b * 5, 11 + a * 5, 11 + b * 5))
    return [('simge/icon_bg_432.png', buyut(ar, 8)), ('simge/icon_fg_432.png', o), ('simge/icon_mono_432.png', tek_renk),
            ('simge/icon_192.png', ana), ('arayuz/simge.png', ana)]
