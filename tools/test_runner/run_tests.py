#!/usr/bin/env python3
"""Run scripts outside the game: the real Quirrel compiler and a stand-in campaign.

    python tools/test_runner/run_tests.py                     both games, every script on, 60 turns, 2 seeds
    python tools/test_runner/run_tests.py --game medieval2    one game
    python tools/test_runner/run_tests.py --as-shipped        keep the on/off list in script/dlva/scripts.nut
    python tools/test_runner/run_tests.py --script D:/my_mod/script    your own mod's scripts

Run setup.py once first. The stand-in game knows exactly the members your engine has, from the api.d.nut the engine writes:

    M2EX.exe --generate-script-docs <this folder>/api         makes api/m2/api.d.nut
    REX.exe -generate-script-docs:<this folder>/api           makes api/rtw/api.d.nut

or point at a copy with --api-m2 / --api-rex. A game without its file is skipped.
Answers 0 when nothing is wrong. Full logs, with every change the scripts made, are in .build/logs.

By KingSav3ge (T!DEMARCH Studios). MIT licence.
"""
import argparse, concurrent.futures, json, os, pathlib, re, shutil, subprocess, sys

HERE = pathlib.Path(__file__).resolve().parent
BUILD = HERE / ".build"
HOST = BUILD / ("nut_host.exe" if os.name == "nt" else "nut_host")
GAMES = {"medieval2": ("m2ex", "m2"), "romans": ("rex", "rtw")}        # port name: script set, folder of its api.d.nut


def read_api(path):
    """api.d.nut -> {class or ::table: {"p": {name: [type, writable, Medieval II only]}, "f": {name: [answer, arguments, Medieval II only]}}}"""
    api, block, notes = {}, None, []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        text = line.strip()
        start = re.match(r"(?:class (\w+)|(::[\w.]+) <-) \{", line)
        if start:
            block, notes = api.setdefault(start[1] or start[2], {"p": {}, "f": {}}), []
        elif line.startswith("}"):
            block = None
        elif block is None:
            continue
        elif text.startswith("//"):
            notes.append(text[2:].strip())
        else:
            m2_only = any(re.search(r"(?:^|\. )Medieval (?:II )?only", n) for n in notes if not n.startswith("@param"))
            call, value = re.match(r"function (\w+)\((.*?)\)", text), re.match(r"(\w+) = null", text)
            if call:
                answer = next((n[8:].split(" - ")[0].strip() for n in notes if n.startswith("@return ")), "void")
                block["f"][call[1]] = [answer, len([a for a in call[2].split(",") if a.strip()]), m2_only]
            elif value:
                kind = re.match(r"(\S+) \((read-only|read/write)\)", " ".join(notes))
                block["p"][value[1]] = [kind[1] if kind else "any", bool(kind) and kind[2] == "read/write", m2_only]
            notes = []
    return api


def quirrel(value):
    if isinstance(value, dict):
        return "{" + ",".join("[%s]=%s" % (json.dumps(k), quirrel(v)) for k, v in value.items()) + "}"
    if isinstance(value, list):
        return "[" + ",".join(map(quirrel, value)) + "]"
    return json.dumps(value)


def prepare(port, api_path, script, everything_on):
    """A work folder for one game: a copy of the scripts with seeded dice, and the tables the stand-in game reads."""
    work = BUILD / "run" / port
    shutil.rmtree(work, ignore_errors=True)
    shutil.copytree(script, work / "script")
    for path in (work / "script").rglob("*.nut"):
        text = path.read_text(encoding="utf-8-sig").replace('require("math")', 'require("world.dice")')
        if everything_on and path.as_posix().endswith("dlva/scripts.nut"):
            text = re.sub(r'(?m)^(\s+\w+ = )"(?:log|off)"', r'\1"on"', text)
        path.write_text(text, encoding="utf-8", newline="\n")
    api = read_api(api_path)
    if "Faction" not in api or "::game" not in api:
        sys.exit("%s is not an api.d.nut" % api_path)
    # api.d.nut names the enum values but not their numbers, so they are numbered in order. Scripts must use the names.
    enums = {k[7:]: {n: i for i, n in enumerate(v["p"])} for k, v in api.items() if k.startswith("::Enum.")}
    sets = work / "script" / GAMES[port][0]
    names = sorted(p.stem for p in sets.glob("*.nut")) if sets.exists() else []
    tables = work / "tables"
    tables.mkdir()
    for name, value in (("api", api), ("enums", enums), ("names", names)):
        (tables / (name + ".nut")).write_text("return " + quirrel(value) + "\n", encoding="utf-8")
    return work


def host(args):
    done = subprocess.run([str(HOST), *args], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
    return done.stdout + done.stderr


def reason(args, line):
    """Quirrel only says that a script failed to run. Run again with every error shown, and answer the one before the failure."""
    before = host(["--every-error", *args]).partition(line)[0]
    errors = re.findall(r"(?m)^AN ERROR HAS OCCURRED \[(.*)\]\s+CALLSTACK\n(.*)", before)
    errors = [(what, place) for what, place in errors if not what.startswith("Failed to")]
    return "%s   %s" % errors[-1] if errors else ""


def run(port, work, module, turns, seed):
    name = "%s-%s-%d" % (port, module.split(".")[-1], seed)
    folders = [str(work), str(HERE), str(HERE / "stubs"), str(work / "script")]
    (work / ("start_%s.nut" % name)).write_text(
        'let R = getroottable()\nR.PORT <- "%s"\nR.TURNS <- %d\nR.SEED <- %d\nR.Enum <- require("tables.enums")\n'
        'let names = require("tables.names")\n'
        'R.scripting <- { port = @() R.PORT, listModules = @(p) names.map(@(n) p + "." + n), engineVersion = @() "test runner" }\n'
        'try require("%s") catch (e) println("PROBLEM %s stopped: " + e)\n'
        'foreach (k, n in R?.MISS ?? {}) println((k.startswith("UNKNOWN UNIT") || k.startswith("MOCK EXTRA") ? "NOTE " : "PROBLEM ") + k + " (" + n + " times)")\n'
        'println("== CHANGES")\nforeach (l in R?.TRACE ?? []) println(l)\nprintln("== END")\n' % (port, turns, seed, module, module), encoding="utf-8")
    try:
        out = host(["start_" + name, *folders])
    except subprocess.TimeoutExpired:
        out = "PROBLEM still running after five minutes\n"
    (BUILD / "logs").mkdir(exist_ok=True)
    (BUILD / "logs" / (name + ".txt")).write_text(out, encoding="utf-8")
    said, _, changes = out.partition("== CHANGES")
    said = re.sub(r"(?m)^(ERROR: .*)\n(\S+:\d+:\d+)$", r"\1 at \2", said)          # a compile error and its place, on one line
    problems = [l for l in said.splitlines() if re.match(r"PROBLEM|ERROR: |COMPILE\[|FAIL |TEST FAILED", l) or "MOD FAILED" in l or "] error: " in l]
    for i, line in enumerate(problems):
        if re.search(r"Failed to run script", line):
            why = reason(["start_" + name, *folders], line)
            if why:
                problems[i] += "\n           because: " + why
    if not changes.rstrip().endswith("== END"):
        problems.append("the program stopped before the end")
    summary = "%d checks passed" % said.count("TEST ok") if "TEST " in said else \
              "; ".join(re.findall(r"\] (?:m2ex|rex): (.*)", said)) + ", %d changes" % (changes.count("\n") - 2)
    return name, summary, list(dict.fromkeys(problems))


def main():
    args = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    args.add_argument("--script", type=pathlib.Path, default=HERE.parents[1] / "script", help="the script folder to run")
    args.add_argument("--game", choices=list(GAMES))
    args.add_argument("--api-m2", type=pathlib.Path, default=HERE / "api/m2/api.d.nut")
    args.add_argument("--api-rex", type=pathlib.Path, default=HERE / "api/rtw/api.d.nut")
    args.add_argument("--turns", type=int, default=60)
    args.add_argument("--seeds", type=int, default=2, help="how many different games to play")
    args.add_argument("--as-shipped", action="store_true", help="keep scripts that are off or log-only as they are")
    args = args.parse_args()
    if not HOST.exists():
        sys.exit("run setup.py first")
    jobs = []
    for port, api in (("medieval2", args.api_m2), ("romans", args.api_rex)):
        if args.game not in (None, port):
            continue
        if not api.exists():
            print("%s: skipped, no %s (see --help)" % (port, api))
            continue
        work = prepare(port, api, args.script, not args.as_shipped)
        jobs += [(port, work, "world.play", args.turns, seed + 1) for seed in range(args.seeds)]
        other = "rex_" if port == "medieval2" else "m2_"
        jobs += [(port, work, "tests." + p.stem, 0, 1) for p in sorted((HERE / "tests").glob("*.nut")) if not p.name.startswith(other)]
    if not jobs:
        sys.exit("nothing to run")
    bad = 0
    with concurrent.futures.ThreadPoolExecutor(max(1, (os.cpu_count() or 2) // 2)) as pool:
        for name, summary, problems in pool.map(lambda job: run(*job), jobs):
            print("%-6s %-28s %s" % ("FAILED" if problems else "ok", name, summary))
            for line in problems[:20]:
                print("         " + line[:400])
            bad += bool(problems)
    print("%d of %d runs clean. Logs: %s" % (len(jobs) - bad, len(jobs), BUILD / "logs"))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
