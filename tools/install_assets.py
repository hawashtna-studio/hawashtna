#!/usr/bin/env python3
"""حواشتنا — خط تركيب الأصول بالاسم.

بياخد مجلد فيه PNGs مسمّاة (house.png, palm.png, ...) ويحط كل واحد مكان القديم
بنفس المقاس والـpivot والـfootprint، من غير ما يلمس أي كود.

المبدأ: الكود بيحدد لكل أصل عرضه في العالم (ww) وأنكوره (نقطة تلامس الأرض كنسبة
من الإطار) وخلاياه (footprint). فلو الصورة الجديدة دخلت في نفس إطار الصورة القديمة
بالظبط، كل الأرقام دي تفضل صح.

عشان كده السكربت بياخد محتوى الصورة الجديدة (حدود الألفا) ويحطه في نفس مكان
محتوى القديم: نفس الارتفاع (تكبير/تصغير موحّد)، وقاعدة المحتوى في نفس نقطة
قاعدة القديم، على كانفس بنفس مقاس إطار القديم.

الاستخدام:
    python3 tools/install_assets.py --src /path/to/new_pngs [--only palm,house]
                                    [--dry-run] [--no-import] [--project /tmp/b2]

بيطلع تقرير في tools/asset_install_report.md وجدول في الشاشة.
"""

import argparse
import json
import difflib
import os
import re
import shutil
import subprocess
import sys

from PIL import Image

ALPHA_MIN = 8  # أقل ألفا يتعتبر جزء من الرسم

# اختصارات/أسماء مورا مقابل أسماء الكود (اللي مش هتتحل بالتشابه)
ALIASES = {
    'rakooba': 'raakooba',
    'qashiaq': 'qashlaq',
    'qashlaq': 'qashlaq',
    'milk': 'e_egg',
    'egg': 'e_egg',
    'tree': 'acacia',
}


def norm(s):
    return re.sub(r'[^a-z0-9]', '', s.lower())


def parse_art(project):
    """يقرا بيانات الفن من data/art.json (Phase 2: الفن خرج من الكود).
    بيرجع name -> {'tex','ww','anchor','footprint'} بنفس الشكل القديم."""
    path = os.path.join(project, 'data', 'art.json')
    if not os.path.exists(path):
        raise SystemExit('data/art.json مش موجود — بيانات الفن بقت هناك مش في main.gd')
    with open(path, encoding='utf-8') as fh:
        doc = json.load(fh)
    assets = doc.get('assets', {})
    out = {}
    for name, e in assets.items():
        out[name] = {
            'tex': e['texture'],
            'ww': float(e['ww']),
            'anchor': (float(e['anchor'][0]), float(e['anchor'][1])),
            'footprint': (int(e['footprint'][0]), int(e['footprint'][1])),
        }
    return out


def art_index(project, art):
    """فهرس: اسم منطقي/اسم ملف -> مسار الملف."""
    idx = {}
    for name, d in art.items():
        idx[norm(name)] = d['tex']
    artdir = os.path.join(project, 'art')
    for root, _dirs, files in os.walk(artdir):
        for f in files:
            if not f.lower().endswith('.png'):
                continue
            rel = os.path.relpath(os.path.join(root, f), project)
            stem = os.path.splitext(f)[0]
            idx.setdefault(norm(stem), rel)
            for pre in ('se', 's'):
                if norm(stem).startswith(pre):
                    idx.setdefault(norm(stem)[len(pre):], rel)
    return idx


def resolve(stem, idx):
    """يرجع (rel_path, how) أو (None, reason)."""
    n = norm(stem)
    if n in ALIASES:
        n = norm(ALIASES[n])
    if n in idx:
        return idx[n], 'exact'
    if len(n) >= 5:   # أسماء قصيرة (bir, ox) مبنخمّنش فيها
        close = difflib.get_close_matches(n, list(idx.keys()), n=1, cutoff=0.82)
        if close:
            return idx[close[0]], 'fuzzy:%s' % close[0]
    return None, 'unmatched'


def bbox(im):
    a = im.getchannel('A')
    bb = a.point(lambda v: 255 if v >= ALPHA_MIN else 0).getbbox()
    return bb


def fit_new(old_im, new_im):
    """يحط محتوى الجديدة في إطار القديمة: نفس الارتفاع، قاعدة المحتوى في نفس المكان."""
    ob = bbox(old_im)
    nb = bbox(new_im)
    if ob is None:
        raise ValueError('الصورة القديمة كلها شفافة')
    if nb is None:
        raise ValueError('الصورة الجديدة كلها شفافة')
    ow, oh = old_im.size
    crop = new_im.crop(nb)                      # محتوى بس
    scale = (ob[3] - ob[1]) / float(nb[3] - nb[1])
    nw = max(1, int(round(crop.width * scale)))
    nh = max(1, int(round(crop.height * scale)))
    crop = crop.resize((nw, nh), Image.LANCZOS)
    # قاعدة القديم في النص أفقيًا
    old_cx = (ob[0] + ob[2]) / 2.0
    old_bottom = ob[3]
    px = int(round(old_cx - nw / 2.0))
    py = int(round(old_bottom - nh))
    canvas = Image.new('RGBA', (ow, oh), (0, 0, 0, 0))
    # paste بيتعامل مع الإحداثيات السالبة ويقصّ لوحده
    canvas.paste(crop, (px, py), crop)
    clipped = px < 0 or py < 0 or px + nw > ow or py + nh > oh
    return canvas, dict(scale=scale, old_bbox=ob, new_bbox=nb, px=px, py=py,
                        nw=nw, nh=nh, clipped=clipped)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--project', default='/tmp/b2')
    ap.add_argument('--src', required=True)
    ap.add_argument('--only', default='')
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--no-import', action='store_true')
    args = ap.parse_args()

    project = os.path.abspath(args.project)
    art = parse_art(project)
    idx = art_index(project, art)
    only = set(norm(x) for x in args.only.split(',') if x.strip())

    files = sorted(f for f in os.listdir(args.src) if f.lower().endswith('.png'))
    rows, ok, skipped, failed = [], 0, [], []

    for f in files:
        stem = os.path.splitext(f)[0]
        if only and norm(stem) not in only:
            continue
        rel, how = resolve(stem, idx)
        if rel is None:
            skipped.append((f, how))
            continue
        target = os.path.join(project, rel)
        if not os.path.exists(target):
            skipped.append((f, 'target missing: ' + rel))
            continue
        try:
            old_im = Image.open(target).convert('RGBA')
            new_im = Image.open(os.path.join(args.src, f)).convert('RGBA')
            out, info = fit_new(old_im, new_im)
        except Exception as e:                                   # noqa: BLE001
            failed.append((f, str(e)))
            continue
        if not args.dry_run:
            bak = os.path.join(project, 'art', '_old', os.path.basename(rel))
            if not os.path.exists(bak):
                os.makedirs(os.path.dirname(bak), exist_ok=True)
                shutil.copy2(target, bak)
            out.save(target)
        ok += 1
        rows.append((f, rel, how, info))

    print('%-22s %-32s %-10s %s' % ('new file', 'target', 'match', 'scale / place'))
    for f, rel, how, info in rows:
        flag = ' CLIPPED' if info['clipped'] else ''
        print('%-22s %-32s %-10s x%.3f  %+d,%+d%s' % (
            f, rel, how, info['scale'], info['px'], info['py'], flag))
    if skipped:
        print('\nSKIPPED (مفيش أصل بالاسم ده):')
        for f, why in skipped:
            print('  %-22s %s' % (f, why))
    if failed:
        print('\nFAILED:')
        for f, why in failed:
            print('  %-22s %s' % (f, why))

    rep = os.path.join(project, 'tools', 'asset_install_report.md')
    with open(rep, 'w', encoding='utf-8') as fh:
        fh.write('# تقرير تركيب الأصول\n\n')
        fh.write('المصدر: `%s`  ·  المشروع: `%s`  ·  dry-run: %s\n\n' % (args.src, project, args.dry_run))
        fh.write('| ملف جديد | الهدف | المطابقة | التكبير | الموضع | مقصوص |\n|---|---|---|---|---|---|\n')
        for f, rel, how, info in rows:
            fh.write('| %s | %s | %s | x%.3f | %+d,%+d | %s |\n' % (
                f, rel, how, info['scale'], info['px'], info['py'], 'نعم' if info['clipped'] else 'لا'))
        if skipped:
            fh.write('\n## متخطّى\n\n')
            for f, why in skipped:
                fh.write('- `%s` — %s\n' % (f, why))
        if failed:
            fh.write('\n## فشل\n\n')
            for f, why in failed:
                fh.write('- `%s` — %s\n' % (f, why))
    print('\nreport: %s  (ok=%d skipped=%d failed=%d)' % (rep, ok, len(skipped), len(failed)))

    if ok and not args.dry_run and not args.no_import:
        godot = '/downloads/godot/Godot_v4.3-stable_linux.x86_64'
        if os.path.exists(godot):
            print('importing...')
            subprocess.run([godot, '--headless', '--import', '--path', project],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            print('import done')
        else:
            print('!! Godot مش موجود — اعمل import يدوي قبل أي رندر')
    return 0 if not failed else 1


if __name__ == '__main__':
    sys.exit(main())
