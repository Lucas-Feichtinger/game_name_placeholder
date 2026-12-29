"""Runs the test suites, each with its own empty player folder, so none can touch the player's saves or settings and
they can run side by side.

    python tests/run.py                 all suites
    python tests/run.py ui menu land    only these
    python tests/run.py -j 2 town       at most 2 at once (4 unless told)

A suite passes only if it ends by itself with exit code 0, says "0 failure(s)" and has no script error: a test that
crashes halfway would otherwise end with exit code 0 as well.
"""
import argparse, concurrent.futures, os, pathlib, re, subprocess, sys, tempfile, time

ROOT = pathlib.Path(__file__).resolve().parent.parent
GODOT = ROOT / "tools/godot/Godot_v4.8-stable_win64_console.exe"
LONGEST = 240  # seconds; archipelago takes up to 180 beside others
FIRST = ["balance", "town", "logistics"]  # the slow ones start first


def run(name):
    start = time.time()
    with tempfile.TemporaryDirectory(prefix="game_test_", ignore_cleanup_errors=True) as home:
        env = dict(os.environ, APPDATA=home, GAME_TEST="1")
        cmd = [str(GODOT), "--headless", "--path", str(ROOT), "--quit-after", "20000", "--script", f"res://tests/test_{name}.gd"]
        try:
            p = subprocess.run(cmd, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=LONGEST)
            out, code = p.stdout + p.stderr, p.returncode
        except subprocess.TimeoutExpired as e:
            said = [s.decode("utf-8", "replace") if isinstance(s, bytes) else s or "" for s in (e.stdout, e.stderr)]
            out, code = "".join(said), "timeout"
    why = []
    if code != 0:
        why.append(f"exit code {code}")
    if not re.search(r"\b0 failure\(s\)", out):
        why.append("never said 0 failure(s)")
    if "SCRIPT ERROR" in out or "Parse Error" in out:
        why.append("script error")
    return name, why, out, time.time() - start


def main():
    a = argparse.ArgumentParser()
    a.add_argument("suites", nargs="*")
    a.add_argument("-j", type=int, default=4)
    a.add_argument("-v", action="store_true", help="print everything each suite says")
    a = a.parse_args()
    names = [s.removeprefix("test_").removesuffix(".gd") for s in a.suites]
    names = names or sorted((f.stem[5:] for f in (ROOT / "tests").glob("test_*.gd")), key=lambda n: (n not in FIRST, n))
    bad = 0
    with concurrent.futures.ThreadPoolExecutor(a.j) as pool:
        for name, why, out, took in pool.map(run, names):
            print(f"{'FAIL' if why else 'ok  '} {name} ({took:.0f} s) {', '.join(why)}", flush=True)
            bad += bool(why)
            lines = out.splitlines()
            if "exit code timeout" in why:
                print("      last lines before it hung:", *lines[-15:], sep="\n        ")
            for i, l in enumerate(lines):
                if a.v or "FAIL" in l or "NOT COMPARED" in l:
                    print("     ", l)
                elif "SCRIPT ERROR" in l or "Parse Error" in l:
                    print("     ", " | ".join(x.strip() for x in lines[i:i + 3]))
    print(f"{len(names) - bad} of {len(names)} suites pass")
    sys.exit(1 if bad else 0)


main()
