#!/usr/bin/env python3
"""فاحص الـsprites. يكشف: قص مقطوع (زي الحظيرة)، خلفية مستطيلة، هالات بيضاء/سودا، حجم زايد.
الاستخدام:  python tools/check_sprites.py art/ [--pattern "s_*.png"] [--max-size 720]
exit code 1 لو في FAIL."""
import sys, glob, os, argparse
from PIL import Image

def edge_opaque(a, thr=200):
    h, w = a.shape[:2]
    return {"top": (a[0, :, 3] > thr).mean(), "bottom": (a[h-1, :, 3] > thr).mean(),
            "left": (a[:, 0, 3] > thr).mean(), "right": (a[:, w-1, 3] > thr).mean()}

def hard_cuts(a, jump=0.35, thr=200):
    """صف/عمود فيه قفزة مفاجئة في عدد البكسلات المعتمة = قص بخط مستقيم."""
    h, w = a.shape[:2]
    op = a[:, :, 3] > thr
    rows = op.sum(axis=1) / w
    cols = op.sum(axis=0) / h
    out = []
    for i in range(1, h):
        if abs(rows[i] - rows[i-1]) > jump:
            out.append(("horizontal", i))
    for i in range(1, w):
        if abs(cols[i] - cols[i-1]) > jump:
            out.append(("vertical", i))
    return out

def fringe(a):
    alpha = a[:, :, 3]
    m = (alpha > 0) & (alpha < 255)
    n = int(m.sum())
    if n < 50:
        return 0.0, 0.0
    lum = (0.299 * a[:, :, 0] + 0.587 * a[:, :, 1] + 0.114 * a[:, :, 2]) / 255.0
    return float(((lum > 0.88) & m).sum()) / n, float(((lum < 0.10) & m).sum()) / n

def check(path, max_size):
    import numpy as np
    im = Image.open(path)
    fails, warns = [], []
    if im.mode != "RGBA":
        return [f"مافيهوش قناة شفافية (mode={im.mode})"], []
    a = np.array(im)
    h, w = a.shape[:2]
    if max(w, h) > max_size:
        warns.append(f"كبير: {w}x{h} (الحد {max_size})")
    e = edge_opaque(a)
    clipped = [k for k, v in e.items() if v > 0.02]
    if clipped:
        fails.append("مقطوع من الحواف: " + ", ".join(clipped))
    if all(e[k] > 0.9 for k in e):
        fails.append("خلفية مستطيلة معتمة (مفيش شفافية حوالين الجسم)")
    cuts = hard_cuts(a)
    if cuts and not clipped:
        fails.append("قص بخط مستقيم عند " + ", ".join(f"{d}@{i}" for d, i in cuts[:3]))
    elif cuts:
        warns.append("قفزة حادة في الشكل عند " + ", ".join(f"{d}@{i}" for d, i in cuts[:2]))
    white, dark = fringe(a)
    if white > 0.15:
        fails.append(f"هالة بيضاء على الحواف ({white:.0%})")
    if dark > 0.25:
        warns.append(f"حافة غامقة ({dark:.0%})")
    ys, xs = np.where(a[:, :, 3] > 16)
    if len(xs):
        pad = min(xs.min(), ys.min(), w - 1 - xs.max(), h - 1 - ys.max())
        if pad < 2 and not clipped:
            warns.append("بدون padding (أقل من 2px حوالين الجسم)")
    return fails, warns

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--pattern", default="s_*.png")
    ap.add_argument("--max-size", type=int, default=720)
    args = ap.parse_args()
    files = sorted(glob.glob(os.path.join(args.folder, args.pattern)))
    if not files:
        print("مفيش ملفات مطابقة"); return 0
    bad = 0
    for f in files:
        fails, warns = check(f, args.max_size)
        tag = "FAIL" if fails else ("WARN" if warns else "OK  ")
        print(f"[{tag}] {os.path.basename(f)}")
        for m in fails: print("     ✗", m)
        for m in warns: print("     !", m)
        bad += bool(fails)
    print(f"\n{len(files)} ملف، {bad} فيهم FAIL")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main())
