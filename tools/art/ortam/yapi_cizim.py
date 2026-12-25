"""Terk edilmiş yapı ve araç çizimleri için ortak parçalar (askeri, hastane, sanayi): oluklu sac, silindir, duvar, pencere,
kum torbası, tel örgü, tekerlek, varil, sandık, tel rulo ve bu bölgelerin sırt, zemin, ön plan kalıpları.
`ortam_cizim.py` üstüne kuruludur; kuralları aynıdır (1 px, alfa 0/255, tohumlu)."""
import math
import random

import baslangic
from ortam_cizim import AILE, BAYER, W, Tuval, cali, dal, gurultu, kume, ot, sirt_cizgisi

G, K, A_, O, T, S_, M, P, KM, L, GO = (AILE[k] for k in ('govde', 'kizil', 'amber', 'ot', 'toprak', 'tas', 'metal', 'pas',
                                                         'kumas', 'lamba', 'golge'))


# --- Yüzeyler ---
def ton(renk, v, x, y):
    """0..1 ışık değerini düzenli noktalı geçişle diziye çevirir."""
    k = v * (len(renk) - 1) + (BAYER[int(y) % 4, int(x) % 4] - 0.5) * 0.7
    return renk[max(0, min(len(renk) - 1, int(k + 0.5)))]


def paslandir(t, x, y, w, h, r, esik=0.6, renk=None, olcek=7):
    """Var olan pikselleri aşağı süzülen, kenarı noktalı lekelerle paslandırır."""
    renk = renk or P[1:4]
    n = gurultu(int(w), int(h), olcek, r)
    ince = gurultu(int(w), max(2, int(h) // 4), 3, r)
    for yy in range(int(h)):
        for xx in range(int(w)):
            v = n[yy, xx] * 0.62 + ince[min(yy // 4, ince.shape[0] - 1), xx] * 0.38 + (BAYER[yy % 4, xx % 4] - 0.5) * 0.16
            if v > esik and t.dolu(x + xx, y + yy):
                t.nokta(x + xx, y + yy, renk[1 if v > esik + 0.1 and r.random() < 0.8 else (2 if v > esik + 0.17 else 0)])


def akinti(t, x, y, w, h, r, adet, renk, boy=(5, 18)):
    """Aşağı süzülen pas ya da kir izi; yalnız dolu pikselde."""
    for _ in range(adet):
        px, py = x + r.randrange(max(1, int(w))), y + r.randrange(max(1, int(h)))
        c = renk[r.randrange(len(renk))]
        for k in range(r.randint(*boy)):
            if t.dolu(px, py + k) and py + k < y + h:
                t.nokta(px, py + k, c)


def panel(t, x, y, w, h, renk, oluk=0, isik=0.62):
    """Düz ya da oluklu yüzey: üst ve sol kenar aydınlık, sağ ve dip koyu."""
    for yy in range(int(h)):
        for xx in range(int(w)):
            v = isik - 0.18 * xx / max(1, w) - 0.16 * yy / max(1, h)
            if oluk:
                q = xx % oluk
                v += 0.16 if q == 0 else (-0.2 if q == oluk - 1 else 0)
            if yy == 0 or xx == 0:
                v += 0.22
            elif yy == int(h) - 1 or xx == int(w) - 1:
                v -= 0.25
            t.nokta(x + xx, y + yy, ton(renk, max(0, min(1, v)), x + xx, y + yy) if not oluk else renk[max(0, min(len(renk) - 1, round(v * (len(renk) - 1))))])


def silindir(t, x, y, w, h, renk, yatay=False, halka=0):
    """Dik (bacalı, silolu) ya da yatay (tank, boru) silindir; ışık sol üstten."""
    n = h if yatay else w
    for yy in range(int(h)):
        for xx in range(int(w)):
            f = ((yy if yatay else xx) + 0.5) / n
            v = max(0.0, 1.0 - abs(f - 0.28) / (0.3 if f < 0.28 else 0.74)) * 0.86 + 0.06
            u = xx if yatay else yy
            if halka and u % halka == 0:
                v += 0.18
            elif halka and u % halka == 1:
                v -= 0.2
            t.nokta(x + xx, y + yy, ton(renk, max(0, min(1, v)), x + xx, y + yy))


def tugla(t, x, taban, ust, w, r, renk=None, derz=None):
    """Tuğla duvar; `ust(xx)` o sütunun yüksekliği (px)."""
    renk = renk or [P[1], S_[2], P[0], S_[1], P[1]]
    derz = derz or S_[0]
    ton_ = {}
    for xx in range(int(w)):
        b = int(ust(xx))
        for k in range(b):
            y = taban - 1 - k
            s = k // 4
            h = (xx + (4 if s % 2 else 0))
            if k % 4 == 3 or h % 8 == 7:
                c = derz
            else:
                c = ton_.setdefault((s, h // 8), renk[r.randrange(len(renk))])
            t.nokta(x + xx, y, S_[3] if k == b - 1 and c != derz else c)


def siva(t, x, taban, ust, w, r, renk, dokuk=0.7, alt=None):
    """Sıvalı duvar: yumuşak lekeli, yer yer dökülüp altındaki tuğlayı gösterir."""
    hh = int(max(ust(i) for i in range(int(w)))) + 1
    n = gurultu(int(w), hh, 19, r)
    n2 = gurultu(int(w), hh, 9, r)
    alt = alt or [P[1], S_[1], P[0]]
    for xx in range(int(w)):
        b = int(ust(xx))
        for k in range(b):
            y = taban - 1 - k
            c = ton(renk, 0.72 - 0.2 * xx / w + (n[k, xx] - 0.5) * 0.35 - (0.22 if k < 8 else 0), x + xx, y)
            if n2[k, xx] > dokuk:
                c = S_[0] if (k % 4 == 3 or (xx + (4 if k // 4 % 2 else 0)) % 8 == 7) else alt[(k // 4 * 3 + (xx + (4 if k // 4 % 2 else 0)) // 8) % len(alt)]
            if k >= b - 1:
                c = renk[-1]
            t.nokta(x + xx, y, c)


def pencere(t, x, y, w, h, r, cerceve, tur=None):
    """Kırık, karanlık ya da tahtayla kapatılmış pencere."""
    tur = tur if tur is not None else r.random()
    t.kutu(x - 1, y - 1, w + 2, h + 2, cerceve[1])
    t.kutu(x, y, w, h, GO[1])
    if tur < 0.55:
        for yy in range(h):                                                # kalan cam: köşede açık üçgen
            for xx in range(w):
                if xx + yy < w * 0.7:
                    t.nokta(x + xx, y + yy, M[1] if (xx + yy) % 5 else M[2])
        t.kutu(x + w // 2, y, 1, h, cerceve[1])
    elif tur < 0.78:
        for k in range(0, h, 4):
            t.cizgi(x - 1, y + k + r.randint(0, 1), x + w, y + k + r.randint(0, 1), G[3], 2)
    t.kutu(x - 2, y + h, w + 4, 2, cerceve[-1])


# --- Nesneler ---
def kumtorba(t, x, taban, w, sira, r, renk=None, daral=4):
    """Kum torbası duvarı: şaşırtmalı sıralar, yukarı daralır."""
    renk = renk or KM
    for s in range(sira):
        x0 = x + s * daral + (4 if s % 2 else 0)
        x1 = x + w - s * daral
        px = x0
        while px + 6 <= x1:
            u = min(10, int(x1 - px))
            for yy in range(5):
                for xx in range(u):
                    if yy in (0, 4) and xx in (0, u - 1):
                        continue
                    v = 0.85 - yy * 0.2 - 0.02 * xx + r.uniform(-0.04, 0.04)
                    t.nokta(px + xx, taban - 5 - s * 4 + yy, renk[max(0, min(3, int(v * 4)))])
            t.nokta(px + u - 1, taban - 3 - s * 4, renk[0])
            px += u


def tekerlek(t, cx, cy, rr, jant=True, lastik=True):
    for yy in range(-rr - 1, rr + 2):
        for xx in range(-rr - 1, rr + 2):
            d = math.hypot(xx, yy)
            if d > rr + 0.4:
                continue
            if d > rr * 0.58:
                if not lastik:
                    continue
                c = S_[0] if xx + yy < -rr * 0.5 else GO[1]
                if d > rr - 0.7:
                    c = GO[0]
            elif jant:
                c = M[3] if xx + yy < -rr * 0.2 else M[2]
                if d < rr * 0.22:
                    c = M[0]
            else:
                c = GO[0]
            t.nokta(cx + xx, cy + yy, c)


def varil(t, x, taban, renk, r, w=12, h=18, pas=0.62):
    silindir(t, x, taban - h, w, h, renk)
    for k in (0, h // 3, h * 2 // 3, h - 1):
        t.kutu(x, taban - h + k, w, 1, renk[-1] if k == 0 else renk[1])
        t.kutu(x, taban - h + k, w // 2, 1, renk[-1])
    paslandir(t, x, taban - h, w, h, r, pas)


def varil_yatik(t, x, taban, renk, r, w=19, h=12):
    silindir(t, x, taban - h, w, h, renk, True)
    for k in (0, w // 3, w * 2 // 3):
        t.kutu(x + k, taban - h, 1, h, renk[1])
    for yy in range(h):
        for xx in range(-2, 3):
            if math.hypot(xx / 2.6, (yy - h / 2 + 0.5) / (h / 2)) < 1:
                t.nokta(x + xx, taban - h + yy, renk[2] if xx < 1 else renk[1])
    t.nokta(x, taban - h + 4, GO[0])
    paslandir(t, x, taban - h, w, h, r, 0.6)


def sandik(t, x, taban, w, h, renk, acik=None, serit=None):
    """Kapaklı uzun kasa. `acik`: içinden görünen renk (kapağı kalkık)."""
    panel(t, x, taban - h, w, h, renk)
    t.kutu(x, taban - h // 2 - 1, w, 1, renk[1])
    for q in (3, w - 5):
        t.kutu(x + q, taban - h, 2, h, renk[1])
        t.kutu(x + q, taban - h, 1, h, renk[-1])
    if serit:
        t.kutu(x + w // 2 - 3, taban - h // 2 - 2, 6, 2, serit)
    if acik is not None:
        t.cizgi(x + 1, taban - h - 1, x + 3, taban - h - 8, renk[1], 2)
        for q in range(w - 2):
            t.kutu(x + 2 + q, taban - h - 8, 1, 2, renk[-1] if q < w * 0.6 else renk[2])
        t.kutu(x + 1, taban - h - 1, w - 2, 2, GO[0])
        if acik:
            for q in range(2, w - 3, 3):                                   # uçları görünen fişekler / kutular
                t.kutu(x + q, taban - h - 4, 2, 4, acik[1])
                t.nokta(x + q, taban - h - 4, acik[2])
                t.nokta(x + q, taban - h - 3, acik[2])


def rulo(t, x0, x1, taban, rr, renk, adim=5):
    """Yere serilmiş dikenli tel rulosu."""
    x = x0
    k = 0
    while x < x1:
        for i in range(44):
            a = math.tau * i / 44
            t.nokta(round(x + math.cos(a) * rr * 0.7), round(taban - rr + math.sin(a) * rr), renk[1 if i % 11 else 2])
        x += adim
        k += 1


def orgu(t, x0, x1, taban, h, r, delik=(), ust_tel=True, egik=0.0):
    """Tel örgü çit: direkler, seyrek baklava örgü, tepede eğik dikenli tel. `delik`: (x, yarıçap)."""
    def yok(x, y):
        return any(math.hypot((x - dx) * 1.0, (taban - y) * 0.8) < dr for dx, dr in delik)
    for x in range(int(x0), int(x1)):
        for k in range(2, h):
            y = taban - k
            if ((x + k) % 7 == 0 or (x - k) % 7 == 0) and not yok(x, y):
                t.nokta(x + egik * k, y, M[2])
        if not yok(x, taban - h):
            t.nokta(x + egik * h, taban - h, M[3])
    x = x0
    while x <= x1:
        for k in range(h + 4):
            t.nokta(x + egik * k, taban - k, M[3])
            t.nokta(x + 1 + egik * k, taban - k, M[1])
        if ust_tel:
            for k in range(8):
                t.nokta(x + egik * h - k * 0.7, taban - h - 4 - k, M[2])
        x += 46
    if ust_tel:
        for q in (3, 6, 9):
            for xx in range(int(x0), int(x1)):
                f = ((xx - x0) % 46) / 46
                y = taban - h - 2 - q + 3 * f * (1 - f) * 2
                t.nokta(xx + egik * h - q * 0.6, y, M[1])
                if xx % 9 == q:
                    t.nokta(xx + egik * h - q * 0.6, y - 1, M[2])


def sarmasik(t, x, y, w, h, r, renk, adet):
    """Duvardan sarkan ya da tırmanan yeşillik; yalnız dolu pikselin çevresinde."""
    for _ in range(adet):
        px, py = x + r.randrange(max(1, int(w))), y + r.randrange(max(1, int(h)))
        if t.dolu(px, py):
            kume(t, px, py, r.uniform(4, 9), r.uniform(4, 8), renk, r)


def ot_kusagi(t, taban, r, renk, boy=(5, 13), yogun=0.8, adim=3):
    """Katmanın dibini zemine bağlayan kesintisiz otluk."""
    for x in range(0, t.w, adim):
        if r.random() < yogun:
            ot(t, x, taban + 3, r.uniform(*boy), renk, r, 4, 4)
    for x in range(t.w):
        for y in range(taban + 1, t.h):
            t.nokta(x, y, renk[0])


# --- Bölge kalıpları ---
def sirtlar(tohum, on=None, a=62, b=108):
    """Uzak katman: sisli iki sırt; `on(t, r, y1, y2)` iki sırtın arasına siluet koyar."""
    r = random.Random(tohum)
    h = 170
    t = Tuval(W, h, True)
    y1 = sirt_cizgisi(W, a, 26, r, [(1, 0.6), (2, 0.5), (3, 0.35), (7, 0.08), (13, 0.04)])
    y2 = sirt_cizgisi(W, b, 16, r, [(2, 0.6), (3, 0.5), (5, 0.3), (11, 0.08)])
    for x in range(W):
        for y in range(int(y1[x]), h):
            t.nokta(x, y, S_[3] if y - y1[x] > 10 + 26 * BAYER[y % 4, x % 4] else S_[2])
    if on:
        on(t, r, y1, y2)
    for x in range(W):
        d = 2 + 3 * abs(math.sin(x * 0.9)) * r.random() + (3 if r.random() < 0.12 else 0)
        for y in range(int(y2[x] - d), h):
            t.nokta(x, y, S_[2] if y - y2[x] > 8 + 30 * BAYER[y % 4, x % 4] else O[1])
    return t


def ufuk_dolgu(t, y0, renk):
    for x in range(W):
        yy = y0[x] + 6 + 3 * math.sin(x * 0.21) * math.sin(x * 0.07)
        for y in range(int(yy), t.h):
            t.nokta(x, y, renk[0] if (y - yy) > 14 * BAYER[y % 4, x % 4] + 3 else renk[1])


def zemin(tohum, ustune):
    """Bütün dünyanın toprağı (sınırda renk sıçramasın), üstüne bölgenin kaplaması: `ustune(t, r, yuz)`; `yuz[x]` yüzeyin y'si."""
    t = baslangic.zemin()
    r = random.Random(tohum)
    yuz = [int((t.a[:, x, 3] > 0).argmax()) for x in range(W)]
    ustune(t, r, yuz)
    return t


def kaplama(t, r, yuz, parcalar, renk, kalin, derz=0, ot_renk=None):
    """Toprağa gömülü beton/asfalt/taş döşeme parçaları: üstü düz, kenarı kırık, derzinden ot çıkar."""
    for x0, x1 in parcalar:
        n = gurultu(x1 - x0, kalin + 4, 9, r)
        for x in range(x0, x1):
            u = min(x - x0, x1 - 1 - x)
            d = kalin if u > 14 else kalin * u / 14
            d += (n[0, x - x0] - 0.5) * 3
            for k in range(int(d)):
                y = yuz[x % W] + k
                v = 0.62 - 0.4 * k / kalin + (n[k, x - x0] - 0.5) * 0.35
                c = ton(renk, v, x, y)
                if k == 0:
                    c = renk[-1] if n[1, x - x0] > 0.35 else renk[-2]
                if derz and (x - x0 + (k // 3 if n[2, x - x0] > 0.5 else 0)) % derz == 0 and k < kalin:
                    c = renk[0]
                t.nokta(x, y, c)
        for _ in range((x1 - x0) // 38):                                   # çatlak
            x, y = r.randrange(x0 + 12, x1 - 12), 0
            while y < kalin - 1:
                t.nokta(x, yuz[x % W] + y, renk[0])
                x += r.choice((-1, 0, 1, 1))
                y += 1


def zemin_ot(tohum, renk, yaprak, yogun=0.75):
    r = random.Random(tohum)
    t = Tuval(W, 16, True)
    yog = gurultu(W, 2, 60, r, True)[0]
    for x in range(W):
        if r.random() < max(0.0, yog[x] - 0.36) * yogun:
            ot(t, x, 11, r.uniform(3, 8), renk, r, 3, 2)
    for x in range(W):
        if yog[x] > 0.5 and r.random() < 0.7:
            t.nokta(x, 11, renk[1])
            t.nokta(x, 12, renk[0])
    for _ in range(18):
        kume(t, r.randrange(W), 11, r.uniform(3, 7), 2, yaprak, r)
    return t


def on_plan(tohum, kumeler):
    """Koyu ön plan toprağı. `kumeler`: (x, yarı genişlik, çizen(t, r, x, y0)); çizen yalnız `golge` tonu kullanır."""
    r = random.Random(tohum)
    h = 128
    t = Tuval(W, h, True)
    g = GO
    y0 = sirt_cizgisi(W, 93, 5, r, [(1, 0.7), (3, 0.5), (5, 0.3)])
    for x, u, _ in kumeler:
        for i in range(-u - 26, u + 27):
            f = max(0.0, 1 - (abs(i) / (u + 26)) ** 2)
            y0[(x + i) % W] -= 24 * f ** 1.3
    for x, u, f in kumeler:
        f(t, r, x, y0)
    for x in range(W):
        for y in range(int(y0[x]), h):
            t.nokta(x, y, g[1] if y - y0[x] < 3 + 6 * BAYER[y % 4, x % 4] else g[0])
    for x in range(0, W, 2):
        k = 0.5 + 0.5 * math.sin(math.tau * 2 * x / W + tohum) * math.sin(math.tau * 5 * x / W)
        ot(t, x, int(y0[x]) + 2, r.uniform(4, 9) + 11 * max(0, k - 0.55), [g[0], g[1], g[1], g[2]], r, 3, 3)
    for x, u, _ in kumeler:
        for i in range(-u, u + 1, 3):
            f = 1 - (abs(i) / (u + 1)) ** 2
            ot(t, x + i, int(y0[(x + i) % W]) + 2, 7 + 15 * f * r.uniform(0.5, 1.0), [g[0], g[1], g[1], g[2]], r, 2, 3)
    return t


def dip_otu(t, r, renk=None, adim=6, boy=(4, 9)):
    """Kaynak ve süsün dibini zemine bağlayan ot."""
    for x in range(3, t.w - 2, adim):
        ot(t, x, t.h - 1, r.uniform(*boy), renk or O[1:5], r, 3, 3)


def sinir_zarfi(w, x):
    return max(0.0, 1 - (abs(x - w / 2) / (w / 2 - 14)) ** 2.4)


def sinir_dip(t, r, renkler, taban):
    """Sınır çiziminin kapalı dibi: iki yana alçalan çalı ve ot."""
    w = t.w
    for x in range(26, w - 20, 12):
        hh = (16 + 20 * r.random()) * (0.45 + 0.55 * sinir_zarfi(w, x))
        kume(t, x, taban - hh * 0.4, 13, hh * 0.5, r.choice(renkler), r)
    for x in range(14, w - 14):
        for y in range(int(taban - 10 * min(1.0, sinir_zarfi(w, x) * 3)), taban):
            if not t.dolu(x, y):
                t.nokta(x, y, O[0])
        if x % 3 == 0:
            ot(t, x, taban, r.uniform(5, 13), O[0:4], r, 4, 4)
