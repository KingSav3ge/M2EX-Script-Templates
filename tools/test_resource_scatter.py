#!/usr/bin/env python3
"""Checks tools/resource_scatter.py on made-up maps. Run: python tools/test_resource_scatter.py"""
import contextlib
import io
import tempfile
import unittest
import warnings
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

import resource_scatter as rs

SEA = (196, 0, 0)
COLOURS = [(0, 166, 80), (236, 0, 140), (102, 45, 145)]          # north, middle, south
CLIMATES = {"m2ex": dict(zip(("temperate_coniferous_forest", "mediterranean", "sandy_desert"), COLOURS)),
            "rex": dict(zip(("temperate_forest_deep", "test_climate", "sandy_desert"), COLOURS))}
# Every climate the games' descr_climates.txt can name.
NAMES = {"m2ex": ["mediterranean", "sandy_desert", "rocky_desert", "steppe", "temperate_deciduous_forest",
                  "temperate_coniferous_forest", "highland", "alpine", "tropical", "semi_arid"],
         "rex": ["test_climate", "sandy_desert", "rocky_desert", "temperate_grassland_fertile", "temperate_grassland_infertile",
                 "temperate_forest_open", "temperate_forest_deep", "swamp", "highland", "alpine", "sub_arctic", "semi_arid"]}


def land(w, h, seed=3):
    """The same made-up country at any size: (ground, regions, features, climates)."""
    rng = np.random.default_rng(seed)
    waves = [(rng.uniform(1, 9), rng.uniform(1, 9), rng.uniform(0, 7), rng.uniform(0, 7)) for _ in range(24)]
    sites = rng.uniform(0.04, 0.96, (60, 2))

    def noise(v, u, part):
        return sum(np.sin(a * v * 6 + p) * np.cos(b * u * 6 + q) for a, b, p, q in waves[part::3]) / 3

    def grid(hh, ww):
        return np.meshgrid((np.arange(hh) + .5) / hh, (np.arange(ww) + .5) / ww, indexing="ij")

    v, u = grid(2 * h + 1, 2 * w + 1)
    height, wet = noise(v, u, 0), noise(v, u, 1)
    g = np.zeros((2 * h + 1, 2 * w + 1, 3), np.uint8)
    for where, name in ((height > -9, "fertility_low"), (wet > .1, "fertility_medium"), (wet > .4, "fertility_high"),
                        (wet < -.4, "wilderness"), ((wet > .2) & (height > .2), "forest_sparse"), (height > .5, "hills"),
                        (height > .8, "mountains_high")):
        g[where] = rs.GROUND[name]
    g[height < -.45] = SEA
    c = np.zeros_like(g)
    c[v < .34], c[(v >= .34) & (v < .7)], c[v >= .7] = COLOURS
    v, u = grid(h, w)
    near = np.argmin([(v - a) ** 2 + (u - b) ** 2 for a, b in sites], axis=0)
    r = np.stack([near * 4 + 5, near * 3 + 9, near * 2 + 40], -1).astype(np.uint8)
    f = np.zeros((h, w, 3), np.uint8)
    f[np.abs(u - .5 - .1 * np.sin(v * 9)) < .6 / w] = (0, 0, 255)
    dry = (g[1::2, 1::2] != SEA).any(-1)
    r[~dry] = (41, 140, 233)
    for a, b in sites:
        y, x = int(a * h), int(b * w)
        if dry[y, x]:
            r[y, x] = (0, 0, 0)
    return g, r, f, c


def run(size, game="m2ex", **kw):
    g, r, f, c = land(*size)
    kw = {"features": f, "climates": c, "climate_names": CLIMATES[game], "per_region": rs.PER_REGION[game],
          "every_region": rs.EVERY_REGION[game], **kw}
    return (g, r, f, c), rs.scatter(g, r, rs.RULES[game], **kw)


class Ground(unittest.TestCase):
    def test_every_resource_stands_on_its_ground(self):
        for game in rs.RULES:
            for seed in range(4):
                (g, r, f, c), out = run((160, 120), game, seed=seed)
                self.assertGreater(len(out), 60)
                h = 120
                wet = (g[1::2, 1::2] == SEA).all(-1)
                tiles, held = set(), Counter()
                for k, x, y in out:
                    row = h - 1 - y
                    rule = rs.RULES[game].get(k, {"ground": rs.STANDABLE + rs.MOUNTAINS})
                    self.assertIn(tuple(g[2 * row + 1, 2 * x + 1].tolist()), [rs.GROUND[n] for n in rule["ground"]], k)
                    self.assertFalse(f[row, x].any(), "on a river")
                    around = r[max(0, row - 1):row + 2, max(0, x - 1):x + 2].reshape(-1, 3)
                    if k != "slaves":
                        self.assertFalse((around == 0).all(-1).any(), "beside or on a town")
                    if rule.get("coast"):
                        self.assertTrue(wet[max(0, row - 1):row + 2, max(0, x - 1):x + 2].any(), k)
                    if rule.get("climates"):
                        name = next(n for n, v in CLIMATES[game].items() if v == tuple(c[2 * row + 1, 2 * x + 1].tolist()))
                        self.assertTrue(any(p in name for p in rule["climates"]), (k, name))
                    self.assertNotIn((x, y), tiles)
                    tiles.add((x, y))
                    held[tuple(r[row, x].tolist()), k] += 1
                self.assertEqual(max(held.values()), 1, "two of a type in a region")

    def test_every_region_gets_its_slaves(self):
        """Also one with a port town among more sea than land, and one with only mountains, thick forest and a river."""
        h, w = 40, 60
        g = np.full((2 * h + 1, 2 * w + 1, 3), rs.GROUND["fertility_low"], np.uint8)
        r, f = np.full((h, w, 3), (10, 20, 30), np.uint8), np.zeros((h, w, 3), np.uint8)

        def ground(y0, y1, x0, x1, colour):
            g[2 * y0:2 * y1 + 1, 2 * x0:2 * x1 + 1] = colour
        r[:12], r[12:, :20], r[12:, 20:40] = (41, 140, 233), (50, 60, 70), (80, 90, 100)
        ground(0, 12, 0, w, SEA)
        ground(12, h, 0, 20, rs.GROUND["mountains_high"])
        ground(26, h, 0, 20, rs.GROUND["forest_dense"])
        r[11, 50] = r[25, 10] = r[25, 30] = 0                     # the first stands out into the sea
        f[:, 5] = (0, 0, 255)
        ground(11, 12, 50, 51, rs.GROUND["fertility_low"])
        with warnings.catch_warnings():
            warnings.simplefilter("error")
            out = rs.scatter(g, r, rs.RULES["rex"], features=f, every_region=["slaves"], per_region=3)
        slaves = [(h - 1 - s.y, s.x) for s in out if s.type == "slaves"]
        self.assertEqual(sorted(tuple(r[p].tolist()) for p in slaves), [(10, 20, 30), (50, 60, 70), (80, 90, 100)])
        self.assertTrue(all(not f[p].any() for p in slaves))
        self.assertEqual(len({o[1:] for o in out}), len(out))

        full = (r == (50, 60, 70)).all(-1)
        with self.assertWarnsRegex(UserWarning, "no land for slaves in 1 of 3 regions.*: 50 60 70$"):
            out = rs.scatter(g, r, rs.RULES["rex"], features=f, every_region=["slaves"], taken=full)
        self.assertFalse(any(full[h - 1 - o.y, o.x] for o in out))

    def test_mountains(self):
        """Rome's ore lies in the mountains as well; nothing else does, and nothing in Medieval II."""
        high = [rs.GROUND[n] for n in rs.MOUNTAINS]
        for game, ore in (("rex", {"gold", "silver", "iron", "copper", "lead", "tin"}), ("m2ex", set())):
            there = set()
            for seed in range(4):
                (g, *_), out = run((160, 120), game, seed=seed)
                there |= {k for k, x, y in out if tuple(g[2 * (119 - y) + 1, 2 * x + 1].tolist()) in high and k != "slaves"}
            self.assertLessEqual(there, ore)
            self.assertEqual(bool(there), bool(ore))

    def test_spacing_and_count(self):
        _, out = run((160, 120), count=70, spacing=4)
        self.assertEqual(len(out), 70)
        for i, a in enumerate(out):
            for b in out[:i]:
                self.assertGreaterEqual(max(abs(a.x - b.x), abs(a.y - b.y)), 4)

    def test_engine_colours(self):
        """WORLD_MAP::m_ground_type_colours, the same in both games."""
        self.assertEqual([rs.GROUND[n] for n in ("fertility_low", "fertility_high", "forest_sparse")],
                         [(0, 128, 128), (101, 124, 0), (0, 128, 0)])

    def test_climates_exist_in_the_game(self):
        for game, rules in rs.RULES.items():
            for t, r in rules.items():
                if r.get("climates"):
                    self.assertTrue(any(p in n for p in r["climates"] for n in NAMES[game]), (game, t))

    def test_every_type_turns_up(self):
        for game in rs.RULES:
            placed = set()
            for south in ("sandy_desert", "semi_arid"):          # the made-up country has one climate in the south
                names = dict(zip([*list(CLIMATES[game])[:2], south], COLOURS))
                placed |= {r.type for seed in range(8) for r in run((160, 120), game, seed=seed, climate_names=names)[1]}
            self.assertEqual(set(rs.RULES[game]) - placed, set(), game)

    def test_seed(self):
        self.assertEqual(run((160, 120), seed=5)[1], run((160, 120), seed=5)[1])
        self.assertNotEqual(run((160, 120), seed=5)[1], run((160, 120), seed=6)[1])

    def test_all_sea_and_wrong_size(self):
        g, r, f, _ = land(40, 30)
        self.assertEqual(rs.scatter(np.full_like(g, SEA), r, rs.RULES["m2ex"]), [])
        with self.assertRaises(ValueError):
            rs.scatter(g[:-1], r, rs.RULES["m2ex"])

    def test_same_places_at_another_scale(self):
        big = run((640, 480), count=130)[1]
        for size in ((320, 240), (160, 120)):
            small = run(size, count=130)[1]
            k = 640 / size[0]
            same = sum(any(a.type == b.type and max(abs(a.x + .5 - (b.x + .5) * k), abs(a.y + .5 - (b.y + .5) * k)) <= 640 / 48
                           for a in big) for b in small)
            print(f"{size[0]} x {size[1]} against 640 x 480: {same} of {len(small)} the same type in the same place")
            self.assertGreater(same, .7 * len(small))


STRAT = """campaign\t\ttest
brigand_spawn_value 20
; >>>> landmarks
landmark\tcolosseum, 3, 4
; >>>> resources
resource\tgold,\t1,\t2
resource\tiron,\t3,\t2

; >>>> factions
faction\tengland, balanced smith
resource_quantity 3
"""


class Strat(unittest.TestCase):
    new = [rs.Resource("wine", 9, 8), rs.Resource("fish", 7, 6)]

    def test_replaces_only_the_resources(self):
        for eol in ("\n", "\r\n"):
            text = STRAT.replace("\n", eol)
            out = rs.put_in_strat(text, self.new)
            self.assertEqual(out, text.replace("resource\tgold,\t1,\t2", "resource\tfish,\t7,\t6")
                             .replace("resource\tiron,\t3,\t2", "resource\twine,\t9,\t8"))
            self.assertEqual(rs.put_in_strat(out, self.new), out)

    def test_goes_after_landmarks_and_before_factions(self):
        bare = "\n".join(l for l in STRAT.split("\n") if not l.startswith("resource\t"))
        for text in (bare, bare.replace("landmark\tcolosseum, 3, 4\n", "")):
            lines = rs.put_in_strat(text, self.new).split("\n")
            at = [i for i, l in enumerate(lines) if l.startswith("resource\t")]
            self.assertEqual(len(at), 2)
            self.assertLess(at[-1], next(i for i, l in enumerate(lines) if l.startswith("faction")))
            self.assertGreater(at[0], max(i for i, l in enumerate(lines) if l.startswith(("landmark", "brigand"))))
        self.assertEqual(rs.put_in_strat(STRAT, self.new, keep=True).count("resource\t"), 4)

    def test_on_a_folder(self):
        with tempfile.TemporaryDirectory() as d:
            camp = Path(d) / "data/world/maps/campaign/imperial_campaign"
            base = Path(d) / "data/world/maps/base"
            camp.mkdir(parents=True), base.mkdir(parents=True)
            for a, n in zip(land(160, 120), ("ground_types", "regions", "features", "climates")):
                Image.fromarray(a).save(base / f"map_{n}.tga")
            (camp / "descr_strat.txt").write_bytes(STRAT.replace("smith", "sm\xefth").encode("latin-1"))
            said = io.StringIO()
            with contextlib.redirect_stdout(said):
                rs.main([str(camp), "--game", "rex", "--dry-run"])
                self.assertEqual((camp / "descr_strat.txt").read_bytes().count(b"resource\t"), 2)
                rs.main([str(camp), "--game", "rex"])
            text = (camp / "descr_strat.txt").read_bytes()
            self.assertGreater(text.count(b"resource\tslaves,"), 20)
            self.assertIn(b"sm\xefth", text)


if __name__ == "__main__":
    unittest.main()
