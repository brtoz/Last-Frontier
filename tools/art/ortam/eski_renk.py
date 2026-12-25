#!/usr/bin/env python3
"""Engel çizimlerinin mor taşı ve mavi sacı dünyanın ailesine (ortam_cizim.AILE) çevrilir. Biçim değişmez; yeniden
çalıştırmak bir şey değiştirmez. Kullanım: python3 tools/art/ortam/eski_renk.py"""
import os

import numpy as np
from PIL import Image

from ortam_cizim import AILE, rgb

S_, M, P, GO = (AILE[k] for k in ('tas', 'metal', 'pas', 'golge'))
ESLE = {'6a5f72': S_[2], '433a52': S_[1], '9a8f95': S_[3], '2b2438': S_[0], '1a1626': GO[0], '0d0b14': rgb('#0f0b0a'),
        '7f93a0': M[3], '3b4650': M[1], 'b9c6cf': M[5], '2f4f7a': P[1], '4f86b8': P[3]}
DOSYA = ('locked_door/locked_door', 'checkpoint_gate/checkpoint_gate', 'barricade/barricade')
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'environment')

if __name__ == '__main__':
    for d in DOSYA:
        yol = os.path.join(KOK, d + '.png')
        a = np.array(Image.open(yol).convert('RGBA'))
        s = a.copy()
        for k, v in ESLE.items():
            s[(a[..., :3] == rgb(k)).all(-1) & (a[..., 3] > 0), :3] = v
        if (s != a).any():
            Image.fromarray(s, 'RGBA').save(yol, optimize=True)
        print(d)
