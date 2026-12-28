#!/usr/bin/env python3
"""2. bölgenin (Hastane) çizimleri: eldekilerin kopyaları ve onlardan derlenen geçici parçalar.
Kullanım: python3 yeni/tools/art/hastane.py      (çıktı: yeni/assets/)
Kök dosyalar yalnız okunur. Geçici olanlar (revir, açık kapı, akü) görünüş aşamasında yeniden çizilecek."""
import os
import shutil

from PIL import Image, ImageDraw

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../..'))
C = os.path.join(KOK, 'yeni/assets')
H = os.path.join(KOK, 'assets/environment/hastane/ortam')
KOYU, KENAR = (32, 24, 22, 255), (52, 56, 58, 255)


def al(kaynak, yol):
    os.makedirs(os.path.dirname(os.path.join(C, yol)), exist_ok=True)
    shutil.copyfile(kaynak, os.path.join(C, yol))


def ac(ad):
    return Image.open(os.path.join(H, ad)).convert('RGBA')


def yaz(im, yol):
    im.save(os.path.join(C, yol), optimize=True)


# Arka plan katmanları (`Manzara.KATMANLAR` adlarıyla); olmayan katman `ortam` klasöründen gelir.
for a, b in [('uzak', 'uzak'), ('semt', 'orman_uzak'), ('hastane', 'orman_orta'), ('zemin', 'zemin'), ('zemin_ot', 'zemin_ot')]:
    al(f'{H}/{a}.png', f'ortam_hastane/{b}.png')
for a, b in [('kaynak_ilac_a', 'hst_ambulans'), ('kaynak_metal_a', 'hst_karyola'), ('nesne_kapi', 'hst_kapi'), ('sus_sedye', 'hst_sedye'),
             ('sus_bank', 'hst_bank'), ('sus_saksi', 'hst_saksi')]:
    al(f'{H}/{a}.png', f'dunya/{b}.png')
for a in ('idle', 'walk', 'attack', 'hit', 'death'):
    al(f'{KOK}/assets/zombies/spitter/spitter_{a}.png', f'karakter/spitter_{a}.png')
al(f'{KOK}/assets/effects/spit/spit.png', 'efekt/tukuruk.png')

# Açık kapı: kanat içeri açılmış, aralık karanlık.
k = ac('nesne_kapi.png')
d = ImageDraw.Draw(k)
d.rectangle((15, 12, 53, 102), fill=KOYU)
d.rectangle((15, 12, 21, 102), fill=(150, 160, 152, 255), outline=KENAR)
yaz(k, 'dunya/hst_kapi_acik.png')

# Revir: önü açık çadır, içinde iki yatak.
b = ac('kaynak_ilac_b.png').crop((192, 0, 288, 58))
r = Image.new('RGBA', (124, 58))
r.paste(b.crop((0, 0, 48, 58)), (0, 0))
r.paste(b.crop((48, 0, 96, 58)), (76, 0))
r.paste(b.crop((40, 0, 54, 58)).resize((28, 58), 0), (48, 0))
d = ImageDraw.Draw(r)
d.rectangle((16, 22, 108, 53), fill=KOYU)
for x in (18, 65):
    d.rectangle((x, 44, x + 41, 47), fill=(196, 198, 182, 255), outline=KENAR)
    d.rectangle((x + 1, 41, x + 9, 44), fill=(222, 222, 208, 255))
    for y in (x + 2, x + 39):
        d.line((y, 48, y, 55), fill=(120, 128, 126, 255))
yaz(r, 'yapi/revir.png')

# Akü: fıçı arabasının boşu üstünde.
a = Image.open(os.path.join(C, 'dunya/fici_araba.png')).convert('RGBA')
for i in (0, 48):
    for y in range(0, 25):
        for x in range(i + 19, i + 38):
            a.putpixel((x, y), (0, 0, 0, 0))
d = ImageDraw.Draw(a)
for i in (0, 48):
    d.rectangle((i + 21, 15, i + 36, 24), fill=(46, 50, 56, 255), outline=(24, 22, 24, 255))
    d.line((i + 22, 18, i + 35, 18), fill=(96, 110, 116, 255))
    d.rectangle((i + 23, 13, i + 25, 14), fill=(190, 78, 48, 255))
    d.rectangle((i + 32, 13, i + 34, 14), fill=(150, 156, 150, 255))
yaz(a, 'dunya/aku_araba.png')
