#!/usr/bin/env python3
"""مقارنة لقطة بلقطة مرجعية — مقارنة إحصائية.

المشهد فيه عناصر متحركة (مشّاؤون، دخان، مياه متحركة)، فالرندر مش حتمي بكسل-بكسل:
رندرين لنفس البيلد بيختلفوا في ~٢٪ من البكسلات (خط الأساس المقاس: mean 0.71).
عشان كده المقارنة هنا إحصائية: بتقيس متوسط الفرق ونسبة البكسلات اللي فرقها كبير،
وبتقارنها بخط الأساس. الضمانة الدقيقة للتطابق هي مقارنة جدول البيانات نفسه
(tools/verify_art_json.py) — دي ضمانة تانية مستقلة.

الاستخدام:
    python3 tools/compare_shots.py REF NEW [--mean 2.0] [--big 0.025]
    exit 0 = مطابق، 1 = فيه فرق
"""
import sys
import numpy as np
from PIL import Image

BIG_PIXEL = 24          # فرق كبير في قناة واحدة
DEFAULT_MEAN = 2.0      # خط الأساس 0.71، فـ2.0 هامش آمن
DEFAULT_BIG = 0.025     # خط الأساس 0.97٪، فـ2.5٪ هامش آمن


def compare(ref_path, new_path, mean_max=DEFAULT_MEAN, big_max=DEFAULT_BIG, verbose=True, mask_path=None):
    a = np.asarray(Image.open(ref_path).convert('RGB')).astype(np.int16)
    b = np.asarray(Image.open(new_path).convert('RGB')).astype(np.int16)
    if a.shape != b.shape:
        print("FAIL size %s vs %s" % (a.shape, b.shape))
        return False
    d = np.abs(a - b).max(axis=2)
    if mask_path:
        from PIL import Image as _I
        mask = np.asarray(_I.open(mask_path).convert('L')) > 0
        keep = ~mask
        dd = d[keep]
        cov = float(mask.mean())
        mean = float(dd.mean())
        big = float((dd > BIG_PIXEL).mean())
        ok = mean <= mean_max and big <= big_max
        if verbose:
            print("%s %-18s mean=%.3f (حد %.2f)  big=%.3f%% (حد %.1f%%)  [مستبعد %.1f%% من البكسلات]" % (
                "PASS" if ok else "FAIL", new_path.split('/')[-1], mean, mean_max, big * 100, big_max * 100, cov * 100))
        return ok
    mean = float(d.mean())
    big = float((d > BIG_PIXEL).mean())
    ok = mean <= mean_max and big <= big_max
    if verbose:
        print("%s %-18s mean=%.3f (حد %.2f)  big=%.3f%% (حد %.1f%%)" % (
            "PASS" if ok else "FAIL", new_path.split('/')[-1], mean, mean_max, big * 100, big_max * 100))
    return ok


if __name__ == "__main__":
    args = []
    mean_max = DEFAULT_MEAN
    big_max = DEFAULT_BIG
    mask_path = None
    i = 1
    while i < len(sys.argv):
        a = sys.argv[i]
        if a == '--mean':
            mean_max = float(sys.argv[i + 1]); i += 2; continue
        if a == '--big':
            big_max = float(sys.argv[i + 1]); i += 2; continue
        if a == '--mask':
            mask_path = sys.argv[i + 1]; i += 2; continue
        args.append(a); i += 1
    if len(args) < 2:
        print("usage: compare_shots.py REF NEW [--mean M] [--big R]")
        sys.exit(2)
    sys.exit(0 if compare(args[0], args[1], mean_max, big_max, mask_path=mask_path) else 1)
