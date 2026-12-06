#!/usr/bin/env python3
"""يتأكد إن data/art.json مطابق ١٠٠٪ لجدول ART القديم اللي كان في scripts/main.gd.
exit 0 = مطابق تمامًا."""
import argparse
import json
import os
import re
import subprocess
import sys

PAT = re.compile(
    r'"([a-z0-9_]+)":\s*\[\s*"([^"]+)"\s*,\s*([0-9.]+)\s*,\s*'
    r'Vector2\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*\)\s*,\s*'
    r'Vector2i\(\s*(\d+)\s*,\s*(\d+)\s*\)\s*\]')


def old_table(project, ref):
    src = subprocess.run(['git', '-C', project, 'show', ref + ':scripts/main.gd'],
                         capture_output=True, text=True, check=True).stdout
    m = re.search(r'const ART := \{(.*?)\n\}\n', src, re.S)
    if not m:
        raise SystemExit('مش لاقي جدول ART في ' + ref)
    out = {}
    for mm in PAT.finditer(m.group(1)):
        name, tex, ww, ax, ay, fx, fz = mm.groups()
        out[name] = {'texture': tex, 'ww': float(ww),
                     'anchor': [float(ax), float(ay)],
                     'footprint': [int(fx), int(fz)]}
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--ref', default='f49a2a7')
    ap.add_argument('--project', default='/tmp/b2')
    a = ap.parse_args()
    project = os.path.abspath(a.project)
    old = old_table(project, a.ref)
    new = json.load(open(os.path.join(project, 'data', 'art.json'), encoding='utf-8'))['assets']
    bad = []
    for k in sorted(set(old) | set(new)):
        if k not in new:
            bad.append('%s: ناقص في JSON' % k); continue
        if k not in old:
            bad.append('%s: زيادة في JSON' % k); continue
        o, n = old[k], new[k]
        if o['texture'] != n['texture']:
            bad.append('%s: texture %s -> %s' % (k, o['texture'], n['texture']))
        if abs(o['ww'] - float(n['ww'])) > 1e-9:
            bad.append('%s: ww %s -> %s' % (k, o['ww'], n['ww']))
        for i, ax in enumerate(('x', 'y')):
            if abs(o['anchor'][i] - float(n['anchor'][i])) > 1e-9:
                bad.append('%s: anchor.%s %s -> %s' % (k, ax, o['anchor'][i], n['anchor'][i]))
        for i, ax in enumerate(('x', 'z')):
            if o['footprint'][i] != int(n['footprint'][i]):
                bad.append('%s: footprint.%s %s -> %s' % (k, ax, o['footprint'][i], n['footprint'][i]))
    print('قديم: %d مدخل   جديد: %d مدخل   فروق: %d' % (len(old), len(new), len(bad)))
    for b in bad[:20]:
        print('  DIFF', b)
    if bad:
        print('RESULT: FAIL'); return 1
    print('RESULT: PASS — البيانات مطابقة ١٠٠٪ (صورة، عرض، أنكور، footprint)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
