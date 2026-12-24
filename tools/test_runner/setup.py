#!/usr/bin/env python3
"""Fetch Quirrel's own public source and build the small program that runs the scripts.

    python tools/test_runner/setup.py            fetch (2.4 MB, once) and build
    python tools/test_runner/setup.py --zip F    use a zip of the same commit you already have

Needs a C++ compiler: Visual Studio (or its Build Tools) with the C++ workload on Windows, g++ or clang++ elsewhere.
Everything lands in tools/test_runner/.build, which git ignores. Nothing is installed.

By KingSav3ge (T!DEMARCH Studios). MIT licence. Quirrel is by Gaijin Entertainment, from Alberto Demichelis' Squirrel (MIT).
"""
import argparse, concurrent.futures, hashlib, io, os, pathlib, shutil, subprocess, sys, urllib.request, zipfile

# Quirrel 4.41.0, the version current M2EX and REX builds use. For a newer one, change COMMIT and run with --new-digest.
COMMIT = "19f17df9b6ee43c91ef5c635fd45970ec76c5dbe"
DIGEST = "593f3eda5958234916a142e800f844791ac70b5d031d52f97cbb0c58e9ce3cf0"
URL = "https://codeload.github.com/GaijinEntertainment/quirrel/zip/" + COMMIT
KEEP = ("include/", "internal/", "squirrel/", "sqstdlib/", "sqrat/", "sqmodules/", "helpers/", "COPYRIGHT")
INCLUDE = (".", "include", "internal", "squirrel", "squirrel/compiler", "helpers", "sqrat/include", "sqmodules")

HERE = pathlib.Path(__file__).resolve().parent
BUILD = HERE / ".build"
SOURCE = BUILD / "quirrel"
HOST = BUILD / ("nut_host.exe" if os.name == "nt" else "nut_host")


def fetch(zip_path, new_digest):
    if zip_path:
        data = pathlib.Path(zip_path).read_bytes()
    else:
        print("fetching", URL)
        with urllib.request.urlopen(URL, timeout=120) as reply:
            data = reply.read()
    files = {}
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        for item in archive.infolist():
            name = item.filename.partition("/")[2]          # without the archive's own top folder
            if item.is_dir() or not name.startswith(KEEP):
                continue
            if ".." in name.split("/") or name.startswith("/") or ":" in name or "\\" in name:
                sys.exit("unsafe path in the zip: " + name)
            files[name] = archive.read(item)
    # The digest covers the files, not the zip: GitHub may pack the same commit differently another day.
    total = hashlib.sha256()
    for name in sorted(files):
        total.update(name.encode() + b"\0" + hashlib.sha256(files[name]).digest())
    if new_digest:
        print("digest:", total.hexdigest())
    elif total.hexdigest() != DIGEST:
        sys.exit("the download is not the Quirrel source this was written for (digest %s); nothing was built" % total.hexdigest())
    shutil.rmtree(SOURCE, ignore_errors=True)
    for name, content in files.items():
        path = SOURCE / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
    print("Quirrel source:", len(files), "files, checked")


def sources():
    found = [p for d in ("squirrel", "sqstdlib", "sqmodules") for p in sorted((SOURCE / d).rglob("*.cpp"))]
    return [p for p in found if p.name != "vartrace.cpp"] + [HERE / "host.cpp"]      # vartracestub.cpp replaces it


def visual_studio():
    finder = pathlib.Path(os.environ.get("ProgramFiles(x86)", "C:/Program Files (x86)")) / "Microsoft Visual Studio/Installer/vswhere.exe"
    if not finder.exists():
        return None
    out = subprocess.run([str(finder), "-latest", "-products", "*", "-requires", "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
                          "-property", "installationPath"], capture_output=True, text=True).stdout.strip()
    script = pathlib.Path(out.splitlines()[0]) / "VC/Auxiliary/Build/vcvars64.bat" if out else None
    return script if script and script.exists() else None


def build_msvc(vcvars):
    objects = BUILD / "obj"
    objects.mkdir(exist_ok=True)
    lines = ["/nologo /MP /O1 /EHsc /MD /std:c++20 /permissive- /bigobj /w /Zc:preprocessor",
             "/D_SQ64 /DSQ_VAR_TRACE_ENABLED=0 /D_CRT_SECURE_NO_WARNINGS /DNOMINMAX"]
    lines += ['/I"%s"' % (SOURCE / i).as_posix() for i in INCLUDE] + ['"%s"' % p.as_posix() for p in sources()]
    lines += ['/Fo"%s/"' % objects.as_posix(), '/Fe"%s"' % HOST.as_posix()]
    (BUILD / "build.rsp").write_text("\n".join(lines), encoding="utf-8")
    (BUILD / "build.bat").write_text('@call "%s" >nul\r\n@cd /d "%%~dp0"\r\n@cl @build.rsp\r\n' % vcvars, encoding="utf-8")
    return subprocess.run(["cmd", "/c", str(BUILD / "build.bat")], capture_output=True, text=True, errors="replace")


def build_unix(compiler):
    objects = BUILD / "obj"
    objects.mkdir(exist_ok=True)
    flags = ["-O1", "-std=c++17", "-w", "-fno-strict-aliasing", "-D_SQ64", "-DSQ_VAR_TRACE_ENABLED=0"] + ["-I%s" % (SOURCE / i) for i in INCLUDE]
    def one(job):
        number, path = job
        return subprocess.run([compiler, *flags, "-c", str(path), "-o", str(objects / ("%d.o" % number))], capture_output=True, text=True)
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        for done in pool.map(one, enumerate(sources())):
            if done.returncode:
                return done
    return subprocess.run([compiler, "-o", str(HOST)] + [str(objects / ("%d.o" % n)) for n in range(len(sources()))], capture_output=True, text=True)


def main():
    args = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    args.add_argument("--zip", help="a zip of the Quirrel commit, instead of fetching it")
    args.add_argument("--new-digest", action="store_true", help="print the source's digest instead of checking it (after changing COMMIT)")
    args = args.parse_args()
    BUILD.mkdir(exist_ok=True)
    if args.zip or args.new_digest or not SOURCE.exists():
        fetch(args.zip, args.new_digest)
    HOST.unlink(missing_ok=True)
    print("building", HOST.name, "(about a minute)")
    vcvars = visual_studio() if os.name == "nt" else None
    compiler = os.environ.get("CXX") or shutil.which("g++") or shutil.which("clang++") or shutil.which("c++")
    if vcvars:
        done = build_msvc(vcvars)
    elif compiler:
        done = build_unix(compiler)
    else:
        sys.exit("no C++ compiler found: install Visual Studio Build Tools with the C++ workload, or g++ / clang++")
    if done.returncode or not HOST.exists():
        sys.exit((done.stdout + done.stderr)[-3000:] + "\nthe build failed")
    print("ready:", HOST)


if __name__ == "__main__":
    main()
