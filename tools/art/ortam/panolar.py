#!/usr/bin/env python3
"""Ana menü sahnesi (`assets/ui/menu_bg.png`, 1024x360, yatayda dikişsiz) ve ara sahne panoları
(`assets/story/cutscenes/*.png`, 704x396). Panolar oyunun kendi katman, süs, bina ve karakter çizimlerinden kurulur;
gökyüzü, pus ve gece ışığı oyundakiyle aynı hesaptır (`shaders/ambience_*.gdshader`, `data/ambience/ortak/saatler.tres`).
Böylece menü, hikâye ve oyun tek dünyadır. Belirlenimci. Kullanım: python3 tools/art/ortam/panolar.py [ad ...]"""
import math
import os
import random
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from ortam_cizim import AILE, Tuval, rgb

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
S_, M, P, GO, GV, TP, AM = (AILE[k] for k in ('tas', 'metal', 'pas', 'golge', 'govde', 'toprak', 'amber'))
GECE = rgb('#5f73b5')
CARPAN = [(5.4, GECE), (6.0, rgb('#c8d2e8')), (7.2, (255, 255, 255)), (17.6, (255, 255, 255)), (19.2, rgb('#ffc9a0')), (20.6, GECE)]
SICAK = np.array([255, 176, 84], float)


def yol(*a):
    return os.path.join(KOK, 'assets', *a)


def ac(*a):
    return np.array(Image.open(yol(*a)).convert('RGBA'))


def bayer(x, y):
    b2 = lambda a, b: np.mod(np.floor(a) * 0.5 + np.floor(b) ** 2 * 0.75, 1.0)
    return b2(x * 0.5, y * 0.5) * 0.25 + b2(x, y)


def saat_oku():
    t = open(os.path.join(KOK, 'data/ambience/ortak/saatler.tres')).read()
    d = {}
    for ad, v in re.findall(r'^(\w+) = Packed\w+Array\((.*)\)$', t, re.M):
        a = np.array([float(x) for x in v.split(',')])
        d[ad] = a.reshape(-1, 4)[:, :3] if len(a) % 4 == 0 and ad not in ('hours', 'sun', 'stars') else a
    return d


SAAT = saat_oku()


def ara(ad, h):
    s, v = SAAT['hours'], SAAT[ad]
    if h <= s[0] or h >= s[-1]:
        return v[0]
    i = int(np.searchsorted(s, h, 'right')) - 1
    f = (h - s[i]) / (s[i + 1] - s[i])
    return v[i] * (1 - f) + v[i + 1] * f


def carpan(h):
    if h <= CARPAN[0][0] or h >= CARPAN[-1][0]:
        return np.array(GECE) / 255.0
    for (a, ca), (b, cb) in zip(CARPAN, CARPAN[1:]):
        if h <= b:
            f = (h - a) / (b - a)
            return (np.array(ca) * (1 - f) + np.array(cb) * f) / 255.0


def yumusak(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Sahne:
    def __init__(self, saat, w=704, h=396, yer=288, ton=(1, 1, 1)):
        self.w, self.h, self.yer, self.saat = w, h, yer, saat
        self.a = np.zeros((h, w, 3), float)
        self.a[:] = GO[0]
        self.ton = np.array(ton, float)
        self.pus = ara('haze_color', saat) * 255 * self.ton
        self.isik = ara('light_color', saat) * self.ton
        self.dunya = carpan(saat)
        self.gece = float(ara('stars', saat))
        self.yy, self.xx = np.mgrid[0:h, 0:w]

    # --- gökyüzü ve katmanlar ---
    def gok(self, ay=(0.72, 0.2), gunes=(0.70, 0.80)):
        g = self.yer + 6
        x, y = self.xx, self.yy
        b = bayer(x, y)
        f = np.floor(y / g * 40 + b) / 40
        t, m, u = (ara(k, self.saat) * 255 * self.ton for k in ('sky_top', 'sky_mid', 'sky_horizon'))
        k1, k2 = yumusak(0, 0.55, f)[..., None], yumusak(0.45, 0.92, f)[..., None]
        c = (t * (1 - k1) + m * k1) * (1 - k2) + u * k2
        s = np.hypot((x - self.w * gunes[0]) / 300.0, (y - g * gunes[1]) / 176.0)
        k = (np.floor((1 - np.clip(s, 0, 1)) * 12 + b) / 12) ** 2 * 0.75 * float(ara('sun', self.saat))
        c = c * (1 - k[..., None]) + np.array([255, 209, 128]) * k[..., None]
        if self.gece > 0.3:
            r = random.Random(7)
            for _ in range(int(self.w * 0.22)):
                sx, sy = r.randrange(self.w), int(r.random() ** 1.5 * g * 0.75)
                q = self.gece * (0.25 + 0.6 * r.random()) * (1 - sy / g)
                c[sy, sx] = c[sy, sx] * (1 - q) + np.array([204, 219, 242]) * q
            mx, my = int(self.w * ay[0]), int(g * ay[1])
            d = np.hypot(x - mx, y - my)
            hl = np.floor((1 - np.clip((d - 10) / 60, 0, 1)) * 7 + b) / 7
            c = c + np.array([41, 48, 61]) * (hl ** 2)[..., None] * self.gece
            kr = (np.hypot(x - mx + 3, y - my + 2) < 2.6) | (np.hypot(x - mx - 3, y - my - 4) < 2.1)
            c[d < 10.5] = np.array([230, 232, 219])
            c[(d < 10.5) & kr] *= 0.88
        self.a[:] = np.clip(c, 0, 255)
        self.a[g:] = GO[0]
        return self

    def katman(self, bolge, ad, kay=0, dip=4, pus=0.5, alcak=0.22, alfa=1.0, lamba=0.0):
        t = ac('environment', bolge, 'ortam', ad + '.png')
        th, tw = t.shape[:2]
        ust = self.yer + int(dip) - th
        x = (self.xx[0] + int(kay)) % tw
        for y in range(max(ust, 0), min(ust + th, self.h)):
            sat = t[y - ust][x]
            h = pus + alcak * float(yumusak(0.35, 0.95, (y - ust) / th)) * (1 - pus)
            c = sat[:, :3] * self.isik * (1 - h) + self.pus * h
            if lamba:
                l = (sat[:, 0] > 214) & (sat[:, 0].astype(int) - sat[:, 2] > 86)
                c[l] = sat[l, :3] * lamba + c[l] * (1 - lamba)
            k = (sat[:, 3:] / 255.0) * alfa
            self.a[y] = self.a[y] * (1 - k) + c * k
        return self

    def bulut(self, kay=0):
        return self.katman('ortak', 'bulut', kay, -150, 0.35, alfa=0.8).katman('ortak', 'bulut_alcak', kay * 2 + 300, -106, 0.5, alfa=0.7)

    def zemin(self, bolge='baslangic', kay=0):
        t = ac('environment', bolge, 'ortam', 'zemin.png')
        self._serit(t, self.yer - 3, kay)
        self.a[self.yer - 3 + t.shape[0]:] = np.array(GO[0]) * self.dunya
        return self

    def on_ot(self, bolge='baslangic', kay=0):
        return self._serit(ac('environment', bolge, 'ortam', 'zemin_ot.png'), self.yer + 5 - 16, kay)

    def on_plan(self, bolge='baslangic', kay=0):
        self._serit(ac('environment', bolge, 'ortam', 'on_plan.png'), self.yer + 80 - 128, kay)
        self.a[self.yer + 80:] = np.array(GO[0]) * self.dunya
        return self

    def _serit(self, t, ust, kay):
        x = (self.xx[0] + int(kay)) % t.shape[1]
        for y in range(t.shape[0]):
            if 0 <= ust + y < self.h:
                s = t[y][x]
                m = s[:, 3] > 0
                self.a[ust + y][m] = s[m, :3] * self.dunya
        return self

    # --- nesneler (x orta, dip zeminden) ---
    def koy(self, t, x, dip=1, ayna=False, ton=None, pus=0.0, isikli=False):
        if ayna:
            t = t[:, ::-1]
        h, w = t.shape[:2]
        x0, y0 = int(round(x - w / 2)), self.yer + int(dip) - h
        ton = self.dunya if ton is None else np.array(ton, float)
        for y in range(h):
            if not 0 <= y0 + y < self.h:
                continue
            for xx in np.nonzero(t[y, :, 3] > 127)[0]:
                k = x0 + xx
                if self.w == 1024:
                    k %= self.w
                if 0 <= k < self.w:
                    c = t[y, xx, :3] * (1.0 if isikli else ton)
                    self.a[y0 + y, k] = c * (1 - pus) + self.pus * pus
        return self

    def sus(self, bolge, ad, x, dip=1, ayna=False, pus=0.0, kare=None):
        t = ac('environment', bolge, 'ortam', ad + '.png')
        if kare is not None:
            w = t.shape[1] // 3
            t = t[:, kare * w:(kare + 1) * w]
        return self.koy(t, x, dip, ayna, pus=pus)

    def bina(self, ad, x, anim='idle', ayna=False, kare=0):
        t = open(yol('buildings', ad, ad + '_frames.tres')).read()
        r = [int(v) for v in re.search(r'id="AtlasTexture_%s_%d"\].*?Rect2\((\d+), (\d+), (\d+), (\d+)\)' % (anim, kare), t, re.S).groups()]
        kes = lambda im, q: im[q[1]:q[1] + q[3], q[0]:q[0] + q[2]]
        self.koy(kes(ac('buildings', ad, ad + '.png'), r), x, 1, ayna)
        lf = yol('buildings', ad, ad + '_light_frames.tres')
        if self.gece > 0.3 and os.path.exists(lf):
            b = re.search(r'id="AtlasTexture_%s_%d"\].*?Rect2\((\d+), (\d+), (\d+), (\d+)\)' % (anim, 0), open(lf).read(), re.S)
            if b:
                self.koy(kes(ac('buildings', ad, ad + '_light.png'), [int(v) for v in b.groups()]), x, 1, ayna, isikli=True)
                self.yer_isigi(x)
        return self

    def yer_isigi(self, x):
        t = ac('environment', 'ortak', 'ortam', 'isik_yer.png')
        h, w = t.shape[:2]
        for y in range(h):
            for i in range(w):
                k = int(x - w / 2) + i
                if t[y, i, 3] and 0 <= k < self.w:
                    self.a[self.yer - 1 + y, k] = np.clip(self.a[self.yer - 1 + y, k] + t[y, i, :3] / 255.0 * (t[y, i, 3] / 255.0) * np.array([201, 120, 46]) * self.gece, 0, 255)
        return self

    def kisi(self, tur, x, anim='idle', kare=0, ayna=False, pus=0.0, dip=1, siluet=None, kucuk=False):
        kl = 'characters' if tur == 'player' else 'zombies' if tur in ('walker', 'runner', 'brute', 'spitter', 'denek0') else 'units'
        t = ac(kl, tur, '%s_%s.png' % (tur, anim)) if os.path.exists(yol(kl, tur, '%s_%s.png' % (tur, anim))) else ac(kl, '%s_%s.png' % (tur, anim))
        h = t.shape[0]
        n = t.shape[1] // h
        t = t[:, (kare % n) * h:(kare % n + 1) * h].copy()
        if kucuk:
            t = t[1::2, 1::2]
        ton = self.dunya * 0.62 + 0.38
        if siluet is not None:
            t[..., :3] = siluet
            ton = np.ones(3)
        return self.koy(t, x, dip, ayna, ton, pus)

    def ates(self, x, kare=0):
        t = ac('effects', 'campfire', 'campfire.png') if os.path.exists(yol('effects', 'campfire', 'campfire.png')) else None
        w = t.shape[1] // 4
        self.isik_ver(x, self.yer - 8, 92, 0.62)
        return self.koy(t[:, kare * w:(kare + 1) * w], x, 2, isikli=True)

    # --- ışık ve hava ---
    def isik_ver(self, x, y, r, guc, renk=SICAK):
        d = np.hypot(self.xx - x, (self.yy - y) * 1.25)
        k = np.floor((1 - np.clip(d / r, 0, 1)) * 9 + bayer(self.xx, self.yy)) / 9
        self.a = np.clip(self.a + self.a * (k ** 1.4 * guc * 2.2)[..., None] * renk / 255 + renk * (k ** 2 * guc * 0.16)[..., None], 0, 255)
        return self

    def huzme(self, x, y, aci, ac_, boy, guc=0.30, renk=(255, 236, 170)):
        a = np.arctan2(self.yy - y, self.xx - x)
        d = np.hypot(self.xx - x, self.yy - y)
        k = (1 - np.clip(np.abs(a - math.radians(aci)) / math.radians(ac_), 0, 1)) * (1 - np.clip(d / boy, 0, 1))
        k = np.floor(np.sqrt(k) * 6 + bayer(self.xx, self.yy) * 0.9) / 6 * guc
        self.a = self.a * (1 - k[..., None]) + np.array(renk) * k[..., None]
        return self

    def duman(self, x, y, boy=110, tohum=1, koyu=0.45):
        r = random.Random(tohum)
        k = np.zeros((self.h, self.w))
        for i in range(26):
            f = i / 25
            cx, cy = x + f * f * 46 + r.uniform(-6, 6) * f, y - f * boy
            q = 5 + f * 20 * r.uniform(0.7, 1.1)
            m = np.hypot(self.xx - cx, self.yy - cy) < q
            k[m] = np.maximum(k[m], (1 - f) * 0.75 + 0.1)
        k = np.floor(k * 5 + bayer(self.xx, self.yy) * 0.99) / 5 * koyu
        c = self.pus * 0.42
        self.a = self.a * (1 - k[..., None]) + c * k[..., None]
        return self

    def yagmur(self, n=420):
        r = random.Random(5)
        for _ in range(n):
            x, y, b = r.randrange(self.w), r.randrange(self.h), r.randint(5, 11)
            for i in range(b):
                xx, yy = x - i // 3, y + i
                if 0 <= xx < self.w and 0 <= yy < self.h:
                    self.a[yy, xx] = self.a[yy, xx] * 0.66 + np.array([150, 170, 190]) * 0.34
        return self

    def nokta(self, x, y, c, k=1.0):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = self.a[y, x] * (1 - k) + np.array(c) * k

    def tuval(self, t, isikli=False, pus=0.0):
        m = t.a[..., 3] > 0
        c = t.a[..., :3] * (1.0 if isikli else self.dunya)
        self.a[m] = (c * (1 - pus) + self.pus * pus)[m]
        return self

    def tepe(self, y0, dalga, renk, tohum, pus):
        r = random.Random(tohum)
        f = [r.uniform(0, 6.28) for _ in range(3)]
        x = self.xx[0]
        c = (y0 + dalga * (np.sin(x / 130 + f[0]) + 0.5 * np.sin(x / 57 + f[1])) + 2 * np.sin(x / 11 + f[2])).astype(int)
        m = self.yy >= c[None, :]
        self.a[m] = (np.array(renk) * self.isik) * (1 - pus) + self.pus * pus
        return c

    def yaz(self, ad):
        a = np.clip(self.a, 0, 255).astype(np.uint8)
        hedef = yol('ui', 'menu_bg.png') if ad == 'menu_bg' else yol('story', 'cutscenes', ad + '.png')
        # Kanal başına 64 ton: göz ayırmaz, dosya yarıya iner.
        im = Image.fromarray((a & 0xFC) | (a >> 6), 'RGB')
        im.save(hedef, optimize=True)
        print(ad, im.size, os.path.getsize(hedef) // 1024, 'KB')


def yazi(t, x, y, metin, c, boy=1):
    """Piksel yazı (PIL'in gömülü bit eşlemli yazısı). İ ve Ş yazıda yoktur: noktası ve çengeli elle konur."""
    f = ImageFont.load_default_imagefont()
    for i, ch in enumerate(metin):
        im = Image.new('1', (8, 14))
        ImageDraw.Draw(im).text((0, 0), {'İ': 'I', 'Ş': 'S'}.get(ch, ch), font=f, fill=1)
        ns = list(zip(*np.nonzero(np.array(im))))
        if ch == 'İ':
            ns.append((min(n[0] for n in ns) - 2, 2))
        elif ch == 'Ş':
            ns.append((max(n[0] for n in ns) + 1, 2))
        for yy, xx in ns:
            t.kutu(x + (i * 6 + int(xx)) * boy, y + int(yy) * boy, boy, boy, c)


def orman_arka(s, kay=0, orta=True, yakin=True):
    s.bulut(kay).katman('baslangic', 'uzak', kay, 4, 0.74).katman('baslangic', 'orman_uzak', kay * 2 + 80, 4, 0.58)
    if orta:
        s.katman('baslangic', 'orman_orta', kay * 3 + 200, 14, 0.46)
    if yakin:
        s.katman('baslangic', 'orman_yakin', kay * 4 + 330, 6, 0.30)
    return s


def duvar(s, x0, n, anim='idle_2'):
    for i in range(n):
        s.bina('wall', x0 + i * 24, anim)
    return s


def cit(s, x, kere=1):
    for i in range(kere):
        s.sus('baslangic', 'sus_cit', x + i * 256)
    return s


def sarsinti(s, r, n, x0, x1, tur=('walker', 'walker', 'runner', 'spitter'), ayna=True, dip=1, pus=0.0, kucuk=False):
    """Bir sürü sırası; yönü `ayna` (sola yürür)."""
    for i in range(n):
        x = x0 + (x1 - x0) * (i + r.uniform(0.1, 0.9)) / n
        t = r.choice(tur)
        s.kisi(t, x, 'walk', r.randrange(6), ayna, pus, dip, kucuk=kucuk)
    return s


# --- sahneler ---
def menu_bg():
    s = Sahne(21.0, 1024, 360, 308)
    s.gok(ay=(0.76, 0.22))
    orman_arka(s, 40)
    s.zemin()
    cit(s, 330)
    cit(s, 700)
    s.bina('storage', 246).bina('headquarters', 356, 'idle_2').bina('watchtower', 246 - 86, 'idle_2')
    s.bina('barracks', 668, 'idle_2').bina('hospital', 806).bina('wall', 112, 'idle_2').bina('wall', 898, 'idle_2')
    s.sus('baslangic', 'sus_fici', 452).sus('baslangic', 'sus_kutuk', 560).sus('baslangic', 'sus_cali_a', 60).sus('baslangic', 'sus_cali_b', 950)
    s.kisi('worker', 474).kisi('doctor', 556, ayna=True, kare=1).kisi('player', 536, ayna=True).kisi('soldier', 878, ayna=False)
    s.ates(512)
    return s.on_ot().on_plan(kay=300)


def acilis_3():
    s = Sahne(19.0, ton=(1, .98, .96)).gok(gunes=(0.62, 0.82))
    orman_arka(s, 120, yakin=False)
    s.katman('kasaba', 'kasaba_yakin', 560, 6, 0.30)
    s.zemin('sehir')
    # Market binası, sundurma, tabela
    s.sus('sehir', 'sus_market', 560)
    t = Tuval(704, 396)
    g = s.yer
    for x in (176, 292, 408):
        t.kutu(x, g - 92, 7, 92, M[1]); t.kutu(x, g - 92, 2, 92, M[3]); t.kutu(x - 3, g - 5, 13, 5, S_[1])
        for i in range(0, 80, 9):
            if (i * 7 + x) % 4 == 0:
                t.kutu(x + 2, g - 86 + i, 3, 3, P[2])
    t.kutu(140, g - 116, 312, 5, M[4]); t.kutu(140, g - 111, 312, 13, P[3]); t.kutu(140, g - 98, 312, 6, M[1]); t.kutu(140, g - 104, 312, 2, S_[4])
    r = random.Random(3)
    for _ in range(60):
        t.kutu(140 + r.randrange(306), g - 111 + r.randrange(10), r.randint(2, 7), r.randint(1, 3), r.choice((P[1], P[2], M[1])))
    t.kutu(366, g - 98, 5, 22, M[1]); t.cizgi(371, g - 92, 390, g - 74, M[1], 2)  # sarkan ışık kutusu
    t.kutu(84, g - 156, 5, 156, M[1]); t.kutu(84, g - 156, 1, 156, M[3])
    t.kutu(58, g - 184, 56, 32, GO[1]); t.kutu(60, g - 182, 52, 28, S_[4]); t.kutu(60, g - 160, 52, 6, P[3])
    yazi(t, 67, g - 178, 'BENZİN', P[1])
    s.tuval(t)
    s.sus('sehir', 'kaynak_yakit_a', 236, kare=0).sus('sehir', 'kaynak_yakit_a', 352, ayna=True, kare=1)
    s.sus('baslangic', 'kaynak_metal_a', 34, kare=0).sus('sehir', 'sus_moloz_b', 672).sus('baslangic', 'sus_cali_a', 128)
    s.sus('siginak', 'sus_cadir', 652)
    s.kisi('worker', 416).kisi('player', 444).kisi('doctor', 506, ayna=True, kare=2).kisi('worker', 300, 'work', 2, True)
    s.ates(474)
    return s.on_ot('baslangic', 90).on_plan('baslangic', 40)


def buyuk_saldiri_1():
    s = Sahne(23.0).gok(ay=(0.74, 0.17))
    s.bulut(200).katman('baslangic', 'uzak', 300, -30, 0.70).katman('baslangic', 'orman_uzak', 520, -18, 0.55)
    r = random.Random(11)
    for y0, d, pus, n, kuc in ((212, 9, 0.50, 34, True), (236, 8, 0.30, 26, True), (262, 6, 0.12, 13, False)):
        c = s.tepe(y0, d, TP[1], y0, pus)
        for i in range(n):
            x = int((i + r.uniform(0.1, 0.9)) / n * 704)
            if y0 == 262 and x < 230:
                continue
            s.kisi(r.choice(('walker', 'walker', 'runner', 'spitter')), x, 'walk', r.randrange(6), True, pus * 0.8, int(c[x]) + 3 - s.yer, kucuk=kuc)
    s.zemin()
    sarsinti(s, r, 8, 380, 710)
    s.kisi('brute', 560, 'walk', 2, True)
    duvar(s, 190, 3)
    s.bina('watchtower', 128, 'idle_2').sus('askeri', 'sus_kum', 60)
    for i, x in enumerate((44, 78, 104, 156)):
        s.kisi('soldier', x, 'attack' if i % 2 else 'defend', i)
    s.isik_ver(200, s.yer - 60, 110, 0.4)
    return s.on_ot().on_plan(kay=560)


def buyuk_saldiri_2():
    s = Sahne(23.0).gok(ay=(0.2, 0.16))
    orman_arka(s, 420)
    s.zemin()
    r = random.Random(4)
    sarsinti(s, r, 9, 0, 250, ayna=False)
    cit(s, 560, 2)
    s.bina('storage', 610)
    duvar(s, 384, 5)
    s.bina('wall', 360, 'damaged')
    s.kisi('brute', 316, 'attack', 4)
    t = Tuval(704, 396)
    for i in range(16):
        a = r.uniform(-2.6, -0.4); d = r.uniform(14, 52)
        x, y = 352 + math.cos(a) * d, s.yer - 44 + math.sin(a) * d
        t.cizgi(x, y, x + r.randint(-5, 5), y + r.randint(2, 5), r.choice(GV[2:5]), 2)
    s.tuval(t)
    for i, x in enumerate((520, 548, 584)):
        s.kisi('soldier' if i else 'player', x, 'attack' if i else 'idle', 1 + i, True)
    s.isik_ver(420, s.yer - 56, 130, 0.55)
    s.koy(ac('effects', 'lamp_flame', 'lamp_flame.png')[:, :ac('effects', 'lamp_flame', 'lamp_flame.png').shape[1] // 4], 432, -70, isikli=True)
    return s.on_ot().on_plan(kay=700)


def buyuk_saldiri_3():
    s = Sahne(23.4).gok(ay=(0.84, 0.15))
    orman_arka(s, 700)
    s.zemin()
    r = random.Random(9)
    sarsinti(s, r, 11, 400, 712)
    s.kisi('walker', 372, 'death', 3, True).kisi('runner', 430, 'death', 5, True)
    s.bina('barracks', 60, 'idle_2')
    duvar(s, 250, 2)
    s.bina('watchtower', 176, 'idle_3')
    for i, x in enumerate((214, 232)):
        s.kisi('soldier', x, 'attack', 3 + i)
    t = Tuval(704, 396)
    k = ac('effects', 'muzzle_flash', 'muzzle_flash.png')
    w = k.shape[1] // 3
    for x0, y0, x1, y1 in ((210, s.yer - 132, 428, s.yer - 26), (212, s.yer - 134, 560, s.yer - 24), (258, s.yer - 18, 372, s.yer - 20)):
        n = int(math.hypot(x1 - x0, y1 - y0))
        for i in range(0, n, 1):
            if (i // 14) % 3 == 0:
                t.nokta(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, AM[5])
        s.koy(k[:, :w], x0 + 6, y0 + k.shape[0] // 2 - s.yer, isikli=True)
    s.tuval(t, isikli=True)
    s.isik_ver(196, s.yer - 130, 96, 0.6)
    s.isik_ver(256, s.yer - 20, 60, 0.4)
    return s.on_ot().on_plan(kay=200)


def buyuk_saldiri_4():
    s = Sahne(6.25).gok(gunes=(0.60, 0.80))
    orman_arka(s, 260)
    s.duman(120, s.yer - 60, 190, 2, 0.75).duman(560, s.yer - 50, 170, 5, 0.75)
    s.zemin()
    s.bina('watchtower', 86, 'damaged').bina('headquarters', 214, 'idle_2').bina('storage', 340, 'damaged')
    cit(s, 420)
    s.bina('wall', 470, 'damaged').bina('wall', 494, 'idle_2').bina('wall', 518, 'damaged')
    for i, (z, x) in enumerate((('walker', 566), ('runner', 604), ('walker', 650), ('brute', 690))):
        s.kisi(z, x, 'death', 7 if z == 'brute' else 5, i % 2 == 0)
    s.kisi('player', 402).kisi('soldier', 376, kare=1).kisi('soldier', 440, kare=2).kisi('doctor', 300).kisi('worker', 276, 'work', 3)
    return s.on_ot().on_plan(kay=450)


def kapali_kapilar_1():
    s = Sahne(23.0, ton=(1, 1, .98)).gok(ay=(0.24, 0.16))
    s.bulut(500).katman('askeri', 'uzak', 60, 4, 0.74).katman('askeri', 'ordugah', 300, 4, 0.58).katman('askeri', 'karargah', 420, 14, 0.46).katman('askeri', 'cit', 700, 6, 0.30)
    s.zemin('askeri')
    s.sus('askeri', 'sus_kulube', 610).sus('askeri', 'sus_kum', 60)
    s.sus('sehir', 'kaynak_yakit_b', 150, ayna=False, kare=0).sus('kasaba', 'kaynak_ilac_a', 330, kare=0)
    s.sus('sehir', 'kaynak_odul_ilac', 452, kare=0)
    for i, (k, x) in enumerate((('soldier', 418), ('soldier', 486), ('soldier', 254), ('soldier', 560))):
        s.kisi(k, x, 'idle', i, i in (1,))
    s.huzme(204, s.yer - 14, 3, 11, 110, 0.4).huzme(388, s.yer - 14, 3, 9, 170, 0.5)
    s.isik_ver(452, s.yer - 20, 70, 0.35)
    return s.on_ot('askeri').on_plan('askeri', 200)


def _beton(s, x0, x1, h=84):
    t = Tuval(704, 396)
    g = s.yer
    r = random.Random(2)
    for x in range(x0, x1, 44):
        w = min(43, x1 - x)
        t.kutu(x, g - h, w, h, S_[2]); t.kutu(x, g - h, w, 5, S_[4]); t.kutu(x, g - h, 2, h, S_[3]); t.kutu(x + w - 2, g - h, 2, h, S_[1])
        t.kutu(x, g - 14, w, 14, S_[1])
        for _ in range(26):
            t.kutu(x + 3 + r.randrange(max(w - 12, 1)), g - h + 8 + r.randrange(h - 26), r.randint(2, 7), r.randint(1, 2), r.choice((S_[1], S_[3])))
    for x in range(x0, x1):
        y = g - h - 6 + round(4 * math.sin(x * 0.55))
        t.nokta(x, y, M[3]); t.nokta(x, g - h - 6 - round(4 * math.sin(x * 0.55)), M[2])
    s.tuval(t)
    return s


def kapali_kapilar_2():
    s = Sahne(22.6, ton=(.97, 1, 1.03)).gok(ay=(0.88, 0.15))
    s.bulut(100).katman('siginak', 'uzak', 200, 4, 0.70).katman('siginak', 'kapi', 0, 4, 0.40, lamba=0.9).katman('siginak', 'orman', 360, 14, 0.42)
    s.huzme(170, s.yer - 128, -62, 9, 300, 0.42).huzme(566, s.yer - 128, -128, 9, 300, 0.42)
    s.zemin('siginak')
    _beton(s, 0, 704)
    t = Tuval(704, 396)
    g = s.yer
    for x in (150, 546):  # nöbet kuleleri
        t.kutu(x, g - 126, 40, 126, S_[1]); t.kutu(x, g - 126, 3, 126, S_[2]); t.kutu(x - 6, g - 134, 52, 8, M[1]); t.kutu(x + 6, g - 118, 28, 14, GO[0])
        t.kutu(x + 14, g - 144, 14, 10, M[3]); t.kutu(x + 16, g - 142, 10, 6, AILE['lamba'][3])
    t.kutu(300, g - 78, 104, 78, M[1]); t.kutu(302, g - 76, 49, 76, M[2]); t.kutu(353, g - 76, 49, 76, M[2])
    for y in range(g - 70, g, 10):
        t.kutu(302, y, 100, 1, M[1])
    for i in range(300, 404, 12):
        t.kutu(i, g - 84, 6, 6, AM[3]); t.kutu(i + 6, g - 84, 6, 6, GO[1])
    s.tuval(t)
    t2 = Tuval(704, 396)
    yazi(t2, 330, g - 62, 'HAT 1', AM[4], 1)
    s.tuval(t2, True)
    s.sus('askeri', 'sus_kum', 250).sus('askeri', 'sus_kum', 460, ayna=True)
    s.kisi('soldier', 276).kisi('soldier', 436, ayna=True, kare=2)
    s.isik_ver(170, g - 139, 60, 0.7).isik_ver(566, g - 139, 60, 0.7).isik_ver(352, g - 50, 90, 0.4)
    return s.on_ot('siginak').on_plan('siginak', 640)


def kapali_kapilar_3():
    s = Sahne(22.0, ton=(.95, 1, 1.02)).gok(ay=(-1, 0))
    s.katman('siginak', 'uzak', 500, 4, 0.76).katman('siginak', 'orman', 100, 14, 0.52)
    s.zemin('siginak')
    r = random.Random(8)
    for i in range(15):
        s.kisi(r.choice(('worker', 'worker', 'doctor', 'engineer')), 30 + i * 46 + r.randint(-9, 9), 'idle', i, r.random() < 0.5, pus=0.34)
    t = Tuval(704, 396)
    g = s.yer
    h = 116
    for x in range(704):
        for y in range(g - h, g):
            if (x + y) % 10 == 0 or (x - y) % 10 == 0:
                t.nokta(x, y, M[2])
    for x in range(20, 704, 96):
        t.kutu(x, g - h - 16, 4, h + 16, M[3]); t.kutu(x, g - h - 16, 1, h + 16, M[5])
    t.kutu(0, g - h, 704, 2, M[3])
    for x in range(704):
        t.nokta(x, g - h - 9 + round(5 * math.sin(x * 0.5)), M[4]); t.nokta(x, g - h - 9 - round(5 * math.sin(x * 0.5)), M[2])
    s.tuval(t)
    for x, a in ((210, False), (500, True)):
        s.kisi('soldier', x, 'idle', 1, a)
    s.sus('askeri', 'sus_kum', 356).huzme(690, 30, 158, 9, 620, 0.26).yagmur()
    return s.on_ot('siginak').on_plan('siginak', 300)


def _salon(s, kay=0, los=1.0):
    s.katman('yeralti', 'salon', kay, 4, 0.40, lamba=0.9).katman('yeralti', 'borular', kay * 2 + 100, 4, 0.30, lamba=0.9)
    if los != 1.0:
        s.a *= los
    return s


def _icmekan(ton):
    s = Sahne(12.0, ton=ton)
    s.pus = np.array([96, 92, 78]) * np.array(ton)
    s.isik = np.array(ton) * 0.86
    s.dunya = np.array(ton) * 0.92
    return s


def kapali_kapilar_4():
    s = _icmekan((.50, .52, .60))
    t = Tuval(704, 396)
    g = s.yer
    r = random.Random(6)
    t.kutu(0, 0, 704, g, S_[1])
    for y in range(0, g, 36):
        t.kutu(0, y, 704, 1, S_[0])
        for x in range((y // 36 % 2) * 44, 704, 88):
            t.kutu(x, y, 1, 36, S_[0])
    for _ in range(260):
        t.kutu(r.randrange(700), r.randrange(g), r.randint(2, 9), r.randint(1, 2), r.choice((S_[0], S_[2])))
    t.kutu(0, g - 26, 704, 26, S_[0]); t.kutu(0, g - 27, 704, 1, S_[2])
    s.tuval(t)
    # Parmaklıklı pencere: dışarıda gece ve ışıldak
    d = Sahne(23.0, yer=262).gok(ay=(0.62, 0.36)).katman('siginak', 'uzak', 300, 4, 0.7).katman('siginak', 'orman', 60, 14, 0.42).huzme(450, 262, -70, 8, 260, 0.4)
    s.a[96:206, 392:560] = d.a[96:206, 392:560]
    t = Tuval(704, 396)
    for x, y, w, h in ((386, 90, 180, 6), (386, 206, 180, 8), (386, 90, 6, 120), (560, 90, 6, 120)):
        t.kutu(x, y, w, h, S_[3])
    for x in range(410, 560, 21):
        t.kutu(x, 96, 3, 110, M[0])
    s.tuval(t)
    s.zemin('yeralti')
    s.sus('yeralti', 'sus_raf', 610).sus('siginak', 'sus_masa', 250).sus('yeralti', 'sus_sedye', 70)
    s.kisi('player', 316, ayna=True)
    s.isik_ver(250, g - 40, 130, 0.75).huzme(476, 150, 128, 16, 250, 0.10, (150, 170, 210))
    return s


def yeni_safak_1():
    s = Sahne(23.0).gok(ay=(0.13, 0.17))
    s.bulut(620).katman('siginak', 'uzak', 420, 4, 0.72).katman('siginak', 'orman', 700, 14, 0.44)
    c = s.tepe(s.yer - 40, 5, TP[1], 3, 0.42)
    r = random.Random(12)
    for i in range(40):
        x = int((i + r.uniform(0.1, 0.9)) / 40 * 704)
        if abs(x - 352) > 130:
            s.kisi(r.choice(('walker', 'runner')), x, 'walk', r.randrange(6), x > 352, 0.42, int(c[x]) + 3 - s.yer, kucuk=True)
    s.zemin('siginak')
    s.sus('siginak', 'sus_giris', 352)
    mx, my = 326, s.yer - 170
    for i, q in enumerate(range(26, 250, 30)):
        for a in np.arange(math.pi, 2 * math.pi, 1.0 / q):
            if int(a * q / 7) % 2 == 0:
                s.nokta(mx + math.cos(a) * q, my + math.sin(a) * q * 0.62, AM[4], 0.85 - i * 0.09)
    s.isik_ver(mx, my, 46, 0.7).isik_ver(364, s.yer - 26, 80, 0.5)
    s.kisi('player', 448, ayna=True).kisi('engineer', 480, ayna=True, kare=1).kisi('soldier', 236, kare=2, ayna=True)
    return s.on_ot('siginak').on_plan('siginak', 420)


def yeni_safak_2():
    s = Sahne(20.1).gok(ay=(0.3, 0.14))
    orman_arka(s, 560)
    s.duman(96, s.yer - 50, 170, 3, 0.55).duman(430, s.yer - 40, 150, 8, 0.5).duman(640, s.yer - 40, 170, 6, 0.55)
    s.zemin()
    r = random.Random(21)
    sarsinti(s, r, 10, 420, 712)
    s.kisi('denek0', 500, 'attack', 4, True)
    s.bina('barracks', 66, 'damaged').bina('watchtower', 160, 'idle_2')
    duvar(s, 306, 2)
    s.bina('wall', 354, 'damaged')
    for i, x in enumerate((206, 232, 262, 284)):
        s.kisi('soldier' if i != 1 else 'player', x, 'attack' if i != 1 else 'idle', 2 + i)
    s.kisi('walker', 400, 'death', 5, True)
    s.ates(404, 1).ates(616, 2)
    s.isik_ver(300, s.yer - 20, 90, 0.35)
    return s.on_ot().on_plan(kay=100)


def yeni_safak_3():
    s = Sahne(6.35, ton=(1.02, 1, .98)).gok(gunes=(0.58, 0.62))
    x, y = 408, 170
    d = np.hypot(s.xx - x, s.yy - y)
    s.a[d < 24] = np.array([255, 232, 168])
    s.bulut(300).katman('siginak', 'uzak', 640, 4, 0.66).katman('baslangic', 'uzak', 200, 4, 0.60).katman('baslangic', 'orman_uzak', 500, 4, 0.50)
    s.zemin()
    s.sus('sehir', 'sus_telsiz', 500).sus('baslangic', 'kaynak_metal_b', 96, kare=0).sus('baslangic', 'sus_cali_a', 640).sus('baslangic', 'sus_cali_b', 180).sus('baslangic', 'sus_taslar', 250)
    s.kisi('player', 392, ayna=True).kisi('engineer', 450, ayna=False, kare=1).kisi('worker', 354, ayna=True, kare=2)
    for ax in (150, 226, 612):  # uzaktan yanıt veren vericiler
        for i, q in enumerate((6, 11, 16)):
            for a in np.arange(math.pi * 1.15, math.pi * 1.85, 0.5 / q):
                s.nokta(ax + math.cos(a) * q, s.yer - 74 + math.sin(a) * q, AM[1], 0.85 - i * 0.2)
        for yy in range(30):
            s.nokta(ax, s.yer - 72 + yy, GV[1], 0.8)
    return s.on_ot().on_plan(kay=250)


def yeni_safak_4():
    s = Sahne(9.5).gok()
    orman_arka(s, 840, yakin=False)
    s.zemin()
    cit(s, 150, 3)
    s.bina('watchtower', 668, 'idle_3').bina('storage', 66, 'idle_3').bina('headquarters', 196, 'idle_3').bina('barracks', 338, 'idle_2').bina('farm', 468, 'idle_3').bina('farm', 590, 'idle_2')
    s.sus('baslangic', 'sus_fici', 274)
    s.kisi('worker', 440, 'work', 2).kisi('worker', 556, 'work', 4, True).kisi('player', 288).kisi('doctor', 312, ayna=True, kare=1).kisi('worker', 126, 'walk', 2).kisi('soldier', 636, kare=1).kisi('engineer', 398, 'walk', 3, True)
    return s.on_ot().on_plan(kay=880)


def _kapsul(t, x, g, dolu=True, kirik=False):
    Y = [rgb(c) for c in ('#1c2a20', '#2c4433', '#43694c', '#6b9a68', '#a9c98c')]
    h, w = 150, 58
    t.kutu(x, g - h, w, h, Y[0])
    if dolu:
        for y in range(g - h + 22, g):
            for xx in range(x + 2, x + w - 2):
                f = abs(xx - x - w / 2) / (w / 2)
                q = 3 - int(f * 2.6 + float(bayer(np.array(xx), np.array(y))) * 0.9)
                t.nokta(xx, y, Y[max(q, 1)])
        t.kutu(x + 2, g - h + 21, w - 4, 2, Y[4])
    t.kutu(x + 6, g - h + 4, 2, h - 14, Y[3] if not kirik else Y[1]); t.kutu(x, g - h, 2, h, M[2]); t.kutu(x + w - 2, g - h, 2, h, M[1])
    if kirik:
        for a, b, c, d in ((x + 2, g - 96, x + 20, g - 60), (x + 20, g - 60, x + 8, g - 26), (x + 56, g - 110, x + 36, g - 72), (x + 36, g - 72, x + 52, g - 30)):
            t.cizgi(a, b, c, d, Y[4], 2)
    for y, b in ((g - h - 16, 16), (g - 12, 12)):
        t.kutu(x - 6, y, w + 12, b, M[1]); t.kutu(x - 6, y, w + 12, 3, M[3])
        for xx in range(x - 2, x + w + 4, 12):
            t.kutu(xx, y + b // 2, 3, 3, P[2])


def yeralti_1():
    s = _salon(_icmekan((.92, .92, .88)), 60)
    t = Tuval(704, 396)
    g = s.yer
    t.kutu(280, g - 210, 144, 84, S_[1]); t.kutu(283, g - 207, 138, 78, S_[2])
    for k in range(34):
        t.kutu(352 - k // 2 - 1, g - 200 + k, k + 2, 1, S_[5])
    for k in range(16):
        t.kutu(352 - k // 2, g - 186 + k + 4, k, 1, S_[2])
    yazi(t, 317, g - 158, 'ATLAS', S_[5], 2)
    s.tuval(t)
    s.zemin('yeralti')
    s.sus('yeralti', 'sus_jenerator', 150).sus('yeralti', 'sus_kulube', 570).sus('yeralti', 'sus_varil', 250)
    s.katman('yeralti', 'kolon', 480, 6, 0.16, lamba=0.9).katman('yeralti', 'tavan', 0, 88 - s.yer - 4, 0.1, 0)
    s.kisi('player', 352).kisi('soldier', 300, kare=1).kisi('engineer', 226, 'work', 2, True)
    s.isik_ver(352, g - 160, 170, 0.45).isik_ver(200, g - 60, 90, 0.35)
    return s


def yeralti_2():
    s = _salon(_icmekan((.52, .60, .52)), 420)
    g = s.yer
    t = Tuval(704, 396)
    for i, x in enumerate((46, 176, 322, 452, 588)):
        _kapsul(t, x, g - 4, i in (0, 4), i == 2)
    s.tuval(t, True)
    s.zemin('yeralti')
    r = random.Random(2)
    for _ in range(26):
        s.nokta(352 + r.randint(-60, 60), g + r.randint(0, 6), rgb('#a9c98c'))
    s.katman('yeralti', 'tavan', 300, 88 - s.yer - 4, 0.1, 0)
    s.kisi('player', 274).kisi('soldier', 236, kare=1).sus('yeralti', 'sus_sedye', 430)
    for x in (75, 617):
        s.isik_ver(x, g - 70, 110, 0.4, np.array([150, 215, 130]))
    return s


def yeralti_3():
    s = _icmekan((.60, .60, .56))
    s.a[:] = np.array(S_[0]) * 0.55
    _salon(s, 200, 0.42)
    t = Tuval(704, 396)
    Y = [rgb(c) for c in ('#111a13', '#18261b', '#5f8f5a', '#a9c98c')]
    t.kutu(0, 330, 704, 66, GV[1]); t.kutu(0, 330, 704, 3, GV[3])
    t.kutu(150, 34, 404, 262, M[0]); t.kutu(154, 38, 396, 254, M[2]); t.kutu(154, 38, 396, 4, M[4]); t.kutu(154, 286, 396, 6, M[1])
    t.kutu(176, 58, 352, 212, GO[0])
    for y in range(62, 266):
        t.kutu(180, y, 344, 1, Y[1] if y % 3 else Y[0])
    t.kutu(300, 296, 104, 22, M[1]); t.kutu(262, 316, 180, 14, M[2]); t.kutu(262, 316, 180, 2, M[4])
    t.kutu(520, 278, 10, 5, AM[4])
    r = random.Random(1)
    for _ in range(90):
        t.kutu(156 + r.randrange(388), r.choice((r.randint(42, 55), r.randint(272, 284))), r.randint(2, 6), 1, r.choice((M[1], M[3])))
    yazi(t, 196, 74, 'ATLAS BİYOTEKNOLOJİ', Y[2]); yazi(t, 196, 98, 'PROJE', Y[3], 2); yazi(t, 276, 90, 'SINIR-7', AM[4], 3)
    for i, m in enumerate(('AMAÇ : YARALANMAYAN ASKER', 'DENEK: 0', 'DURUM: KAYIP')):
        yazi(t, 196, 142 + i * 18, m, Y[2])
    t.kutu(192, 206, 216, 17, P[2]); yazi(t, 198, 209, 'GİZLİ - ASKERİ SÖZLEŞME', S_[5]); t.kutu(196, 238, 7, 11, Y[3])
    s.tuval(t, True)
    s.isik_ver(352, 164, 330, 0.30, np.array([170, 215, 140]))
    return s


def yeralti_4():
    s = _salon(_icmekan((.62, .52, .48)), 760, 0.8)
    g = s.yer
    t = Tuval(704, 396)
    t.kutu(150, 0, 404, g, S_[1]); r = random.Random(3)
    for _ in range(500):
        t.kutu(152 + r.randrange(394), r.randrange(g - 2), r.randint(2, 9), r.randint(1, 3), r.choice((S_[0], S_[1], S_[2])))
    for x in (150, 548):
        t.kutu(x, 0, 6, g, S_[3])
    t.kutu(232, g - 226, 240, 226, M[1]); t.kutu(232, g - 226, 240, 4, M[4]); t.kutu(248, g - 210, 208, 210, GO[0])
    # Dışa bükülmüş iki kanat
    for y in range(g - 210, g):
        f = (y - g + 210) / 210
        yam = 26 + 22 * math.sin(f * math.pi) + 5 * math.sin(f * 21)
        a, b = int(352 - yam), int(352 + yam * 0.8)
        for x in range(248, a):
            t.nokta(x, y, M[2] if (x - 248) % 26 else M[1])
        for x in range(b, 456):
            t.nokta(x, y, M[2] if (456 - x) % 26 else M[1])
        for k in range(3):
            t.nokta(a - 1 - k, y, M[4 - k]); t.nokta(b + k, y, M[3 - min(k, 2)])
    for y in (g - 180, g - 104, g - 40):
        t.kutu(248, y, 42, 8, P[2]); t.kutu(414, y, 42, 8, P[2])
    for i in range(4):
        t.cizgi(276 + i * 8, g - 150, 262 + i * 8, g - 84, M[4]); t.cizgi(424 + i * 7, g - 132, 432 + i * 7, g - 70, M[4])
    t.kutu(318, g - 252, 68, 22, S_[5]); t.kutu(320, g - 250, 64, 18, S_[4]); yazi(t, 326, g - 247, 'HÜCRE 0', P[1])
    s.tuval(t)
    s.zemin('yeralti')
    s.kisi('denek0', 352, 'idle', 1, siluet=(30, 20, 17), dip=0)
    for dx in (-3, 3):
        s.nokta(352 + dx + 5, g - 66, (236, 92, 52))
    s.sus('yeralti', 'sus_moloz', 268).sus('yeralti', 'sus_moloz', 450, ayna=True)
    s.kisi('soldier', 176).kisi('player', 206)
    kizil = np.array([255, 70, 40])
    s.isik_ver(352, g - 236, 230, 0.55, kizil).isik_ver(190, g - 40, 90, 0.25)
    return s


URET = [menu_bg, acilis_3, buyuk_saldiri_1, buyuk_saldiri_2, buyuk_saldiri_3, buyuk_saldiri_4, kapali_kapilar_1, kapali_kapilar_2,
        kapali_kapilar_3, kapali_kapilar_4, yeni_safak_1, yeni_safak_2, yeni_safak_3, yeni_safak_4, yeralti_1, yeralti_2, yeralti_3, yeralti_4]

if __name__ == '__main__':
    for f in URET:
        if len(sys.argv) == 1 or f.__name__ in sys.argv[1:]:
            f().yaz(f.__name__)
