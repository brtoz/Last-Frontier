"""Ortam çizimlerinin ortak araçları: palet dizinli tuval, ağaç, yaprak kümesi, çalı, ot, dal, taş, üç kareli kaynak.
Bölge betikleri (`<bölge>.py`) bunu kullanır ve değiştirmez; yalnız kendine gereken çizimi kendi dosyasında tutar.
Her şey 1 sanat pikseli = 1 sanal piksel; alfa yalnız 0/255; kenar yumuşatma yok. Belirlenimci (tohumlu)."""
import math
import os
import random
import sys

import numpy as np
from PIL import Image


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# Dünyanın renk ailesi (koyudan açığa). Bölge en çok iki kısa dizi ekler (docs/ART-BIBLE.md, "Bölge ortamı").
AILE = {
    'golge': ['#17110f', '#241915', '#33241d'],
    'govde': ['#2b1f1b', '#43312a', '#5f473a', '#80634d', '#a68566'],
    'kizil': ['#4a201b', '#712e20', '#9c4526', '#c4652d', '#e08f42', '#f0b963'],
    'amber': ['#5a3a1c', '#845423', '#b0752c', '#d59a3c', '#eec063', '#f8dc93'],
    'ot': ['#2a2a1b', '#403f25', '#5f5a30', '#847a3f', '#aa9b55', '#cbbb78'],
    'toprak': ['#1e1512', '#2c1f19', '#3d2b21', '#523b2b', '#6b4e38', '#87664a', '#a58262'],
    'tas': ['#2c2624', '#453d39', '#645a53', '#877b70', '#ab9e8f', '#cabda9'],
    'metal': ['#292926', '#42433d', '#64665c', '#8c8c7e', '#b0ae9c', '#cfcbb6'],
    'pas': ['#3a1d15', '#5e2d1c', '#8a4424', '#b3602f', '#d1843f'],
    'bogurtlen': ['#2b1226', '#5b1f3a', '#96304a', '#cf5560'],
    'lamba': ['#8a5a24', '#d9973c', '#f5c542', '#ffe9a0'],
    'kumas': ['#4b4a3c', '#6f6b52', '#968f6d', '#bab089'],
}
AILE = {k: [rgb(c) for c in v] for k, v in AILE.items()}


class Tuval:
    """RGBA tuval; `sar` açıksa yatayda dikişsiz sarar."""

    def __init__(self, w, h, sar=False):
        self.w, self.h, self.sar = w, h, sar
        self.a = np.zeros((h, w, 4), np.uint8)

    def nokta(self, x, y, c):
        x, y = int(x), int(y)
        if self.sar:
            x %= self.w
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*c, 255)

    def sil(self, x, y):
        x, y = int(x), int(y)
        if self.sar:
            x %= self.w
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = 0

    def dolu(self, x, y):
        x, y = int(x), int(y)
        if self.sar:
            x %= self.w
        return 0 <= x < self.w and 0 <= y < self.h and self.a[y, x, 3] > 0

    def kutu(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.nokta(xx, yy, c)

    def cizgi(self, x0, y0, x1, y1, c, kalin=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            for k in range(kalin):
                if abs(x1 - x0) >= abs(y1 - y0):
                    self.nokta(x, y + k, c)
                else:
                    self.nokta(x + k, y, c)

    def yaz(self, yol):
        Image.fromarray(self.a, 'RGBA').save(yol, optimize=True)

    def koy(self, o, x, y, ayna=False):
        a = o.a[:, ::-1] if ayna else o.a
        for yy in range(o.h):
            for xx in range(o.w):
                if a[yy, xx, 3]:
                    self.nokta(x + xx, y + yy, a[yy, xx, :3])


def gurultu(w, h, olcek, r, sar=False):
    """Yumuşak değer gürültüsü 0..1 (w × h)."""
    gw, gh = max(1, math.ceil(w / olcek)), math.ceil(h / olcek) + 2
    rs = np.random.RandomState(r.randrange(1 << 30))
    g = rs.rand(gh, gw + (0 if sar else 2))
    ys, xs = np.arange(h) / olcek, np.arange(w) * (gw / w if sar else 1 / olcek)
    y0, x0 = ys.astype(int), xs.astype(int)
    fy, fx = (ys - y0)[:, None], (xs - x0)[None]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    m = g.shape[1]
    A, B = g[y0][:, x0 % m], g[y0][:, (x0 + 1) % m]
    C, D = g[y0 + 1][:, x0 % m], g[y0 + 1][:, (x0 + 1) % m]
    return (A * (1 - fx) + B * fx) * (1 - fy) + (C * (1 - fx) + D * fx) * fy


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def kume(t, cx, cy, rx, ry, renk, r, seyrek=0.0, isik=(-0.5, -0.8)):
    """Yaprak kümesi: tırtıklı kenarlı, sol üstten ışıklı, 2-3 px'lik yaprak öbekleri."""
    n = len(renk)
    ob = []
    adet = max(6, int(rx * ry * 0.42))
    for _ in range(adet):
        a, q = r.uniform(0, math.tau), math.sqrt(r.random())
        dx, dy = math.cos(a) * q, math.sin(a) * q
        ob.append((dx, dy))
    ob.sort(key=lambda p: -(p[0] * isik[0] + p[1] * isik[1]) * 1.0 + r.uniform(-0.25, 0.25), reverse=True)
    for dx, dy in ob:
        if r.random() < seyrek:
            continue
        L = dx * isik[0] + dy * isik[1] + r.uniform(-0.28, 0.28)
        k = max(0, min(n - 1, int((L + 1.0) * 0.5 * n)))
        x, y = round(cx + dx * rx), round(cy + dy * ry)
        c = renk[k]
        for ox, oy in r.choice((((0, 0), (1, 0), (0, 1)), ((0, 0), (1, 0), (1, 1), (0, 1)), ((0, 0), (1, 0), (2, 0), (1, 1)), ((0, 0), (0, 1), (-1, 1)))):
            t.nokta(x + ox, y + oy, c)


def dal(t, x, y, aci, boy, kal, renk, r, uclar, derin=0, egim=0.0, ince=0.62):
    """Kalınlığı azalan dal; çatallanır. `uclar`a uç noktaları yazar."""
    n = max(2, int(boy))
    a = aci
    for i in range(n):
        f = i / n
        k = max(1, round(kal * (1 - f * (1 - ince))))
        for j in range(k):
            tt = j / max(1, k - 1) if k > 1 else 0.6
            idx = 3 if tt < 0.2 and k > 2 else (2 if tt < 0.55 else (1 if tt < 0.85 else 0))
            if k <= 2:
                idx = 1 if j else 2
            if k > 4 and r.random() < 0.10:
                idx = max(0, idx - 1)
            t.nokta(round(x - k / 2 + j), round(y), renk[min(idx, len(renk) - 1)])
        a += r.uniform(-0.09, 0.09) + egim * 0.01
        x += math.sin(a)
        y -= math.cos(a)
        if derin < 3 and i > n * 0.45 and kal > 1.6 and r.random() < 0.055:
            y2 = r.choice((-1, 1))
            dal(t, x, y, a + y2 * r.uniform(0.6, 1.05), boy * r.uniform(0.3, 0.5), max(1, kal * 0.4), renk, r, uclar, derin + 2, ince=ince)
    if kal * ince < 0.9 or derin > 5 or boy < 6:
        uclar.append((x, y, derin))
        return
    for s in ((-1, 1) if r.random() < 0.85 else (-1, 0.2, 1)):
        dal(t, x, y, a + s * r.uniform(0.28, 0.62), boy * r.uniform(0.55, 0.78), kal * ince * r.uniform(0.8, 1.0), renk, r, uclar, derin + 1, ince=ince)


def agac(t, x, taban, boy, kal, r, yaprak=None, sik=0.6, govde=None, kok=True):
    """Ağaç: gövde + dal + isteğe bağlı yaprak kümeleri (`yaprak` renk dizisi)."""
    govde = govde or AILE['govde']
    uclar = []
    g = Tuval(t.w, t.h, t.sar)
    dal(g, x, taban, r.uniform(-0.06, 0.06), boy * 0.42, kal, govde, r, uclar)
    if yaprak:
        # arka kümeler (koyu), sonra dallar, sonra ön kümeler
        for (ux, uy, d) in uclar:
            if r.random() < sik:
                rr = r.uniform(5, 9) * (boy / 130) ** 0.5
                kume(t, ux + r.uniform(-3, 3), uy + r.uniform(-1, 4), rr * 1.35, rr, yaprak[:-2] or yaprak, r)
    m = g.a[..., 3] > 0
    t.a[m] = g.a[m]
    if kok:
        for s in (-1, 1):
            for i in range(int(kal * 0.7)):
                t.nokta(x + s * (kal / 2 + i), taban - max(0, (kal * 0.35 - i) // 1), govde[1 if s > 0 else 2])
    if yaprak:
        for (ux, uy, d) in uclar:
            if r.random() < sik * 0.8:
                rr = r.uniform(4, 8) * (boy / 130) ** 0.5
                kume(t, ux + r.uniform(-4, 4), uy + r.uniform(-3, 2), rr * 1.3, rr * 0.85, yaprak, r)
    return uclar


def cam(t, x, taban, boy, renk, r, en=0.2):
    """İğne yapraklı ağaç silueti: tepeden dibe açılan düzensiz katlar."""
    kat, uzun = 0, 5
    for i in range(int(boy * 0.92)):
        f = i / boy
        if kat >= uzun:
            kat, uzun = 0, r.randint(4, 7)
        w = 0.6 + boy * en * f * (0.62 + 0.5 * kat / uzun)
        kat += 1
        sol, sag = int(w + r.random() * 1.4), int(w + r.random() * 1.4)
        for xx in range(-sol, sag + 1):
            k = 2 if xx < -w * 0.35 else (1 if xx < w * 0.35 else 0)
            t.nokta(x + xx, taban - boy + i, renk[min(k, len(renk) - 1)])
    t.kutu(x - 1, taban - boy * 0.1, 2, boy * 0.1 + 1, renk[0])


def ot(t, x, y, boy, renk, r, adet=5, yayil=4):
    """Ot öbeği: kıvrılan ince yapraklar."""
    for i in range(adet):
        px = x + r.uniform(-yayil, yayil)
        e = r.uniform(-0.55, 0.55) + (px - x) / max(1, yayil) * 0.35
        b = boy * r.uniform(0.55, 1.0)
        c = renk[r.randrange(len(renk))]
        for k in range(int(b)):
            f = k / max(1.0, b)
            t.nokta(round(px + e * f * f * b), y - k, c)


def cali(t, x, taban, w, h, renk, r, dal_renk=None):
    """Yere oturan çalı: üst üste kümeler."""
    dal_renk = dal_renk or AILE['govde']
    for _ in range(max(3, int(w / 6))):
        px = x + r.uniform(-w * 0.35, w * 0.35)
        t.cizgi(px, taban, px + r.uniform(-5, 5), taban - h * r.uniform(0.6, 1.05), dal_renk[r.randint(0, 2)])
    n = max(3, int(w / 7))
    for i in range(n):
        f = (i + 0.5) / n * 2 - 1
        hh = h * (1 - 0.45 * f * f) * r.uniform(0.8, 1.05)
        kume(t, x + f * w * 0.42, taban - hh * 0.5, w / n * 0.95 + 2, hh * 0.52, renk, r)
    for xx in range(int(x - w * 0.45), int(x + w * 0.45)):
        if r.random() < 0.8:
            t.nokta(xx, taban - 1, renk[0])


def tas(t, x, taban, w, h, r, renk=None):
    renk = renk or AILE['tas']
    for yy in range(h):
        f = yy / max(1, h - 1)
        ww = w * (0.55 + 0.45 * math.sqrt(f)) * r.uniform(0.94, 1.0)
        for xx in range(int(ww)):
            g = xx / max(1, ww)
            k = 4 if yy == 0 and g < 0.7 else (3 if g < 0.35 and f < 0.6 else (2 if g < 0.72 else 1))
            if f > 0.82:
                k = max(0, k - 1)
            if r.random() < 0.06:
                k = max(0, k - 1)
            t.nokta(x - ww / 2 + xx, taban - h + yy, renk[k])


# --- Bölge betiklerinin ortak iskeleti ---
W = 1024                                                                    # katman dokularının genişliği


def sirt_cizgisi(w, taban, genlik, r, dalgalar):
    f = [(k, r.uniform(0, math.tau), g) for k, g in dalgalar]
    return [taban + genlik * sum(g * math.sin(math.tau * k * x / w + p) for k, p, g in f) for x in range(w)]


def gur(_r):
    return True


def tek(w, h, f, tohum):
    t = Tuval(w, h)
    f(t, random.Random(tohum))
    return t


def uc_kare(w, h, f, tohum, pay=5):
    """`pay`: iki yanda taşan ot ve yaprak için boşluk; çizimler `w` genişliğe göre yerleşir."""
    en = w + pay * 2
    t = Tuval(en * 3, h)
    for i in range(3):
        k = Kaydir(w, h, pay)
        f(k, random.Random(tohum), i)
        for y, x in zip(*k.g.a[..., 3].nonzero()):
            t.a[y, i * en + x] = k.g.a[y, x]
    return t


class Kaydir(Tuval):
    """Çizimi `pay` px içeriden yazan tuval: w dışına taşan ot kesilmez."""

    def __init__(self, w, h, pay):
        super().__init__(w, h)
        self.pay = pay
        self.g = Tuval(w + pay * 2, h)
        self.a = self.g.a[:, pay:pay + w]                                  # doğrudan erişim aynı belleği görür

    def nokta(self, x, y, c):
        self.g.nokta(int(x) + self.pay, y, c)

    def dolu(self, x, y):
        return self.g.dolu(int(x) + self.pay, y)


def calistir(bolge, uret):
    """`uret`: ad -> çizen işlev. PNG'leri assets/environment/<bolge>/ortam/ altına yazar (komut satırında ad: yalnız o)."""
    kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
    cikti = os.path.join(kok, 'assets', 'environment', bolge, 'ortam')
    os.makedirs(cikti, exist_ok=True)
    for ad in (sys.argv[1:] or uret):
        cizim = uret[ad]()
        assert max(cizim.w, cizim.h) <= 1024, f'{ad}: {cizim.w}x{cizim.h}, doku en çok 1024 px'
        if ad.startswith('kaynak_'):                                       # kare sınırında kesilen dal, yaprak olmasın
            en = cizim.w // 3
            for k in range(3):
                for x in (k * en, (k + 1) * en - 1):
                    dolu = int((cizim.a[:, x, 3] > 0).sum())
                    assert dolu == 0, f'{ad}: kare {k}, sütun {x - k * en} dolu ({dolu} px); kareyi genişlet'
        cizim.yaz(os.path.join(cikti, ad + '.png'))
        print(ad)
