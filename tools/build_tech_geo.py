"""Draft the geography tables of technology_spread.nut from a campaign map. Reads descr_regions.txt and
map_regions.tga, writes nothing.
usage: python build_tech_geo.py <folder with descr_regions.txt and map_regions.tga> > geo.txt
Prints ADJ (which regions touch), COAST (regions that touch the sea) and RTILE (each region's settlement tile,
x from the left, y from the bottom, as the game counts). Needs Pillow."""
import sys, os, re
from PIL import Image
D = sys.argv[1]
rows = [l.strip() for l in open(os.path.join(D, 'descr_regions.txt'), encoding='latin-1') if l.strip() and not l.strip().startswith(';')]
col = {}
i = 0
while i < len(rows):
    # a region block: name, settlement, creator, rebels, "R G B", resources, triumph, farm level, [religions]
    m = re.fullmatch(r'(\d+)\s+(\d+)\s+(\d+)', rows[i + 4]) if i + 4 < len(rows) else None
    if not m: i += 1; continue
    col[tuple(int(x) for x in m.groups())] = rows[i]; i += 5
im = Image.open(os.path.join(D, 'map_regions.tga')).convert('RGB'); w, h = im.size; px = im.load()
adj = {n: set() for n in col.values()}; coast = set(); tile = {}
def reg(x, y):
    return col.get(px[x, y]) if 0 <= x < w and 0 <= y < h else None
for y in range(h):
    for x in range(w):
        c = px[x, y]
        if c == (0, 0, 0):                      # a settlement: it belongs to the region around it
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = reg(x + dx, y + dy)
                if n: tile[n] = (x, h - 1 - y); break
            continue
        a = col.get(c)
        if not a: continue
        for dx, dy in ((1, 0), (0, 1)):
            if not (x + dx < w and y + dy < h): continue
            c2 = px[x + dx, y + dy]; b = col.get(c2)
            if b and b != a: adj[a].add(b); adj[b].add(a)
            elif not b and c2 not in ((0, 0, 0), (255, 255, 255)): coast.add(a)
for (x, y) in [(x, y) for y in range(h) for x in range(w) if px[x, y] not in col and px[x, y] not in ((0, 0, 0), (255, 255, 255))]:
    for dx, dy in ((1, 0), (0, 1)):
        n = reg(x + dx, y + dy)
        if n: coast.add(n)
q = lambda n: '["%s"]' % n
print('// map %d x %d tiles, %d regions' % (w, h, len(col)))
print('local ADJ = {')
for n in sorted(adj): print('    %s = [%s],' % (q(n), ', '.join('"%s"' % b for b in sorted(adj[n]))))
print('}\nlocal COAST = { %s }' % ', '.join('%s = true' % q(n) for n in sorted(coast)))
print('local RTILE = {')
for n in sorted(tile): print('    %s = [%d, %d],' % (q(n), tile[n][0], tile[n][1]))
print('}')
