#!/usr/bin/env python3
"""Put trade resources on a generated campaign map, on ground that suits them.

By KingSav3ge (T!DEMARCH Studios). MIT licence. For Medieval II / M2EX and Rome / REX.
Needs Python 3.8+, numpy and Pillow. One file, so a map generator can carry it along.

As the last step of a map generator, on the files it has written:

    python resource_scatter.py <mod>/data/world/maps/campaign/<campaign> --game m2ex --seed 7

It reads map_regions.tga, map_ground_types.tga and, when they are there, map_features.tga and
map_climates.tga (from the campaign's folder, else maps/base), and writes the ``resource`` lines of
descr_strat.txt. Lines already there are replaced; everything else in the file stays as it is.

From Python, before anything is written:

    import resource_scatter as rs
    found = rs.scatter(ground, regions, rs.RULES["m2ex"], features=features, seed=7)
    text = rs.put_in_strat(text, found)

``ground``, ``regions`` and ``features`` are (height, width, 3) uint8 pictures with the top row first, in the sizes
the game uses: regions and features one pixel a tile, ground and climates 2 x tiles + 1.

The same area at another scale
------------------------------
Every choice is drawn from the seed and a place's position as a share of the map's width and height, not from tile
numbers. The same area made at 1 km and at 4 km a tile, with the same seed and the same ``count``, therefore gets mostly
the same resources in the same places. They differ only where the ground, coast or regions differ between the two.
The default count follows the number of regions, so give ``count`` when the scales have different regions.
"""
import argparse
import hashlib
import json
import math
import re
import sys
import warnings
from collections import Counter, namedtuple
from pathlib import Path

import numpy as np

Resource = namedtuple("Resource", "type x y")          # x, y as in descr_strat.txt: y counts from the bottom

# As the engine reads map_ground_types.tga, the same in both games.
GROUND = {
    "fertility_low": (0, 128, 128), "fertility_medium": (96, 160, 64), "fertility_high": (101, 124, 0),
    "wilderness": (0, 0, 0), "hills": (128, 128, 64), "mountains_low": (98, 65, 65), "mountains_high": (196, 128, 128),
    "forest_sparse": (0, 128, 0), "forest_dense": (0, 64, 0), "swamp": (0, 255, 128), "beach": (255, 255, 255),
}
WATER = [(196, 0, 0), (128, 0, 0), (64, 0, 0), (0, 0, 64)]
# Ground a merchant can reach and the engine lets a resource stand on in every build.
STANDABLE = ("fertility_low", "fertility_medium", "fertility_high", "wilderness", "hills", "forest_sparse", "swamp", "beach")
# Only for a rule that names them. Rome's own map has ore there: it doesn't look at the ground when a campaign loads, and
# has no merchants who must reach it. Medieval II's has none.
MOUNTAINS = ("mountains_low", "mountains_high")
TOWN, PORT = (0, 0, 0), (255, 255, 255)                 # marker pixels in map_regions.tga

FARM = ["fertility_medium", "fertility_high"]
GRAZE = ["fertility_low", "fertility_medium"]
ORE = ["hills", "wilderness"]
R_ORE = ORE + list(MOUNTAINS)
# Rome's own climate names; its Mediterranean is called test_climate. The usual names are there for mods that use them.
R_MED = ["test_climate", "mediterranean"]
R_COLD = ["temperate_forest_deep", "sub_arctic", "coniferous"]
# type: weight, ground, and optionally coast (only beside the sea) and climates (parts of names in descr_climates.txt;
# not looked at when the map or the mod has no climates).
RULES = {
    "m2ex": {
        "gold": {"weight": 2, "ground": ["hills"]},
        "silver": {"weight": 2, "ground": ["hills"]},
        "iron": {"weight": 5, "ground": ORE},
        "tin": {"weight": 2, "ground": ORE},
        "coal": {"weight": 3, "ground": ORE, "climates": ["temperate", "highland", "alpine"]},
        "marble": {"weight": 2, "ground": ["hills"], "climates": ["mediterranean", "highland", "alpine", "arid"]},
        "sulfur": {"weight": 2, "ground": ORE},
        "timber": {"weight": 5, "ground": ["forest_sparse"]},
        "furs": {"weight": 3, "ground": ["forest_sparse"], "climates": ["coniferous", "alpine", "steppe"]},
        "grain": {"weight": 3, "ground": FARM},
        "wine": {"weight": 3, "ground": FARM, "climates": ["mediterranean", "deciduous"]},
        "wool": {"weight": 3, "ground": GRAZE, "climates": ["temperate", "highland", "alpine", "mediterranean", "steppe"]},
        "textiles": {"weight": 2, "ground": GRAZE},
        "dyes": {"weight": 3, "ground": GRAZE},
        "cotton": {"weight": 3, "ground": GRAZE + ["fertility_high"], "climates": ["arid", "desert", "tropical"]},
        "sugar": {"weight": 2, "ground": FARM, "climates": ["tropical", "arid"]},
        "spices": {"weight": 2, "ground": FARM + ["fertility_low"], "climates": ["tropical", "desert"]},
        "silk": {"weight": 1, "ground": FARM, "climates": ["arid", "steppe", "tropical"]},
        "ivory": {"weight": 2, "ground": ["wilderness", "forest_sparse"], "climates": ["tropical", "desert"]},
        "amber": {"weight": 1, "ground": list(STANDABLE), "coast": True, "climates": ["coniferous"]},
        "fish": {"weight": 3, "ground": list(STANDABLE), "coast": True},
    },
    "rex": {
        "gold": {"weight": 2, "ground": ["hills", *MOUNTAINS]},
        "silver": {"weight": 2, "ground": ["hills", *MOUNTAINS]},
        "iron": {"weight": 6, "ground": R_ORE},
        "copper": {"weight": 2, "ground": R_ORE},
        "lead": {"weight": 2, "ground": R_ORE},
        "tin": {"weight": 1, "ground": R_ORE},
        "marble": {"weight": 1, "ground": ["hills"]},
        "timber": {"weight": 4, "ground": ["forest_sparse"]},
        "furs": {"weight": 2, "ground": ["forest_sparse"], "climates": R_COLD + ["alpine", "temperate_grassland_infertile"]},
        "wild_animals": {"weight": 2, "ground": ["forest_sparse", "wilderness"]},
        "hides": {"weight": 1, "ground": GRAZE},
        "grain": {"weight": 2, "ground": FARM},
        "wine": {"weight": 4, "ground": FARM, "climates": R_MED + ["temperate_forest_open", "temperate_grassland_fertile"]},
        "olive_oil": {"weight": 3, "ground": GRAZE, "climates": R_MED + ["arid"]},
        "textiles": {"weight": 2, "ground": GRAZE},
        "pottery": {"weight": 1, "ground": GRAZE},
        "glass": {"weight": 1, "ground": ["wilderness", "beach"], "climates": R_MED + ["arid", "desert"]},
        "incense": {"weight": 2, "ground": ["wilderness", "fertility_low"], "climates": ["arid", "desert"]},
        "camels": {"weight": 3, "ground": ["wilderness", "fertility_low"], "climates": ["arid", "desert"]},
        "elephants": {"weight": 1, "ground": ["wilderness", "forest_sparse"], "climates": ["arid", "desert"]},
        "purple_dye": {"weight": 2, "ground": list(STANDABLE), "coast": True, "climates": R_MED + ["arid"]},
        "amber": {"weight": 1, "ground": list(STANDABLE), "coast": True, "climates": R_COLD},
    },
}
# How many a region gets on average (the base games have about 2 and 3), and types every region needs one of. Rome
# turns a region's slaves resource on when a town is enslaved there.
PER_REGION = {"m2ex": 2.2, "rex": 3.0}
EVERY_REGION = {"m2ex": [], "rex": ["slaves"]}

CELLS = 48            # first grid: cells along the longer side
SHARE = 0.10          # part of a place's surroundings that must be a type's ground


def pack(a):
    a = np.asarray(a)[..., :3].astype(np.int32)
    return (a[..., 0] << 16) | (a[..., 1] << 8) | a[..., 2]


def _key(rgb):
    return (rgb[0] << 16) | (rgb[1] << 8) | rgb[2]


def _draw(*what):
    """A number from 0 to 1 that depends on nothing but what is asked."""
    h = hashlib.blake2b(repr(what).encode(), digest_size=8).digest()
    return (int.from_bytes(h, "big") + 0.5) / 2.0 ** 64


def _beside(mask):
    """The tiles that touch the mask, corners included."""
    m = np.pad(mask, 1)
    out = np.zeros(mask.shape, bool)
    h, w = mask.shape
    for dy in (0, 1, 2):
        for dx in (0, 1, 2):
            out |= m[dy:dy + h, dx:dx + w]
    return out


class _Map:
    def __init__(self, ground, regions, features, climates, climate_names, town_distance, mountains, taken):
        self.regions = pack(regions)
        h, w = self.regions.shape
        self.h, self.w = h, w
        want = (2 * h + 1, 2 * w + 1)

        def tiles(picture, name):
            p = np.asarray(picture)
            if p.shape[:2] != want:
                raise ValueError(f"the {name} picture is {p.shape[1]} x {p.shape[0]}; for {w} x {h} tiles it must be "
                                 f"{want[1]} x {want[0]}")
            return pack(p[1::2, 1::2])                  # the middle of each tile

        colour = tiles(ground, "ground types")
        self.names = list(STANDABLE) + [n for n in MOUNTAINS if n in mountains]
        self.ground = np.full((h, w), -1, np.int8)
        for i, n in enumerate(self.names):
            self.ground[colour == _key(GROUND[n])] = i
        marks = np.isin(self.regions, (_key(TOWN), _key(PORT)))
        self.ok = (self.ground >= 0) & ~marks
        # Where a type every region must have can go when its region has no better tile: any land without a town or port.
        water = np.isin(colour, [_key(c) for c in WATER])
        land = ~water & ~marks
        self.spare, self.clear = land, np.ones((h, w), bool)
        if taken is not None:
            free = ~np.asarray(taken, bool)
            if free.shape != (h, w):
                raise ValueError("taken must have the regions picture's size")
            self.ok &= free
            self.spare = land & free
        if features is not None:
            f = pack(features)
            if f.shape != (h, w):
                raise ValueError("the features picture must have the regions picture's size")
            self.clear = f == 0
            self.ok &= self.clear
        self.coast = _beside(water)
        towns = self.regions == _key(TOWN)
        near = marks
        for _ in range(town_distance - 1):
            near = _beside(near)
        self.ok &= ~near
        self.climate = None
        if climates is not None and climate_names:
            self.climate = tiles(climates, "climates")
        self.climate_names = {_key(c): n.lower() for n, c in (climate_names or {}).items()}

        # Regions with a town; a map without town marks yet uses every region that has land.
        self.towned = set()
        for y, x in zip(*np.nonzero(towns)):
            box = np.s_[max(0, y - 1):y + 2, max(0, x - 1):x + 2]
            around = self.regions[box][land[box]].tolist()        # land only: a port town may have more sea beside it
            if around:
                self.towned.add(Counter(around).most_common(1)[0][0])
        if not self.towned:
            self.towned = set(np.unique(self.regions[self.ok]).tolist())
        self.ok &= np.isin(self.regions, sorted(self.towned))


class _Scatter:
    def __init__(self, m, rules, seed, cap, spacing):
        self.m, self.rules, self.seed, self.cap, self.spacing = m, rules, seed, cap, spacing
        self.reach = max(2, int(round(max(m.w, m.h) / CELLS / 2.0)))
        self.blocked = np.zeros((m.h, m.w), bool)
        self.held = {}                                  # region -> types
        self.counted = Counter()
        self.out = []
        self.suits = {t: [m.names.index(g) for g in r["ground"] if g in m.names] for t, r in rules.items()}

    def climate_fits(self, rule, y, x):
        if self.m.climate is None or not rule.get("climates"):
            return True
        name = self.m.climate_names.get(int(self.m.climate[y, x]))
        return name is None or any(part in name for part in rule["climates"])

    def take(self, kind, y, x):
        s = self.spacing - 1
        self.blocked[max(0, y - s):y + s + 1, max(0, x - s):x + s + 1] = True
        self.held.setdefault(int(self.m.regions[y, x]), set()).add(kind)
        self.counted[int(self.m.regions[y, x])] += 1
        self.out.append(Resource(kind, int(x), int(self.m.h - 1 - y)))

    def near(self, fy, fx, tag, only=None, reach=None):
        """Place one resource at or near a point given as shares of the map. Answers whether there was room."""
        m, r = self.m, reach or self.reach
        cy, cx = min(m.h - 1, int(fy * m.h)), min(m.w - 1, int(fx * m.w))
        y0, x0 = max(0, cy - r), max(0, cx - r)
        box = np.s_[y0:cy + r + 1, x0:cx + r + 1]
        ok = m.ok[box]
        if only is not None:
            ok = ok & (m.regions[box] == only)
        land = int(ok.sum())
        if land == 0:
            return False
        free = ok & ~self.blocked[box]
        if not free.any():
            return False
        ground = m.ground[box]
        yy, xx = np.ogrid[:ok.shape[0], :ok.shape[1]]
        far = (yy + y0 + 0.5 - fy * m.h) ** 2 + (xx + x0 + 0.5 - fx * m.w) ** 2
        # A weighted order of all types that is the same for this place at every scale; the first that fits is taken.
        order = sorted(self.rules, key=lambda t: math.log(_draw(self.seed, tag, t)) / self.rules[t]["weight"], reverse=True)
        for t in order:
            rule = self.rules[t]
            here = ok & np.isin(ground, self.suits[t])
            if rule.get("coast"):
                here &= m.coast[box]
                if not here.any():
                    continue
            elif here.sum() < SHARE * land:
                continue
            here &= free
            if not here.any():
                continue
            i = int(np.argmin(np.where(here, far, np.inf)))
            y, x = y0 + i // ok.shape[1], x0 + i % ok.shape[1]
            region = int(m.regions[y, x])
            if t in self.held.get(region, ()) or self.counted[region] >= self.cap or not self.climate_fits(rule, y, x):
                continue
            self.take(t, y, x)
            return True
        return False


def scatter(ground, regions, rules, *, features=None, climates=None, climate_names=None, seed=1, count=None,
            per_region=2.2, max_per_region=None, spacing=3, town_distance=2, every_region=(), taken=None):
    """A list of :class:`Resource`, in descr_strat.txt's coordinates.

    count            how many in all; ``per_region`` times the number of regions when left out
    max_per_region   twice ``per_region`` when left out
    spacing          least distance between two resources, in tiles
    town_distance    least distance from a town or port, in tiles
    climate_names    {name: (r, g, b)} from descr_climates.txt
    every_region     types every region gets one of, on top of ``count``: on any land when nothing better is free there.
                     A warning names the regions that have no land for it at all
    taken            (height, width) bool picture of tiles that hold a resource already
    """
    for t, r in rules.items():
        unknown = [g for g in r["ground"] if g not in STANDABLE + MOUNTAINS]
        if unknown:
            raise ValueError(f"{t}: no resource can stand on {', '.join(unknown)}; use {', '.join(STANDABLE + MOUNTAINS)}")
        if not r["weight"] > 0:
            raise ValueError(f"{t}: the weight must be more than 0")
    m = _Map(ground, regions, features, climates, climate_names, max(1, town_distance),
             {g for r in rules.values() for g in r["ground"]}, taken)
    count = int(round(per_region * len(m.towned))) if count is None else int(count)
    s = _Scatter(m, rules, seed, max_per_region or max(2, int(math.ceil(2 * per_region))), max(1, spacing))

    # Boxes of the regions, as shares of the map, and an order for them that doesn't depend on the scale.
    boxes = []
    ys, xs = np.nonzero(m.ok)
    if len(ys):
        keys = m.regions[ys, xs]
        order = np.argsort(keys, kind="stable")
        ks, starts = np.unique(keys[order], return_index=True)
        for k, idx in zip(ks.tolist(), np.split(order, starts[1:])):
            boxes.append((k, ys[idx].min() / m.h, (ys[idx].max() + 1) / m.h, xs[idx].min() / m.w, (xs[idx].max() + 1) / m.w))
    boxes.sort(key=lambda b: _draw(seed, "region", b[0]))

    def in_region(b, tag, sc):
        k, top, bottom, left, right = b
        for n in range(6):
            fy = top + (bottom - top) * _draw(seed, tag, k, n, "y")
            fx = left + (right - left) * _draw(seed, tag, k, n, "x")
            reach = 2 + int(max((bottom - top) * m.h, (right - left) * m.w) / (6 - n))
            if sc.near(fy, fx, (tag, k), only=k, reach=min(reach, 200)):
                return True
        return False

    # One for each region first, then the rest over the whole map on finer and finer grids.
    for b in boxes:
        if len(s.out) >= count:
            break
        in_region(b, "first", s)
    longer = max(m.w, m.h)
    cells = CELLS
    while len(s.out) < count:
        nx, ny = max(1, round(cells * m.w / longer)), max(1, round(cells * m.h / longer))
        spots = sorted((_draw(seed, cells, i, j), i, j) for j in range(ny) for i in range(nx))
        for _, i, j in spots:
            if len(s.out) >= count:
                break
            s.near((j + _draw(seed, cells, i, j, "y")) / ny, (i + _draw(seed, cells, i, j, "x")) / nx, (cells, i, j))
        if longer / cells < spacing or cells >= CELLS * 8:
            break
        cells *= 2
    for t in every_region:
        extra = _Scatter(m, {t: {"weight": 1, "ground": list(STANDABLE)}}, seed, 1, 1)
        extra.blocked = np.zeros_like(s.blocked)
        for r in s.out:
            extra.blocked[m.h - 1 - r.y, r.x] = True     # two can't share a tile
        for b in boxes:
            in_region(b, "every " + t, extra)
        none = []
        for k in sorted(m.towned - set(extra.held)):
            here = (m.regions == k) & m.spare & ~extra.blocked
            ys, xs = np.nonzero(here & m.clear if (here & m.clear).any() else here)      # on a river only when all else is taken
            if not len(ys):
                none.append(k)
                continue
            i = int(np.argmin((ys - ys.mean()) ** 2 + (xs - xs.mean()) ** 2))
            extra.take(t, int(ys[i]), int(xs[i]))
        if none:
            warnings.warn(f"no land for {t} in {len(none)} of {len(m.towned)} regions, by their colour in map_regions.tga: "
                          + ", ".join(f"{k >> 16} {k >> 8 & 255} {k & 255}" for k in none), stacklevel=2)
        s.out += extra.out
    return s.out


# ---------------------------------------------------------------- files
def put_in_strat(text, resources, keep=False):
    """descr_strat.txt's text with these ``resource`` lines. The old ones go, unless ``keep``. The game reads them in
    one block, after the landmarks and before the factions."""
    eol = "\r\n" if "\r\n" in text else "\n"
    lines = text.split(eol)

    def first(pattern):
        return next((i for i, l in enumerate(lines) if re.match(pattern, l)), None)

    end = first(r"\s*faction\s")
    if end is None:
        raise ValueError("descr_strat.txt has no faction, so there is no telling where the resources go")
    old = [i for i in range(end) if re.match(r"\s*resource\s", lines[i])]
    marks = [i for i in range(end) if re.match(r"\s*landmark\s", lines[i])]
    if old:
        at = old[0]
    elif marks:
        at = marks[-1] + 1
    else:
        # above the factions and the comment that heads them
        at = first(r"\s*(fort|watchtower|faction)\s")
        while at > 0 and (not lines[at - 1].strip() or lines[at - 1].lstrip().startswith(";")):
            at -= 1
    if keep:
        at = old[-1] + 1 if old else at
    else:
        lines = [l for i, l in enumerate(lines) if i not in set(old)]
    new = [f"resource\t{r.type},\t{r.x},\t{r.y}" for r in sorted(resources)]
    return eol.join(lines[:at] + new + lines[at:])


def read_climates(path):
    """{name: (r, g, b)} from descr_climates.txt."""
    out, name = {}, None
    for line in Path(path).read_text("latin-1").splitlines():
        w = line.split(";")[0].split()
        if len(w) == 2 and w[0] == "climate":
            name = w[1]
        elif len(w) >= 4 and w[0] in ("colour", "color") and name:
            out[name] = tuple(int(v) for v in w[1:4])
    return out


def _picture(path):
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None
    with Image.open(path) as im:
        return np.asarray(im.convert("RGB"))


def _known_types(path):
    return set(re.findall(r"^\s*type\s+([^\s;]+)", path.read_text("latin-1"), re.M))


def main(argv=None):
    p = argparse.ArgumentParser(description="Put trade resources on a generated campaign map, on ground that suits them.")
    p.add_argument("campaign", type=Path, help="the campaign's folder, with descr_strat.txt")
    p.add_argument("--game", choices=sorted(RULES), required=True)
    p.add_argument("--maps", type=Path, help="folder of the map pictures, for those the campaign's folder doesn't have (default: maps/base)")
    p.add_argument("--data", type=Path, help="the mod's data folder (default: found above the campaign's)")
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--count", type=int, help="resources in all; give it to hold the number steady across scales")
    p.add_argument("--per-region", type=float, help="average for each region when there is no --count (m2ex 2.2, rex 3)")
    p.add_argument("--max-per-region", type=int)
    p.add_argument("--spacing", type=int, default=3, help="least tiles between two resources")
    p.add_argument("--rules", type=Path, help="a JSON file in the shape of RULES['m2ex'], instead of the built-in ones")
    p.add_argument("--keep", action="store_true", help="keep the resources already in descr_strat.txt and add to them")
    p.add_argument("--dry-run", action="store_true", help="say what would be placed and write nothing")
    a = p.parse_args(argv)

    camp = a.campaign.resolve()
    strat = camp / "descr_strat.txt"
    if not strat.is_file():
        p.error(f"there is no descr_strat.txt in {camp}")
    base = a.maps or camp.parent.parent / "base"
    data = a.data or next((d for d in camp.parents if d.name.lower() == "data"), camp)

    def layer(name, need):
        for folder in (camp, base):
            if (folder / name).is_file():
                return _picture(folder / name)
        if need:
            p.error(f"there is no {name} in {camp} or {base}")
        return None

    rules = json.loads(a.rules.read_text("utf-8")) if a.rules else RULES[a.game]
    high = [t for t, r in rules.items() if set(r["ground"]) & set(MOUNTAINS)]
    if a.game == "m2ex" and high:
        p.error("no merchant can reach a resource in the mountains of Medieval II: " + ", ".join(high))
    every = EVERY_REGION[a.game]
    known_file = data / "descr_sm_resources.txt"
    if known_file.is_file():
        known = _known_types(known_file)
        missing = [t for t in rules if t not in known]
        if missing:
            print("not in descr_sm_resources.txt, left out: " + ", ".join(missing))
            rules = {t: r for t, r in rules.items() if t in known}
        every = [t for t in every if t in known]
    names = read_climates(data / "descr_climates.txt") if (data / "descr_climates.txt").is_file() else None
    lost = [t for t, r in rules.items() if names and r.get("climates")
            and not any(part in n.lower() for part in r["climates"] for n in names)]
    if lost:
        print("none of their climates are in descr_climates.txt, so they can't be placed: " + ", ".join(lost))
    try:
        with warnings.catch_warnings(record=True) as said:
            warnings.simplefilter("always")
            found = scatter(layer("map_ground_types.tga", True), layer("map_regions.tga", True), rules,
                            features=layer("map_features.tga", False),
                            climates=layer("map_climates.tga", False) if names else None, climate_names=names, seed=a.seed,
                            count=a.count, per_region=a.per_region or PER_REGION[a.game], max_per_region=a.max_per_region,
                            spacing=a.spacing, every_region=every)
        for w in said:
            print(f"warning: {w.message}")
        raw = strat.read_bytes().decode("latin-1")
        text = put_in_strat(raw, found, a.keep)
    except ValueError as e:
        p.error(str(e))
    print(f"{len(found)} resources: " + ", ".join(f"{n} {t}" for t, n in Counter(r.type for r in found).most_common()))
    if a.dry_run:
        print("dry run: nothing written")
        return 0
    strat.write_bytes(text.encode("latin-1"))
    print(f"written to {strat}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
