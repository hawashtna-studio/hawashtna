#!/usr/bin/env python3
"""قناع ضجيج مقاس، مش تحديد يدوي (أداة اختبار فقط).

الفكرة: رندرين لنفس السلوك من جلستين مختلفتين → أي بكسل اختلف بينهم (فوق حد صغير)
هو بكسل متحرك (مية/فوم/خط الشاطئ). البكسلات الثابتة (شاطئ، مبانٍ، سقاية، ظلال، واجهة)
بتفضل متطابقة بين الرندرين، فمبتتحسبش في القناع وبتفضل متقارنة.

الاستخدام: python3 tools/make_noise_mask.py A.png B.png OUT.png [--thr 8] [--dilate 5]
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

HUD_RECTS = [
    (0, 460, 1280, 576),
    (760, 0, 1280, 110),
    (0, 0, 320, 240),
]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    thr, dil = 8, 5
    if '--thr' in sys.argv:
        thr = int(sys.argv[sys.argv.index('--thr') + 1])
    if '--dilate' in sys.argv:
        dil = int(sys.argv[sys.argv.index('--dilate') + 1])
    a = np.asarray(Image.open(args[0]).convert('RGB')).astype(np.int16)
    b = np.asarray(Image.open(args[1]).convert('RGB')).astype(np.int16)
    d = np.abs(a - b).max(axis=2)
    m = (d > thr).astype(np.uint8) * 255
    if dil > 1:
        m = np.asarray(Image.fromarray(m, mode='L').filter(ImageFilter.MaxFilter(dil)))
    mask = m > 0
    for (x0, y0, x1, y1) in HUD_RECTS:
        mask[y0:y1, x0:x1] = False
    Image.fromarray((mask.astype(np.uint8) * 255), mode='L').save(args[2])
    print("القناع: %.2f%% من الصورة (%d من %d بكسل) — عتبة %d، توسيع %d" % (
        100.0 * mask.mean(), int(mask.sum()), mask.size, thr, dil))


main()
