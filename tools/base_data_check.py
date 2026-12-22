"""List names in the panel data blocks that the base Medieval II game does not have.
usage: py base_data_check.py <game folder> [files...]   (regions, factions, units, religions)"""
import sys, re, os, glob
G = sys.argv[1]; files = sys.argv[2:] or sorted(glob.glob(os.path.join(os.path.dirname(__file__), '..', 'script', 'dlva', 'panels', '*.nut')))
def rd(p): return open(os.path.join(G, p), encoding='latin-1').read()
lines = [l.strip() for l in rd('data/world/maps/base/descr_regions.txt').splitlines() if l.strip() and not l.strip().startswith(';')]
regions = set(lines[0::9]); towns = set(lines[1::9])
factions = set(re.findall(r'^faction\s+(\w+)', rd('data/descr_sm_factions.txt'), re.M))
units = set(m.strip() for m in re.findall(r'^type\s+(.+)$', rd('data/export_descr_unit.txt'), re.M))
for f in files:
    s = open(f, encoding='utf-8').read(); bad = {}
    for m in re.finditer(r'"([^"\n]{2,60})"', s):
        v = m.group(1); ln = s.count('\n', 0, m.start()) + 1
        if re.fullmatch(r'[A-Za-z0-9_\-]+_(Province|Region)', v) and v not in regions: bad.setdefault('region', {}).setdefault(v, ln)
    print('== %s: %s' % (os.path.basename(f), {k: len(v) for k, v in bad.items()} or 'regions ok'))
    for k, d in bad.items(): print('  ', k, ', '.join('%s:%d' % (n, l) for n, l in sorted(d.items(), key=lambda x: x[1])))
if '-v' in sys.argv: print(sorted(regions)); print(sorted(factions))
