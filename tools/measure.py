"""Plays many bot runs at once and prints tables. See main() for the ready-made sets.

    python tools/measure.py classes            all classes, first map
    python tools/measure.py maps|levels|kings|party|smith
    python tools/measure.py classes seeds=6 assist=0 workers=10 out=file.txt stones=2
    GAME=<another copy>/game python tools/measure.py ...     to compare with an older version

Raw lines are kept in the file given by out=, so tables can be made again with  python tools/measure.py show out=file.txt
"""
import os, statistics as st, subprocess, sys, tempfile, time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

GODOT = os.environ.get("GODOT", "C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe")
GAME = os.environ.get("GAME", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game"))
HEROES = ["Büyücü", "Okçu", "Savaşçı", "Rahip", "Suikastçı", "Barbar", "Nekromant", "Şaman", "Druid", "Paladin", "Keşiş", "Ozan",
          "Kan Lordu", "Sürgün", "Fişekçi", "Fener Bekçisi", "Zaman Ustası", "Deniz Kâhini"]
MAPS = ["Avlu", "Çöl", "Mahzen", "Kale", "Adalar", "Liman", "Orman", "Çarklar", "Katedral"]
LEVELS = ["Macera", "Zor", "Kâbus"]
FIELDS = "job result time level kills tasks trials boons elites chests downs left boss_time hurt dealt parts".split()


def play(jobs, workers, limit):
    def one(job):
        try:
            r = subprocess.run([GODOT, "--headless", "--path", GAME, "--script", "res://tests/measure.gd", "--", "jobs=" + job], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=limit)
        except subprocess.TimeoutExpired:
            return ["TIMEOUT " + job]
        bad = [l for l in (r.stdout + r.stderr).splitlines() if "SCRIPT ERROR" in l]
        done = [l for l in r.stdout.splitlines() if l.startswith("R|")]
        if not done: bad.append("NOTHING came of %s, exit code %s: %s" % (job, r.returncode, (r.stderr or r.stdout)[-300:].replace("\n", " / ")))
        return done + bad[:2]
    with ThreadPoolExecutor(workers) as pool:
        return [l for out in pool.map(one, jobs) for l in out]


def parse(lines):
    runs = []
    for l in lines:
        if not l.startswith("R|"):
            print("!!", l); continue
        d = dict(zip(FIELDS, l[2:].split("|")))
        d["hero"], d["seed"], d["map"], d["level_"], d["assist"], d["players"], d["perks"], d["start"] = d["job"].split(":")[:8]
        for k in "time level kills tasks trials boons elites chests downs boss_time".split(): d[k] = int(d[k])
        d["hurt"] = [float(x) for x in d["hurt"].split("/")]; d["dealt"] = [float(x) for x in d["dealt"].split("/")]
        d["left"] = float(d["left"]); d["win"] = d["result"] == "W"
        runs.append(d)
    return runs


def clock(s): return "%d:%02d" % (s // 60, s % 60)


def table(runs, key, names=None):
    groups = defaultdict(list)
    for r in runs: groups[key(r)].append(r)
    print("%-22s %4s %6s %7s %7s %7s %6s %6s %6s %7s" % ("", "tur", "zafer", "medyan", "en kısa", "krala", "seviye", "görev", "sandık", "kral sn"))
    for k in sorted(groups):
        g = groups[k]; t = [r["time"] for r in g]; w = [r["boss_time"] for r in g if r["win"]]
        print("%-22s %4d %5d%% %7s %7s %6d%% %6d %6.1f %6.1f %7s" % (names(k) if names else k, len(g), round(100 * sum(r["win"] for r in g) / len(g)), clock(st.median(t)), clock(min(t)),
              round(100 * sum(r["boss_time"] > 0 for r in g) / len(g)), st.median(r["level"] for r in g), st.mean(r["tasks"] + r["trials"] for r in g), st.mean(r["chests"] for r in g), "%d" % st.median(w) if w else "-"))


def strength(runs, key, names):
    """For assist=1, where nobody dies: health lost and damage done per second in each part of the run."""
    groups = defaultdict(list)
    for r in runs: groups[key(r)].append(r)
    print("%-14s %28s %34s" % ("", "alınan hasar / sn", "verilen hasar / sn")); print("%-14s %9s %9s %9s %11s %11s %11s %8s" % ("", "0-5 dk", "5-10 dk", "kral", "0-5 dk", "5-10 dk", "kral", "kral sn"))
    for k in sorted(groups):
        g = groups[k]; span = [300, 300, None]
        cell = lambda f, i: st.median(r[f][i] / (span[i] or max(r["boss_time"], 1)) for r in g)
        print("%-14s %9.1f %9.1f %9.1f %11.0f %11.0f %11.0f %8d" % (names(k), cell("hurt", 0), cell("hurt", 1), cell("hurt", 2), cell("dealt", 0), cell("dealt", 1), cell("dealt", 2), st.median(r["boss_time"] for r in g)))


def weapons(runs):
    """How much of the damage each weapon did once it was at rank 5 or evolved, and how runs with it went."""
    seen = defaultdict(list)
    for r in runs:
        for part in r["parts"].split():
            name, v = part.split("="); rank, share = v.split("/")
            if int(rank) > 0: seen[name].append((int(rank), float(share), r["time"], r["win"]))
    print("%-12s %5s %8s %8s %8s %7s" % ("", "tur", "pay 5-6", "pay hepsi", "medyan", "zafer"))
    for name, v in sorted(seen.items(), key=lambda kv: -st.mean(x[1] for x in kv[1])):
        top = [x[1] for x in v if x[0] >= 5]
        print("%-12s %5d %7s%% %8.0f%% %8s %6.0f%%" % (name, len(v), "%.0f" % (100 * st.mean(top)) if top else "-", 100 * st.mean(x[1] for x in v), clock(st.median(x[2] for x in v)), 100 * st.mean(x[3] for x in v)))


def main():
    what = sys.argv[1]; opt = dict(a.split("=") for a in sys.argv[2:])
    seeds = range(int(opt.get("first", 1)), int(opt.get("first", 1)) + int(opt.get("seeds", 4))); assist = opt.get("assist", "0.65"); lag = opt.get("lag", "0")
    heroes = [int(h) for h in opt["heroes"].split("+")] if "heroes" in opt else range(len(HEROES))
    stones = ":" + opt["stones"] if "stones" in opt else ""          # 0 to 3: every stone of that tier, the ones Stones.suggest picks
    job = lambda h, s, m=0, l=0, p=1, k=0, b=0: f"{h}:{s}:{m}:{l}:{assist}:{p}:{k}:{b}:{lag}{stones}"
    m = int(opt.get("map", 0)); l = int(opt.get("level", 0)); k = int(opt.get("perks", 0))
    which = [int(x) for x in opt["maps"].split("+")] if "maps" in opt else range(len(MAPS))
    sets = {
        "classes": lambda: [job(h, s, m, l, 1, k) for s in seeds for h in heroes],
        "maps": lambda: [job(h, s, mm, l, 1, k) for s in seeds for h in heroes for mm in which],
        "levels": lambda: [job(h, s, m, ll, 1, k) for s in seeds for h in heroes for ll in range(3)],
        "smith": lambda: [job(h, s, m, l, 1, kk) for s in seeds for h in heroes for kk in range(4)],
        "kings": lambda: [job(h, s, mm, l, 1, k, int(opt.get("start", 50))) for s in seeds for h in heroes for mm in which],
        "party": lambda: [job((s * 2 + p) % len(HEROES), s, m, l, p, k) for p in (5, 4, 3, 2) for s in seeds]}
    keys = {"classes": (lambda r: int(r["hero"]), lambda h: HEROES[h]), "maps": (lambda r: int(r["map"]), lambda h: MAPS[h]), "levels": (lambda r: int(r["level_"]), lambda h: LEVELS[h]),
            "smith": (lambda r: int(r["perks"]), lambda h: ["yok", "yarısı", "tamamı", "yeni oyuncu"][h]), "kings": (lambda r: int(r["map"]), lambda h: MAPS[h]), "party": (lambda r: int(r["players"]), lambda h: "%d kişi" % h)}
    if what == "show":
        lines = open(opt["out"], encoding="utf-8").read().splitlines(); what = opt.get("by", "classes")
    else:
        jobs = sets[what](); begun = time.time(); lines = play(jobs, int(opt.get("workers", 10)), int(opt.get("limit", 200)))
        print("%d tur, %.0f sn" % (len(jobs), time.time() - begun))
        if "out" in opt: open(opt["out"], "a", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    runs = parse(lines); table(runs, *keys[what])
    if assist == "1" or "strength" in opt: strength(runs, *keys[what])
    if "weapons" in opt: weapons(runs)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8"); main()
