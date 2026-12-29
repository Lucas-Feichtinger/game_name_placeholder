"""Measures how smooth the late game runs, with the real game in its window, and prints a table.

    python tests/speed.py                          the medium map, every part (about 6 minutes)
    python tests/speed.py large zoom,build         the large map, only these parts
    python tests/speed.py medium zoom -n 3         three times; the table shows the median run by run
    python tests/speed.py --compare a.txt b.txt    two results side by side

Parts: zoom fast move build panels mouse save sail fight grow (grow: a long game, 6 minutes more).
The town is made once by tests/speed/town.gd and kept in the temp folder; --fresh makes it anew. The player folder is an empty
one of its own. Each result says whether the laptop ran on mains power: on battery the numbers are worth nothing.
"""
import argparse, ctypes, json, os, pathlib, statistics, subprocess, sys, tempfile, time

ROOT = pathlib.Path(__file__).resolve().parent.parent
GODOT = pathlib.Path(os.environ.get("GODOT", ROOT / "tools/godot/Godot_v4.8-stable_win64_console.exe"))
KEEP = pathlib.Path(os.environ.get("SPEED_KEEP", pathlib.Path(tempfile.gettempdir()) / "plutus_speed"))
SIZES = {"medium": (1, 3, 2000), "large": (2, 3, 2000)}  # map size, seed, buildings


def mains():
    """True on mains power, False on battery, None if unknown."""
    class Status(ctypes.Structure):
        _fields_ = [("ac", ctypes.c_byte), ("flag", ctypes.c_byte), ("percent", ctypes.c_byte), ("saver", ctypes.c_byte), ("left", ctypes.c_ulong), ("full", ctypes.c_ulong)]
    s = Status()
    if os.name != "nt" or not ctypes.windll.kernel32.GetSystemPowerStatus(ctypes.byref(s)):
        return None
    return {0: False, 1: True}.get(s.ac)


def others():
    """How many other Godot programs run: they take processor time."""
    out = subprocess.run(["tasklist", "/fo", "csv", "/nh"], capture_output=True, text=True, errors="replace").stdout
    return sum(1 for l in out.splitlines() if l.lower().startswith('"godot') and "console" not in l.lower())


def godot(args, home, timeout):
    env = dict(os.environ, APPDATA=str(home), GAME_TEST="1")
    p = subprocess.run([str(GODOT), "--path", str(ROOT), *args], env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    return p.stdout + p.stderr


def town(size, fresh):
    KEEP.mkdir(parents=True, exist_ok=True)
    save = KEEP / f"{size}.json"
    if fresh or not save.exists():
        print(f"making the {size} town...")
        out = godot(["--headless", "--script", "res://tests/speed/town.gd", "--", save.as_posix(), *map(str, SIZES[size])], KEEP / "home", 600)
        print("\n".join(l for l in out.splitlines() if l.startswith("  ") or "ERROR" in l))
    return save


def load(path):
    runs = {}
    for l in open(path, encoding="utf8", errors="replace"):
        if l.startswith("SPEED "):
            d = json.loads(l[6:])
            if d.get("n", 0) > 10 and d.get("gpu") and d["gpu"][0] == d["gpu"][-1]:  # the engine's clocks stand still now and then: no numbers then
                d.pop("gpu"), d.pop("cpu3d", None)
            runs.setdefault((d["part"], d.get("what", "")), []).append(d)
    return runs


def mid(ds, key, k):
    got = [d[key][k] for d in ds if key in d]
    return statistics.median(got) if got else float("nan")


def table(files):
    runs = [load(f) for f in files]
    print(f"{'':52}" + "   ".join(f"{'med':>6}{'p95':>6}{'p99':>6}{'worst':>7}{'>33':>5} |{'script':>7}{'worst':>6} |{'gpu':>5} |{'call':>6}" for _ in runs))
    for k in dict.fromkeys(k for r in runs for k in r):
        row = f"{k[0]:8}{k[1][:43]:44}"
        for r in runs:
            ds = r.get(k, [])
            if not ds or "frame" not in ds[0]:
                row += (str({a: v for a, v in ds[0].items() if a not in ("part", "what")}) if ds else "-").ljust(66)
                continue
            f = [mid(ds, "frame", i) for i in range(4)]
            calls = [d["call"] for d in ds if "call" in d]
            row += f"{f[0]:6.1f}{f[1]:6.1f}{f[2]:6.1f}{f[3]:7.1f}{statistics.median(d['over33'] for d in ds):5.0f} |{mid(ds, 'script', 0):7.1f}{mid(ds, 'script', 3):6.1f} |{mid(ds, 'gpu', 0):5.1f} |{(f'{statistics.median(calls):6.1f}' if calls else ''):>6}   "
        print(row)


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("size", nargs="?", default="medium", choices=SIZES)
    a.add_argument("parts", nargs="?", default="zoom,fast,move,build,panels,mouse,save,sail,fight")
    a.add_argument("-n", type=int, default=1)
    a.add_argument("-s", type=float, default=6.0, help="seconds for each picture")
    a.add_argument("-o", help="where the numbers go")
    a.add_argument("--fresh", action="store_true")
    a.add_argument("--profile", action="store_true", help="with Godot's script profiler: which functions take the time (the frames are slower)")
    a.add_argument("--compare", nargs="+")
    a = a.parse_args()
    if a.compare:
        return table(a.compare)
    save = town(a.size, a.fresh)
    out = pathlib.Path(a.o or KEEP / f"{a.size}_{time.strftime('%Y-%m-%d_%H%M%S')}.txt")
    for k in range(a.n):
        before, busy = mains(), others()
        text = godot((["-d"] if a.profile else []) + ["--resolution", "1920x1080", "--script", f"res://tests/speed/{'profile' if a.profile else 'measure'}.gd", "--", save.as_posix(), a.parts, str(a.s)], KEEP / "home", 1500)
        with open(out, "a", encoding="utf8") as f:
            f.write(text + "\nSPEED " + json.dumps({"part": "power", "mains_before": before, "mains_after": mains(), "other_godots": [busy, others()], "at": time.strftime("%H:%M:%S")}) + "\n")
        if "SCRIPT ERROR" in text:
            print("\n".join(l for l in text.splitlines() if "SCRIPT ERROR" in l or l.startswith("   at:"))[:2000])
        if before is not True or mains() is not True:
            print("NOT ON MAINS POWER: these numbers are worth nothing")
    table([out])
    print("\nnumbers in", out)


main()
