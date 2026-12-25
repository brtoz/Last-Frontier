"""Yapı çizimlerinin ortak araçları (yer altı, şehir, sığınak): beton, boru, kablo, moloz, lamba ışığı.
`ortam_cizim`in üstüne kurulur; renkler `AILE`'dendir. Belirlenimci (tohumlu)."""
import math

import numpy as np

from ortam_cizim import AILE, BAYER, Tuval, gurultu, kume, ot, rgb, tas

G, K, A_, O, T, S_, M, P, GO, L_ = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas', 'golge', 'lamba'))
KM = AILE['kumas']
# Kırmızı uyarı lambası (iki koyu ton sönük cam, iki açık ton ışık); `AmbienceLayer.glow` açık tonları gece de parlak tutar.
ALARM = [rgb(c) for c in ('#5a1f17', '#9c3322', '#e05a34', '#ff9a5c')]


def egim(t, x, y, w, h, ust, alt, r=None, leke=0.0):
    """Dikey geçişli dolgu (iki renk, düzenli noktayla)."""
    for yy in range(h):
        for xx in range(w):
            f = yy / max(1, h - 1)
            t.nokta(x + xx, y + yy, alt if f > BAYER[int(y + yy) % 4, int(x + xx) % 4] else ust)


def kutu3(t, x, y, w, h, renk, k=1):
    """Tek parça kutu: üst ve sol kenar açık, sağ ve alt koyu."""
    n = len(renk) - 1
    t.kutu(x, y, w, h, renk[k])
    t.kutu(x, y, w, 1, renk[min(n, k + 2)])
    t.kutu(x, y + 1, 1, h - 1, renk[min(n, k + 1)])
    t.kutu(x + w - max(1, w // 8), y + 1, max(1, w // 8), h - 1, renk[max(0, k - 1)])
    t.kutu(x, y + h - 1, w, 1, renk[max(0, k - 1)])


def beton(t, x, y, w, h, renk, k, r, kalip=(28, 22), leke=0.5, kenar=True):
    """Kalıp izli beton yüzey: derz, delik, akıntı lekesi; üstten ve soldan ışık."""
    n = len(renk) - 1
    g = gurultu(max(4, w), max(4, h), 13, r)
    for yy in range(h):
        for xx in range(w):
            q = k
            v = g[yy, xx] + (BAYER[(y + yy) % 4, (x + xx) % 4] - 0.5) * 0.25
            if v > 1 - leke * 0.36:
                q = k - 1
            elif v < leke * 0.30:
                q = min(n, k + 1) if v < leke * 0.22 else k
            if kalip:
                a, b = xx % kalip[0], yy % kalip[1]
                if a == 0 or b == 0:
                    q = k - 1
                elif (a in (4, kalip[0] - 4)) and (b in (4, kalip[1] - 4)):
                    q = k - 1
            if kenar:
                if yy == 0 or xx == 0:
                    q = min(n, k + 1)
                elif xx >= w - 2:
                    q = k - 1
            t.nokta(x + xx, y + yy, renk[max(0, min(n, q))])
    for _ in range(int(w * leke / 9)):                                     # akıntı
        px, u = x + r.randrange(max(1, w)), int(h * r.uniform(0.15, 0.6))
        for i in range(u):
            if r.random() < 0.8:
                t.nokta(px, y + 1 + i, renk[max(0, k - 1)])


def boru(t, x0, x1, y, d, renk, flans=0, r=None, dik=False):
    """Yatay (dik=True: dikey) boru; `flans` aralıkla bilezik."""
    n = len(renk) - 1
    for i in range(int(x0), int(x1)):
        f_ = flans and (i - int(x0)) % flans < 3
        dd = d + (2 if f_ else 0)
        for j in range(dd):
            g = j / max(1, dd - 1)
            k = n - 1 if g < 0.12 else (n if g < 0.28 else (n - 1 if g < 0.5 else (n - 2 if g < 0.8 else max(0, n - 3))))
            if f_ and (i - int(x0)) % flans == 2:
                k = max(0, k - 1)
            if r and r.random() < 0.03:
                k = max(0, k - 1)
            a, b = (i, y - (1 if f_ else 0) + j)
            t.nokta(b, a, renk[k]) if dik else t.nokta(a, b, renk[k])


def kablo(t, x0, y0, x1, y1, sark, c, kalin=1):
    """Sarkan kablo."""
    n = int(max(2, abs(x1 - x0), abs(y1 - y0), sark * 2))
    o = None
    for i in range(n + 1):
        f = i / n
        p = (round(x0 + (x1 - x0) * f), round(y0 + (y1 - y0) * f + 4 * sark * f * (1 - f)))
        if o:
            t.cizgi(o[0], o[1], p[0], p[1], c, kalin)
        o = p


def isik(t, cx, cy, rx, ry, c, guc=1.0, ustune=True, koni=None):
    """Düzenli noktalı ışık hâlesi; yalnız dolu pikselleri boyar (`ustune`). `koni`: aşağı açılan ışık (boy)."""
    if koni:
        for yy in range(koni):
            f = yy / koni
            g = rx * (0.18 + 0.82 * f)
            for xx in range(int(-g), int(g) + 1):
                v = (1 - f) * (1 - abs(xx) / (g + 1)) * guc
                X, Y = int(cx + xx), int(cy + yy)
                if v > BAYER[Y % 4, X % 4] and (not ustune or t.dolu(X, Y)):
                    t.nokta(X, Y, c)
        return
    for yy in range(int(-ry), int(ry) + 1):
        for xx in range(int(-rx), int(rx) + 1):
            d = math.hypot(xx / rx, yy / ry)
            X, Y = int(cx + xx), int(cy + yy)
            if (1 - d) * guc > BAYER[Y % 4, X % 4] and (not ustune or t.dolu(X, Y)):
                t.nokta(X, Y, c)


def moloz(t, x, taban, w, h, r, renk=None, demir=True):
    """Beton yığını: üst üste kırık plakalar, arada toz ve filiz demirleri."""
    renk = renk or S_
    for xx in range(int(-w / 2), int(w / 2)):
        f = 1 - (abs(xx) / (w / 2)) ** 1.7
        for yy in range(int(h * 0.55 * f)):
            t.nokta(x + xx, taban - yy, renk[0] if r.random() < 0.55 else renk[1])
    if demir:
        for _ in range(max(1, int(w / 26))):
            px, a = x + r.uniform(-0.3, 0.3) * w, r.uniform(-0.7, 0.7)
            py = taban - h * 0.5
            for i in range(int(h * r.uniform(0.6, 1.0))):
                a += r.uniform(-0.02, 0.10) * (1 if a > 0 else -1)
                px += math.sin(a)
                py -= math.cos(a)
                t.nokta(px, py, P[1] if i % 3 else P[2])
    for _ in range(max(4, int(w * h / 95))):
        f = r.uniform(-0.94, 0.94)
        yy = r.random() * h * 0.75 * (1 - abs(f) ** 1.7)
        b, e = r.uniform(5, 13) * (h / 26) ** 0.4, r.uniform(-0.45, 0.45)
        kal = max(2, b * 0.32)
        k = r.choice((2, 2, 3))
        for i in range(int(b)):
            for j in range(int(kal)):
                Y = taban - yy - j + e * (i - b / 2)
                if Y > taban:
                    continue
                q = min(len(renk) - 1, k + 1) if j >= int(kal) - 1 else (k if j > 0 and i > 0 else k - 1)
                t.nokta(x + f * w / 2 + i - b / 2, Y, renk[q])


def masa(t, r):
    """Devrik olmayan küçük masa ve dağılmış kâğıtlar: belgeler bunun önünde durur."""
    w, tb = t.w, t.h - 1
    t.kutu(3, tb - 17, w - 8, 3, G[2])
    t.kutu(3, tb - 18, w - 8, 1, G[4])
    for x in (5, w - 10):
        t.kutu(x, tb - 14, 3, 15, G[1])
        t.kutu(x, tb - 14, 1, 15, G[3])
    t.kutu(9, tb - 13, 14, 7, G[1])                                        # çekmece
    t.kutu(9, tb - 13, 14, 1, G[3])
    t.kutu(15, tb - 10, 3, 1, M[4])
    kutu3(t, w - 19, tb - 27, 10, 9, M, 1)                                 # telsiz
    t.kutu(w - 17, tb - 25, 4, 3, O[3])
    t.cizgi(w - 11, tb - 28, w - 8, tb - 37, M[2])
    for x, y in ((8, 19), (13, 20), (17, 19)):
        t.kutu(x, tb - y, 5, 1, S_[5])
    for _ in range(5):
        x = r.randint(2, w - 6)
        t.kutu(x, tb - r.randint(0, 1), 4, 1, S_[5 if r.random() < 0.5 else 4])


def varil(t, x, taban, b, renk, r, en=12, bant=None):
    """Varil: `renk` 4+ ton, `bant` ortadaki şeridin rengi."""
    n = len(renk) - 1
    for i in range(b):
        for j in range(en):
            g = j / en
            k = n - 1 if g < 0.12 else (n if g < 0.25 else (n - 1 if g < 0.5 else (n - 2 if g < 0.82 else max(0, n - 3))))
            if i in (0, b - 1):
                k = max(0, k - 1)
            elif i in (b // 3, 2 * b // 3):
                k = min(n, k + 1)
            c = renk[k]
            if bant and b // 3 < i < 2 * b // 3 and 2 < j < en - 3:
                c = bant
            if r.random() < 0.06:
                c = P[1]
            t.nokta(x + j, taban - i, c)


def cicek_kablo(t, x, y, u, r, c):
    """Tavandan sarkan kopuk kablo; ucunda bakır saçak."""
    a, px, py = r.uniform(-0.3, 0.3), float(x), float(y)
    for i in range(u):
        a = a * 0.97 + r.uniform(-0.09, 0.09)
        px += math.sin(a)
        py += 1
        t.nokta(px, py, c)
    for s in (-1, 0, 1):
        t.nokta(px + s, py + 1, P[3])


def ayak_otu(t, r, aralik=8, boy=6, renk=None):
    """Nesneyi yere bağlayan seyrek ot."""
    for x in range(4, t.w - 3, aralik):
        if r.random() < 0.75:
            ot(t, x + r.randint(-2, 2), t.h - 1, r.uniform(boy * 0.5, boy), renk or O[1:4], r, 3, 3)


def pus_direk(t, x, y0, y1, g0, g1, c, r, kay=0.35):
    """Yükselen duman: yukarı genişler, dağılır ve rüzgârla yana kayar (yalnız iki ton nokta)."""
    n = gurultu(400, max(8, y0 - y1 + 4), 17, r)
    for i in range(int(y0 - y1)):
        f = i / (y0 - y1)
        g = g0 + (g1 - g0) * f ** 0.8
        cx = x + kay * i * f + 5 * math.sin(i * 0.05)
        for xx in range(int(-g), int(g) + 1):
            v = (1 - (abs(xx) / (g + 1)) ** 2) * (1.15 - f) * (0.35 + 1.1 * n[i, (xx + 200) % 400])
            X, Y = int(cx + xx), int(y0 - i)
            if v > 0.16 + 0.75 * BAYER[Y % 4, X % 4]:
                t.nokta(X, Y, c[1] if xx < -g * 0.25 else c[0])


def kule(hedef, x, tb, w, h, renk, r, pen=(7, 9), egik=0.0, yara=1, isikli=0):
    """Yıkık yüksek bina: kırık tepe, pencere ızgarası, açılmış katlar. `renk`: koyudan açığa 5 ton (0 pencere, 4 kenar ışığı)."""
    kat = pen[1]
    t = Tuval(hedef.w, hedef.h, hedef.sar)                                  # ayrı tuval: kopuk parça sonunda ayıklanır
    ust, y = [], r.uniform(0, kat * 2)
    for _ in range(w):                                                     # basamaklı kırık tepe
        if r.random() < 0.16:
            y = max(0, min(h * 0.20, y + r.choice((-1, 1)) * r.uniform(2, kat * 1.4)))
        ust.append(y + r.random() * 2)
    delik = [(r.uniform(0.1, 0.9) * w, r.uniform(0.12, 0.75) * h, r.uniform(0.16, 0.34) * w, r.uniform(1.2, 2.6) * kat) for _ in range(yara)]
    if yara:
        delik.append((r.choice((0, w)), r.uniform(0.02, 0.2) * h, w * r.uniform(0.35, 0.6), kat * r.uniform(2, 3.4)))
    n = gurultu(w, h, 9, r)
    iskelet = set()
    for _ in range(isikli):                                                # eski ışıklı pencere: çizilmez, sıra bozulmasın
        r.randrange(1, max(2, w // pen[0] - 1)), r.randrange(2, max(3, h // kat - 3))
    for yy in range(h):
        s = egik * (h - yy)
        for xx in range(w):
            if yy < ust[xx]:
                continue
            a, b = xx % pen[0], yy % kat
            k = 4 if xx == 0 or yy < ust[xx] + 1 else (3 if xx < w * 0.12 else (2 if xx < w * 0.74 else 1))
            if 1 < a < pen[0] - 1 and 2 < b < kat - 2 and 1 < xx < w - 2:
                k = 0
            elif b == 0 and k in (2, 3):
                k -= 1
            ic = False
            for (dx, dy, rx, ry) in delik:
                if ((xx - dx) / rx) ** 2 + ((yy // 3 * 3 - dy) / ry) ** 2 < 0.35 + 1.5 * n[yy // 3 * 3, xx]:
                    ic = True
            if ic:                                                         # açık katlar: döşeme çizgisi, içi boş
                if yy < h * 0.22:
                    iskelet.add((int(x + xx + s) % t.w if t.sar else int(x + xx + s), tb - h + yy))
                if b < 2:
                    k = 4 if b == 0 else 1
                elif a == 0 and yy > h * 0.1 and xx % (pen[0] * 2) == 0:
                    k = 1
                elif yy < h * 0.22:
                    continue
                else:
                    k = 0
            t.nokta(x + xx + s, tb - h + yy, renk[k])
    for _ in range(max(2, w // 11)):                                       # tepeden çıkan demir
        px = r.randrange(w)
        bos = not t.dolu(x + px + egik * h, tb - h + ust[px] + 2)              # altı boşluksa demir de yok
        for i in range(r.randint(3, 9)):
            bos or t.nokta(x + px + egik * h + i * r.choice((0, 0.3, -0.3)), tb - h + ust[px] - i, renk[1])
    hepsi = t.a[..., 3] > 0
    dolu = hepsi.copy()
    for a, b in iskelet:                                                   # ince döşeme ve demir taşıyıcı sayılmaz
        if 0 <= b < t.h and 0 <= a < t.w:
            dolu[b, a] = False
    u = max(0, int(tb - h * 0.75))                                          # tepede 5 px'ten ince boyunla duran parça da düşer
    acik = np.logical_and.reduce([np.roll(dolu[:u], k, 1) for k in range(5)])
    genis = dolu.copy()
    genis[:u] = np.logical_or.reduce([np.roll(acik, -k, 1) for k in range(5)])
    kalan = bagli(genis, tb - 2)
    for i in range(1, 7):                                                  # tırtık ve ince demir geri gelir
        ek = np.zeros_like(kalan)
        ek[:-1] = kalan[1:]
        kalan |= ek & dolu
    yakin = kalan.copy()
    for i in range(1, kat + 3):                                            # iskelet çatının üstüne en çok bir kat çıkar
        yakin[:-i] |= kalan[i:]
    m = bagli(kalan | (hepsi & ~dolu & yakin), tb - 2)
    hedef.a[m] = t.a[m]


def bagli(dolu, satir):
    """Yatayda saran maskede `satir`a değen parçalar (sekiz komşulu): havada asılı kırıntı kalmaz."""
    satir = min(satir, dolu.shape[0] - 1)
    m = np.zeros_like(dolu)
    m[satir:] = dolu[satir:]
    while True:
        y = m.copy()
        for s in (-1, 0, 1):
            z = np.roll(m, s, 1)
            y |= z
            y[1:] |= z[:-1]
            y[:-1] |= z[1:]
        y &= dolu
        if (y == m).all():
            return m
        m = y


def araba_govde(t, x0, tb, w, renk, r, cam_=None, camsiz=False, bagaj=False, kapisiz=False):
    """Yandan binek araç; `renk`: 5 ton (0 gölge .. 4 ışık)."""
    def ust(x):
        f = x / w * 84
        if f < 6:
            return 14 + f / 2
        if f < 24:
            return 18 + (f - 6) / 9
        if f < 34:
            return 20 + (f - 24) * 1.1
        if f < 58:
            return 31
        if f < 69:
            return 31 - (f - 58) * 0.95
        if f < 80:
            return 20
        return 17
    for x in range(w):
        f, u = x / w * 84, ust(x)
        for y in range(6, int(u)):
            c = renk[2] if y > 11 else renk[1]
            if y >= u - 1.6:
                c = renk[4]
            elif y == 17:
                c = renk[3]
            elif y < 9:
                c = renk[0]
            if y > 20 and 27 < f < 66 and y < u - 2:
                c = GO[1] if camsiz else (cam_ or M[1])
                if 45 <= f < 47:
                    c = renk[1]
                elif not camsiz and (x + y) % 11 < 2:
                    c = M[3]
            if int(f) in (44, 63) and 8 < y < 20:
                c = renk[0]
            if bagaj and f > 67 and y > 12:
                c = GO[0] if y < u - 1 else renk[1]
            if kapisiz and 46 <= f < 62 and 8 < y < 20:
                c = GO[0]
            t.nokta(x0 + x, tb - y, c)


def teker(t, cx, tb, y=8, sonuk=False):
    for yy in range(-y, y + 1):
        for xx in range(-y, y + 1):
            d = math.hypot(xx, yy)
            if d < y + 0.4:
                c = GO[0] if d > y - 1 else (S_[0] if d > y * 0.55 else (GO[1] if sonuk else (M[2] if d > 2 else M[1])))
                Y = tb - y + 1 + yy + (2 if sonuk else 0)
                if Y <= tb:
                    t.nokta(cx + xx, Y, c)


def el_arabasi(tur):
    """Yolda bırakılmış el arabası ve yükü (`tur`: metal, mermi, ilac, yiyecek, yakit): karşılaşma ödülü bunun üstünde durur."""
    def f(t, r, i):
        w, tb = t.w, t.h - 1
        n = [3, 1, 0][i]
        for k in range(n):                                                 # yük
            x, y = ((9, 0), (22, 0), (15, 1))[k]
            y0 = tb - 13 - y * 9
            if tur == 'metal':
                for q in range(3):
                    t.cizgi(6 + k * 5 + q * 2, tb - 12, 13 + k * 8 + q * 3, tb - 25 + q * 2, (M[5], P[3], M[4])[q], 2)
            elif tur == 'yakit':
                kutu3(t, x, y0 - 12, 10, 13, [P[1], K[2], K[3], K[4], A_[4]], 1)
                t.kutu(x + 2, y0 - 14, 4, 2, M[4])
                t.cizgi(x + 2, y0 - 9, x + 7, y0 - 3, P[1])
            elif tur == 'ilac':
                kutu3(t, x, y0 - 9, 13, 10, S_, 4)
                t.kutu(x + 5, y0 - 8, 3, 8, K[3])
                t.kutu(x + 3, y0 - 6, 7, 3, K[3])
            elif tur == 'mermi':
                kutu3(t, x, y0 - 8, 13, 9, O, 2)
                t.kutu(x + 3, y0 - 5, 7, 3, A_[4])
                if k == 2 or n == 1:
                    for q in range(4):
                        t.kutu(x + 1 + q * 3, y0 - 11, 2, 3, A_[4])
                        t.nokta(x + 1 + q * 3, y0 - 12, P[4])
            else:
                kutu3(t, x, y0 - 7, 13, 8, G, 2)
                for q in range(4):
                    c = (K[3], A_[3], O[4])[k]
                    t.kutu(x + 1 + q * 3, y0 - 9, 3, 3, c)
                    t.nokta(x + 1 + q * 3, y0 - 9, K[5])
        for x in range(5, 38):                                             # tekne
            f_ = (x - 5) / 33
            for y in range(7):
                if x < 5 + y * 0.7 or x > 38 - y * 0.7:
                    continue
                t.nokta(x, tb - 14 + y, G[4] if y == 0 else (G[2] if y < 5 else G[1]) if (x - 5) % 11 else G[1])
        if i == 2:
            t.kutu(8, tb - 14, 27, 2, GO[0])
        t.cizgi(36, tb - 11, 49, tb - 15, G[3], 2)                         # tutamak ve ayak
        t.kutu(33, tb - 7, 2, 8, G[1])
        teker(t, 15, tb, 6, False)
        ayak_otu(t, r, 11, 5)
    return f
