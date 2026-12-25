#!/usr/bin/env python3
"""Bölge sınırında katmanların nerede bölüneceğini dokudan ölçer ve `data/ambience/<bölge>/ortam.tres`'e yazar
(`AmbienceLayer.cuts_start`, `cuts_end`, `cells`). Katman çizimi değişince yeniden çalıştır: python3 tools/art/ortam/birlesim.py
- Yakın katman (hız 0,2 ve üstü): nesnelerin arasındaki alçak sütunlar. Bölge böyle bir sütunda biter, komşu orada başlar.
- Dolu karolar (`tiles`): katmanın çoğu boş piksel olduğundan yalnız bunlar çizilir.
- Uzak katman: bütün duran parçalar (yapı) ve ince dilimler (tepe); sınıra yaklaşınca parça parça ufka iner."""
import os
import re

import numpy as np
from PIL import Image

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
BOLGELER = ('baslangic', 'orman', 'hastane', 'kasaba', 'askeri', 'sanayi', 'sehir', 'siginak', 'yeralti')
UZAK_HIZ = 0.2
# Teli olan katmanda kesik direğin dibindedir: (başlangıçlar, bitişler)
TELLI = {
    'baslangic/orman_uzak': ([132, 502, 812], [168, 538, 848]),
    'kasaba/kasaba_uzak': ([117, 456, 805], [153, 492, 841]),
    'kasaba/kasaba_yakin': ([89, 447, 805], [127, 485, 843]),
    'sehir/kuleler': ([24, 848], [98, 346, 630, 778, 912]),
    'sehir/yakin': ([93, 422, 780], [139, 468, 831]),
}


def yukseklik(a):
    return np.where(a.any(0), a.shape[0] - a.argmax(0), 0)


def dip(a, x):
    """Sütunun dibindeki kütlenin yüksekliği (seyrek çalı sayılır, tepedeki tel ve dal sayılmaz)."""
    s = a[:, [(x + k) % a.shape[1] for k in range(-3, 4)]].any(1)[::-1]
    y = bos = 0
    for i, d in enumerate(s):
        bos = 0 if d else bos + 1
        if bos > 3:
            break
        y = i + 1 if d else y
    return min(y, 64)


def kesikler(a):
    top = yukseklik(a)
    w = np.max([np.roll(top, k) for k in range(-2, 3)], 0)
    q, sinir, cik = w.copy(), w.min() + 14, []
    while q.min() <= sinir:
        c = int(q.argmin())
        cik.append((c, int(w[c])))
        for k in range(-40, 41):
            q[(c + k) % len(q)] = 9999
    return sorted(cik)


def hucreler(a):
    """(başlangıç sütunu, yükseklik) çiftleri: iki yanı dik parça bütün kalır, gerisi 4 px'lik dilimdir."""
    h = yukseklik(a).astype(float)
    n = len(h)
    yumusak = np.mean([np.roll(h, k) for k in range(-24, 25)], 0)
    kenar = [0] + [x for x in range(1, n) if abs(h[x] - h[x - 1]) > 4] + [n]
    cik = []
    for x0, x1 in zip(kenar, kenar[1:]):
        if 6 <= x1 - x0 <= 140 and x0 > 0 and x1 < n:
            cik.append((x0, int(h[x0:x1].max())))
        else:
            cik += [(x, int(yumusak[x])) for x in range(x0, x1, 4)]
    return cik


def dizi(ad, ciftler):
    return f'{ad} = PackedInt32Array({", ".join(str(int(v)) for c in ciftler for v in c)})\n' if ciftler else ''


def karolar(a, kw=32, kh=16):
    """Dolu karoları kapsayan dörtgenler (x, y, en, boy): yatayda birleşik, aynı koşu alt alta uzar."""
    h, w = a.shape
    acik, cik = {}, []
    for y in range(0, h, kh):
        dolu = [a[y:y + kh, x:x + kw].any() for x in range(0, w, kw)] + [False]
        yeni, bas = {}, None
        for i, d in enumerate(dolu):
            if d and bas is None:
                bas = i
            elif not d and bas is not None:
                k = (bas * kw, min(i * kw, w))
                yeni[k] = acik.get(k, y)
                bas = None
        cik += [(k[0], y0, k[1] - k[0], y - y0) for k, y0 in acik.items() if k not in yeni]
        acik = yeni
    return cik + [(k[0], y0, k[1] - k[0], h - y0) for k, y0 in acik.items()]


def yaz(b):
    yol = os.path.join(KOK, 'data', 'ambience', b, 'ortam.tres')
    t = re.sub(r'(tiles|cuts_start|cuts_end|cells) = PackedInt32Array\([^)]*\)\n', '', open(yol, encoding='utf-8').read())
    doku = {k: v for v, k in re.findall(r'path="res://([^"]+)" id="(t_[^"]+)"', t)}

    def ek(m):
        yol_ = doku[m[2]]
        a = np.array(Image.open(os.path.join(KOK, yol_)).convert('RGBA'))[..., 3] > 0
        bas_ = m[0] + dizi('tiles', karolar(a))
        if '/bulut' in yol_ or '/sis' in yol_ or b == 'yeralti' and '/on_plan' not in yol_:  # kapalı mekân duvarın arkasında biter
            return bas_
        if float(m[3]) < UZAK_HIZ:
            return bas_ + dizi('cells', hucreler(a))
        tel = TELLI.get(b + '/' + os.path.basename(yol_)[:-4])
        if tel:
            bas, son = ([(x, dip(a, x)) for x in l] for l in tel)
        else:
            bas = son = kesikler(a)
        return bas_ + dizi('cuts_start', bas) + dizi('cuts_end', son)
    t = re.sub(r'(texture = ExtResource\("(\w+)"\)\nspeed = ([\d.]+)\n)', ek, t)
    open(yol, 'w', encoding='utf-8').write(t)
    print(b)


if __name__ == '__main__':
    for b_ in BOLGELER:
        yaz(b_)
