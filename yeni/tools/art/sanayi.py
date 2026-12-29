#!/usr/bin/env python3
"""4. bölgenin (Sanayi) çizimleri: kökteki sanayi çizimlerinden kesilir, ağız ve kapaklar burada çizilir.
Kullanım (depo kökünden): python3 yeni/tools/art/sanayi.py"""
import os
import random
from PIL import Image, ImageDraw

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
ESKI = os.path.join(KOK, 'assets/environment')
YENI = os.path.join(KOK, 'yeni/assets')
KOYU, GOLGE, PAS, PAS2, SAC, SAC2, ISIK = '#17110f', '#2b211d', '#7a3f26', '#a65a33', '#6f6a63', '#8f8a80', '#f5b75a'


def ac(yol):
    return Image.open(os.path.join(ESKI, yol + '.png')).convert('RGBA')


def yeni_ac(yol):
    return Image.open(os.path.join(YENI, yol + '.png')).convert('RGBA')


def yaz(im, yol):
    os.makedirs(os.path.dirname(os.path.join(YENI, yol)), exist_ok=True)
    im.save(os.path.join(YENI, yol))


def bos(w, h):
    return Image.new('RGBA', (w, h), (0, 0, 0, 0))


def yan(kareler):
    im = bos(sum(k.width for k in kareler), kareler[0].height)
    x = 0
    for k in kareler:
        im.paste(k, (x, 0))
        x += k.width
    return im


def soldur(im, pay):
    """Renkleri kendi grisine çeker: parlak turuncu insana ve ateşe kalsın."""
    p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a:
                gri = r * 0.35 + g * 0.5 + b * 0.15
                p[x, y] = tuple(int(c + (gri - c) * pay) for c in (r, g, b)) + (a,)
    return im


def fabrika_binasi():
    """Selim'in fabrikası: arka plan katmanından kesilen tuğla bina."""
    return ac('sanayi/ortam/fabrika').crop((464, 10, 718, 210))


def orta_katman():
    """Fabrika katmanı, binasız ve silosuz: Selim'in fabrikası ve yuvanın siloları tektir, arkada ikincisi görünmez."""
    im = ac('sanayi/ortam/fabrika')
    dip = im.crop((250, 0, 330, im.height))                 # yalnız çalı ve toprak olan sütunlar
    for x0, x1 in ((60, 250), (440, 840)):
        im.paste(bos(x1 - x0, im.height), (x0, 0))
        for x in range(x0, x1, 80):
            im.paste(dip.crop((0, 0, min(80, x1 - x), im.height)), (x, 0))
    return soldur(im, 0.45)


def on_katman():
    """Ön plan otları: tümsek ve dişliler, evi örtmesin diye düz ot sütunlarıyla değişir."""
    im = ac('sanayi/ortam/on_plan')
    for x, w, kaynak in ((80, 180, 300), (580, 130, 350)):
        im.paste(im.crop((kaynak, 0, kaynak + w, im.height)), (x, 0))
    return im


def kapi(durum):
    """Fabrikanın demir kapısı: 0 kapalı, 1 açık."""
    im = fabrika_binasi()
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = 96, 154, 134, 199
    if durum == 0:
        d.rectangle((x0, y0, x1, y1), fill=SAC)
        for y in range(y0 + 5, y1, 11):
            d.line((x0, y, x1, y), fill=GOLGE)
        d.line(((x0 + x1) // 2, y0, (x0 + x1) // 2, y1), fill=GOLGE)
        d.rectangle((x0, y0, x1, y1), outline=KOYU)
        d.rectangle((x0 + 5, y0 + 13, x0 + 14, y0 + 17), fill=KOYU)
        d.point([(x0 + 9, y0 + 34), (x1 - 6, y0 + 8), (x1 - 9, y0 + 28)], fill=PAS2)
    else:
        d.rectangle((x0, y0, x1, y1), fill='#3a261a')
        d.rectangle((x0 + 8, y0 + 8, x1 - 8, y1), fill='#c4813c')
        d.rectangle((x0 + 13, y0 + 14, x1 - 13, y1), fill='#f0b45c')
        d.rectangle((x0 - 8, y0, x0 - 1, y1), fill=SAC)
    return im


def kapi_isik():
    im = bos(254, 200)
    d = ImageDraw.Draw(im)
    d.rectangle((101, 167, 110, 171), fill=ISIK)            # sürgülü göz
    for x in (58, 178, 206):                                # yanan pencereler
        d.rectangle((x, 141, x + 5, 147), fill='#d98f3d')
        d.rectangle((x + 7, 141, x + 11, 147), fill=ISIK)
    return im


def silolar():
    return ac('sanayi/ortam/fabrika').crop((76, 50, 248, 212))


def yuva(kare, acik=False):
    """Siloların altındaki kuyu; patlayınca ardındaki amblemli kapı kalır. Ağız öbür bölgelerin yuvasındaki yerdedir."""
    im = bos(250, 150)
    s = silolar().crop((0, 12, 172, 162))
    im.alpha_composite(s, (26, 0))
    k = yeni_ac('dunya/knt_yuva_acik' if acik else 'dunya/knt_yuva')
    k = k.crop((250 * kare, 0, 250 * kare + 250, 150)) if not acik else k
    im.alpha_composite(k)
    return im


def ufuk():
    """Tünelin ağzındaki aralık: soğuk beyaz ışık."""
    im = bos(150, 92)
    d = ImageDraw.Draw(im)
    d.polygon([(0, 92), (6, 40), (26, 14), (60, 4), (98, 4), (126, 18), (144, 44), (150, 92)], fill='#241d1b')
    d.rectangle((56, 12, 98, 92), fill='#3b3633')
    d.rectangle((71, 15, 83, 92), fill='#c9dde4')
    d.rectangle((75, 15, 80, 92), fill='#ffffff')
    for x in (50, 102):
        d.rectangle((x, 18, x + 1, 19), fill='#8fe08a')
    p = im.load()
    for y in range(64, 92):                                 # dibi sise karışır
        for x in range(150):
            r, g, b, a = p[x, y]
            p[x, y] = (r, g, b, a * (92 - y) // 28)
    return im


def agiz(kalin):
    """Topraktan çıkan boru dirseği; ağzı yerleşime bakar."""
    w, r = (64, 17) if kalin else (48, 12)
    im = bos(w, 48)
    d = ImageDraw.Draw(im)
    z = random.Random(3 if kalin else 5)
    ust = 47 - 2 * r - 4
    d.rectangle((8, ust, w - r - 4, ust + 2 * r), fill=SAC)
    d.rectangle((8, ust, w - r - 4, ust + 3), fill=SAC2)
    d.rectangle((8, ust + 2 * r - 5, w - r - 4, ust + 2 * r), fill=GOLGE)
    for i in range(26 if kalin else 14):                    # pas lekeleri
        x, y = z.randint(9, w - r - 8), z.randint(ust + 2, ust + 2 * r - 3)
        d.rectangle((x, y, x + z.randint(1, 3), y + z.randint(0, 2)), fill=z.choice([PAS, PAS2]))
    d.rectangle((14, ust - 2, 18, ust + 2 * r + 2), fill=PAS)
    cx, cy = w - r - 4, ust + r
    d.ellipse((cx - r * 0.75, cy - r - 2, cx + r * 0.75, cy + r + 2), fill=PAS)
    d.ellipse((cx - r * 0.75 + 3, cy - r + 1, cx + r * 0.75 - 3, cy + r - 1), fill=KOYU)
    for i in range(16):                                     # dibindeki toprak ve taş
        x = z.randint(0, w - 6)
        d.ellipse((x, 43 - z.randint(0, 3), x + z.randint(4, 9), 49), fill=z.choice(['#3d2b21', '#4a3328', '#57504a']))
    return im


def goz(kalin):
    w, r = (64, 17) if kalin else (48, 12)
    im = bos(w, 48)
    d = ImageDraw.Draw(im)
    x, y = w - r - 7, 47 - r - 5
    d.rectangle((x, y, x + 1, y), fill='#ffcf6a')
    d.rectangle((x + 5, y, x + 6, y), fill='#ffcf6a')
    return im


def kapak(kalin, durum):
    """0 sağlam, 1 cıvatası düşmüş, 2 menteşesinden sarkan."""
    w, r = (64, 17) if kalin else (48, 12)
    im = bos(w, 48)
    d = ImageDraw.Draw(im)
    cx, cy = w - r - 4, 47 - r - 4
    en = r * 0.75 + 1
    if durum < 2:
        x = 2 if durum else 0
        d.ellipse((cx - en + x, cy - r - 3, cx + en + x, cy + r + 3), fill='#4a4644', outline=KOYU)
        d.ellipse((cx - en + x + 3, cy - r, cx + en + x - 3, cy + r), outline=SAC)
        d.line((cx - en + x + 3, cy, cx + en + x - 3, cy), fill=SAC)
        yer = [(cx - 2, cy - r + 1), (cx - 2, cy + r - 2), (cx - en + 2 + x, cy + 4), (cx + en - 4 + x, cy - 5)]
        for p in yer[:3 if durum else 4]:
            d.rectangle((p[0], p[1], p[0] + 2, p[1] + 1), fill='#c9c3b5')
        if durum:
            d.line((cx - en, cy - r + 2, cx - en, cy + r - 2), fill=KOYU)
    else:
        d.polygon([(cx + 2, cy + r - 6), (cx + r, cy + r + 3), (cx + r - 2, 47), (cx - 6, 47)], fill='#4a4644', outline=KOYU)
        d.line((cx, cy + r - 4, cx + r - 5, 45), fill=SAC)
    return im


def komsu(anim):
    """Selim'in silahlısı: bizimkinin bedeni; mavi yerine toprak rengi kaban."""
    im = yeni_ac('karakter/soldier_' + anim)
    p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a and b > r + 6:
                k = (r * 0.3 + g * 0.45 + b * 0.25) / 100
                p[x, y] = (min(255, int(118 * k)), min(255, int(84 * k)), min(255, int(52 * k)), a)
    return im


def main():
    for anim in ('idle', 'walk', 'attack', 'injured', 'el'):
        yaz(komsu(anim), 'karakter/komsu_%s.png' % anim)
    yaz(soldur(ac('sanayi/ortam/uzak'), 0.2), 'ortam_sanayi/uzak.png')
    yaz(soldur(ac('sanayi/ortam/bacalar'), 0.4), 'ortam_sanayi/orman_uzak.png')
    yaz(orta_katman(), 'ortam_sanayi/orman_orta.png')
    yaz(soldur(ac('sanayi/ortam/borular'), 0.4), 'ortam_sanayi/orman_yakin.png')
    yaz(soldur(on_katman(), 0.25), 'ortam_sanayi/on_plan.png')
    for ad in ('zemin', 'zemin_ot'):
        yaz(soldur(ac('sanayi/ortam/' + ad), 0.25), 'ortam_sanayi/%s.png' % ad)
    yaz(soldur(ac('sanayi/ortam/gecis'), 0.45), 'dunya/sny_gecis.png')
    yaz(soldur(ac('sanayi/ortam/kaynak_yakit_b'), 0.3), 'dunya/sny_fici.png')
    yaz(soldur(ac('sanayi/ortam/kaynak_metal_a'), 0.4), 'dunya/sny_forklift.png')
    for ad in ('vagon', 'lastik', 'kuru_ot'):
        yaz(soldur(ac('sanayi/ortam/sus_' + ad), 0.3), 'dunya/sny_%s.png' % ad)
    yaz(kapi(0), 'dunya/sny_kapi.png')
    yaz(kapi(1), 'dunya/sny_kapi_acik.png')
    yaz(kapi_isik(), 'dunya/sny_kapi_isik.png')
    yaz(yan([yuva(0), yuva(1)]), 'dunya/sny_yuva.png')
    yaz(yuva(0, True), 'dunya/sny_yuva_acik.png')
    yaz(yeni_ac('dunya/knt_yuva_goz'), 'dunya/sny_yuva_goz.png')
    yaz(yeni_ac('dunya/knt_yuva_uyan'), 'dunya/sny_yuva_uyan.png')
    yaz(ufuk(), 'dunya/sny_ufuk.png')
    for ad, k in (('kalin', True), ('ince', False)):
        yaz(agiz(k), 'dunya/sny_boru_%s.png' % ad)
        yaz(goz(k), 'dunya/sny_boru_%s_goz.png' % ad)
        yaz(yan([kapak(k, i) for i in range(3)]), 'yapi/kapak_%s.png' % ad)


if __name__ == '__main__':
    main()
