#!/usr/bin/env python3
"""switch-age.py: which live switches are old enough to leave the code (issue 4624). Read only: it changes no switch,
starts no run and writes nothing but a cache of old logs in the temp folder.

  python3 -I games/clean-a-cat/tools/switch-age.py             the counts, then the first 10 that may go
  python3 -I games/clean-a-cat/tools/switch-age.py --first 30  the first 30
  python3 -I games/clean-a-cat/tools/switch-age.py --all       every switch, with why it stays
  python3 -I games/clean-a-cat/tools/switch-age.py --skip a,b  leave these out by hand
  python3 -I games/clean-a-cat/tools/switch-age.py --selftest  no network

Where the days come from: Roblox keeps no date with a switch, so this reads the logs of the flags workflow
(tools/opencloud/flags.sh). Every set, show and compare run prints what a switch was at that minute. "On since" is the
first time a switch was seen on after the last time it was seen off, so it may have been on longer, never shorter.
GitHub deletes a log after 90 days; the day is then the oldest one still seen. A change made outside that workflow shows
up at the next show run. Days are UTC. A switch can be set on in live before the build with its code is there: then its
code has run for less time than the list says, so check its go-live line when the days are close. This starts no show run itself, because a waiting run would push another waiting one out of the
flags queue: when the newest reading is old, it says so, and you start one for live and one for dev.

A switch may go when all of this holds: off by default (a kill switch stays), on in live and in dev for 14 days (30 when
its words speak of the first session or of buying), named by no open issue, no text or code that wants it off, and not a
split test or a switch the hold lists keep. They are sorted by the number of code lines that read them, fewest first.
"Lines" are lines in src/ with the switch's name in quotes, or a constant that holds it. A name that is also an
everyday word ("pets") counts too many, never too few. A name put together at run time is not seen.
"Files busy" names an open pull request, or a claimed issue whose text names a file, that touches the same files.
Before removing one, read its lines: this list says what to look at, not that the "on" path is safe alone.

Needs the gh CLI (REST) and bash. The first run reads several hundred logs, about three minutes; later ones under one.
Exit 0 with a list, 1 when GitHub could not be read (never a list with a part quietly missing), 64 bad usage.
"""
import argparse
import collections
import concurrent.futures
import datetime as dt
import json
import pathlib
import re
import subprocess
import sys
import tempfile

REPO = "derekburnz/Clean-a-Cat"
ISSUE = 4624  # this work's own issue lists switches, which must not hold them back
GAME = pathlib.Path(__file__).resolve().parents[1]
ROOT = GAME.parents[1]
CLOUD = GAME / "tools" / "opencloud"
CACHE = pathlib.Path(tempfile.gettempdir()) / "clean-a-cat-flags-logs"
DAYS, CAREFUL_DAYS = 14, 30
STALE_HOURS = 24
# words in a switch's own text that make it a first-session or a purchase switch
CAREFUL = re.compile(
    r"\bfirst\b|new (save|player|spa)|fresh save|tutorial|onboarding|\bopening\b|"
    r"main quest|robux|purchas|\bbuy|\bbought|\bprice|\bpass(es)?\b|\bproducts?\b|\bshop\b|starter pack|\boffer", re.I)
STAMP = re.compile(r"^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)\S*Z (.*)$")
STATE = re.compile(r"^([A-Za-z][A-Za-z0-9]*) = .*?\((ON in every server|on \(its default\)|OFF in every server|off \(its default\))\)")
ENTRY = re.compile(r"^\s*\"([A-Za-z0-9]+)\",\s*(?:--\s*(.*))?$")
CONST = re.compile(r"^\s*(?:local\s+)?(?:(\w+)\.)?([A-Za-z_]\w*)\s*(?::[^=]+)?=\s*\"([A-Za-z0-9]+)\"")
ALIAS = re.compile(r"^\s*local\s+(\w+)\s*(?::[^=]+)?=\s*([\w.]+)\.(\w+)\s*$")
REQUIRE = re.compile(r"(\w+)\s*=\s*require\((?:.*[.\"/])?(\w+)\"?\)")


class Unread(Exception):
    pass


# ---- pure: text in, facts out ----


def read_log(text):
    """One flags run's log -> (target, [(time, place, key, on)]). place is "live", "dev" or "studio"."""
    target, part, seen = None, None, []
    for raw in text.splitlines():
        hit = STAMP.match(raw)
        if not hit:
            continue
        at, line = hit.groups()
        if line.startswith("Switches of the "):
            target = line.split()[3]
        elif line.startswith("== dev (") and "against live" in line:
            part = "none"
        elif part and line.startswith("-- "):
            heads = {"-- ON in dev": "dev", "-- ON in live": "live", "-- Kept off in both": "off"}
            part = next((to for head, to in heads.items() if line.startswith(head)), "none")
        elif part and part != "none" and re.match(r"^[A-Za-z][A-Za-z0-9]*(\s|$)", line):
            key = line.split()[0]
            seen += [(at, "dev", key, part == "dev"), (at, "live", key, part == "live")]
        elif target and (state := STATE.match(line)):
            seen.append((at, target, state[1], state[2].lower().startswith("on")))
    return target, seen


def on_since(sightings):
    """[(time, on)] -> the first sighting on after the last one off, or None when the newest one is off."""
    since = None
    for at, on in sorted(sightings):
        since = (since or at) if on else None
    return since


def wants_off(key, text):
    """Words that say something needs this switch off, or that another one takes its place."""
    k = rf"`?\b{key}\b`?"
    return bool(re.search(
        rf"{k} (is |stays |must be |must stay |goes |turned )?off\b|\bwithout {k}|\b(off|not) with {k}|"
        rf"\b(replaces|instead of|in place of) {k}", text, re.I))


def names(key, text):
    """Does an issue name this switch? A plain word ("pets") only counts in quotes or backticks."""
    if re.search(r"[A-Z]", key):
        return bool(re.search(rf"(?<![A-Za-z0-9]){key}(?![A-Za-z0-9])", text))
    return bool(re.search(rf"[`\"']{key}[`\"']", text))


def code_lines(files, keys):
    """{path: text} of Luau files -> {key: {path: [line numbers]}} and the keys a line wants off while another is on."""
    constants, bodies = {}, {}
    for path, text in files.items():
        lines = [re.sub(r"(^|\s)--.*$", "", line) for line in text.splitlines()]
        bodies[path] = lines
        for line in lines:
            hit = CONST.match(line)
            if hit and hit[3] in keys and hit[1]:
                constants[(pathlib.PurePath(path).stem, hit[2])] = hit[3]
    found, negative = collections.defaultdict(lambda: collections.defaultdict(list)), set()
    for path, lines in bodies.items():
        stem = pathlib.PurePath(path).stem
        modules, own = {stem: stem}, {}
        for line in lines:
            for local, module in REQUIRE.findall(line):
                modules[local] = module
        for line in lines:
            if (hit := CONST.match(line)) and hit[3] in keys and not hit[1]:
                own[hit[2]] = hit[3]
            elif hit := ALIAS.match(line):
                key = constants.get((modules.get(hit[2].split(".")[-1], hit[2].split(".")[-1]), hit[3]))
                if key:
                    own[hit[1]] = key

        def named(line):
            here = {word for word in re.findall(r"\"([A-Za-z0-9]+)\"", line) if word in keys}
            here |= {key for owner, name in re.findall(r"(\w+)\.(\w+)", line)
                     if (key := constants.get((modules.get(owner, owner), name)))}
            if own:
                here |= {own[word] for word in re.findall(r"(?<![\w.\"])[A-Za-z_]\w*", line) if word in own}
            return here

        for number, line in enumerate(lines, 1):
            here = named(line)
            for key in here:
                found[key][path].append(number)
            if len(here) > 1 and "not " in line:
                off = set().union(*(named(inside) for inside in re.findall(r"\bnot\s+[\w.]+\(([^()]*)\)", line)))
                if here - off:
                    negative |= off
    return found, negative


def needed_by(texts, keys):
    """{key: its own words} -> {key: the switches whose words say they need it}."""
    needed = collections.defaultdict(set)
    for key, text in texts.items():
        for part in re.findall(r"\b(?:needs?|with|on top of)\b([^.;:]*)", text, re.I):
            for word in re.findall(r"[A-Za-z0-9]+", part):
                if word in keys and word != key and re.search(r"[A-Z]", word):
                    needed[word].add(key)
    return needed


def day(at):
    return dt.date.fromisoformat(at[:10]).strftime("%b %d").replace(" 0", " ") if at else "-"


# ---- reading ----


def gh(*args):
    done = subprocess.run(["gh", "api", *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if done.returncode:
        raise Unread(f"{args[-1]}: {done.stderr.strip()[:200]}")
    return done.stdout


def pages(path, pick=lambda got: got):
    out, page = [], 1
    while True:
        got = pick(json.loads(gh(f"repos/{REPO}/{path}{'&' if '?' in path else '?'}per_page=100&page={page}")))
        out += got
        if len(got) < 100:
            return out
        page += 1


def run_log(run):
    """The log of a finished flags run, from the cache when it is there. "" when it never started or GitHub dropped it."""
    kept = CACHE / f"{run['id']}-{run['run_attempt']}.log"
    if kept.exists():
        return kept.read_text(encoding="utf-8")
    text = ""
    for job in json.loads(gh(f"repos/{REPO}/actions/runs/{run['id']}/jobs"))["jobs"]:
        if not job["steps"]:
            continue  # cancelled while it waited: it has no log
        path = f"repos/{REPO}/actions/jobs/{job['id']}/logs"
        try:
            try:
                text += gh("--allow-escape-sequences", path)  # a newer gh wants this word, an older one refuses it
            except Unread:
                text += gh(path)
        except Unread as wrong:
            if not re.search(r"HTTP (404|410)", str(wrong)):
                raise
    # only the lines that say something about a switch are kept
    text = "\n".join(line for line in text.splitlines() if (hit := STAMP.match(line)) and re.match(
        r"(Switches of the |== dev \(|-- (ON|Kept)|[A-Za-z][A-Za-z0-9]*( = .*\(|\s+#|$))", hit[2]))
    part = kept.with_suffix(".part")
    part.write_text(text, encoding="utf-8")
    part.replace(kept)
    return text


def sightings():
    CACHE.mkdir(parents=True, exist_ok=True)
    runs = [run for run in pages("actions/workflows/flags.yml/runs", lambda got: got["workflow_runs"])
            if run["status"] == "completed"]
    seen, shows = {"live": collections.defaultdict(list), "dev": collections.defaultdict(list)}, {}
    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        for target, rows in pool.map(lambda run: read_log(run_log(run)), runs):
            for at, place, key, on in rows:
                if place in seen:
                    seen[place][key].append((at, on))
            if target in seen and len(rows) > 100:  # a whole show, not a set of a few
                shows[target] = max(shows.get(target, ""), rows[-1][0])
    return seen, shows


def first_words(path):
    return " ".join(path.read_text(encoding="utf-8").split()) if path.exists() else ""


def switches():
    """{key: default} and {key: its own words}: the comment in the code and its go-live line."""
    done = subprocess.run(["bash", (CLOUD / "switch-list.sh").as_posix()], capture_output=True, text=True)
    if done.returncode:
        raise Unread(f"switch-list.sh: {done.stderr.strip()[:200]}")
    default = dict(line.split() for line in done.stdout.splitlines())
    texts = {}
    for line in (GAME / "src/shared/LiveFlags.luau").read_text(encoding="utf-8").splitlines():
        if (hit := ENTRY.match(line)) and hit[1] in default:
            texts[hit[1]] = hit[2] or ""
    for key in default:
        own = first_words(GAME / "src/shared/LiveFlagSwitches" / f"{key}.luau").replace(" -- ", " ")
        texts[key] = " ".join([texts.get(key, ""), own, first_words(ROOT / "docs/growth/go-live" / f"{key}.md")])
    return default, texts


def hold_list():
    held = set()
    for name in ("dev-switch-hold.txt", "dev-only-switches.txt"):
        for line in (CLOUD / name).read_text(encoding="utf-8").splitlines():
            if word := line.split("#")[0].strip():
                held.add(word)
    return held


def open_work():
    """Open issues as (number, all their words), and {file name: who is busy in it}."""
    issues, busy = [], collections.defaultdict(set)
    for item in pages("issues?state=open"):
        number = item["number"]
        if "pull_request" in item:
            for changed in pages(f"pulls/{number}/files"):
                busy[pathlib.PurePath(changed["filename"]).name].add(f"PR {number}")
        elif number != ISSUE:
            talk = pages(f"issues/{number}/comments") if item["comments"] else []
            words = "\n".join([item["title"], item["body"] or ""] + [note["body"] or "" for note in talk])
            issues.append((number, words))
            if any(label["name"] == "claim" for label in item["labels"]):
                for name in re.findall(r"\w+\.luau", item["body"] or ""):
                    busy[name].add(f"issue {number}")
    return issues, busy


# ---- the list ----


def why_not(row, now, held, skip):
    """Every reason a switch stays, or [] when it may go."""
    key, reasons = row["key"], []
    if key in skip:
        reasons.append("left out by hand")
    if row["default"] == "on":
        reasons.append("kill switch")
    if key in held or key == "exampleFeature" or re.match(r"split[A-Z]|holdout$", key):
        reasons.append("test or held switch")
    need = CAREFUL_DAYS if row["careful"] else DAYS
    for place in ("live", "dev"):
        if not row[place]:
            reasons.append(f"not on in {place}")
        elif (now - dt.datetime.fromisoformat(row[place] + "+00:00")).days < need:
            reasons.append(f"on in {place} for under {need} days")
    if row["issues"]:
        reasons.append("named by open issue " + ", ".join(map(str, row["issues"])))
    if row["off"]:
        reasons.append("something wants it off: " + ", ".join(row["off"]))
    return reasons


def table(rows, reasons=False):
    print("| Switch | On in live since | On in dev since | Lines that read it | Files | Needed by | Files busy |"
          + (" Why it stays |" if reasons else ""))
    print("|---|---|---|---|---|---|---|" + ("---|" if reasons else ""))
    for row in rows:
        needed = ", ".join(row["needed"][:4]) + (f" and {len(row['needed']) - 4} more" if len(row["needed"]) > 4 else "")
        cells = [f"`{row['key']}`", day(row["live"]), day(row["dev"]), str(row["lines"]), str(row["files"]),
                 needed or "-", ", ".join(row["busy"]) or "-"] + (["; ".join(row["why"]) or "may go"] if reasons else [])
        print("| " + " | ".join(cells) + " |")


def report(first, everything, skip):
    default, texts = switches()
    unknown = skip - set(default)
    if unknown:
        raise SystemExit(f"switch-age.py: not a switch: {', '.join(sorted(unknown))}")
    source = {path.relative_to(GAME).as_posix(): path.read_text(encoding="utf-8")
              for path in (GAME / "src").rglob("*.luau")
              if path.name != "LiveFlags.luau" and path.parent.name != "LiveFlagSwitches"}
    found, negative = code_lines(source, set(default))
    needed, held = needed_by(texts, set(default)), hold_list()
    issues, busy = open_work()
    seen, shows = sightings()
    now = dt.datetime.now(dt.timezone.utc)
    off_for = collections.defaultdict(list)  # only a switch a text really holds is worth the closer look
    for other, text in texts.items():
        for key in set(re.findall(r"[A-Za-z0-9]+", text)) & set(default) - {other}:
            if wants_off(key, text):
                off_for[key].append(other)
    rows = []
    for key in default:
        files = found.get(key, {})
        row = {
            "key": key, "default": default[key], "careful": bool(CAREFUL.search(texts[key])),
            "live": on_since(seen["live"][key]), "dev": on_since(seen["dev"][key]),
            "lines": sum(map(len, files.values())), "files": len(files), "needed": sorted(needed[key]),
            "issues": [number for number, words in issues if names(key, words)],
            "off": sorted(off_for[key]) + (["a code line that asks for it off while another is on"] if key in negative else []),
            "busy": sorted(set().union(*(busy.get(pathlib.PurePath(path).name, set()) for path in files))),
        }
        row["why"] = why_not(row, now, held, skip)
        rows.append(row)
    rows.sort(key=lambda row: (row["lines"], row["files"], row["key"]))
    go = [row for row in rows if not row["why"]]

    print(f"{len(rows)} switches. {len(go)} may go, {sum(not row['busy'] for row in go)} of them in files nobody is busy in.")
    for place in ("live", "dev"):
        at = shows.get(place)
        if not at:
            print(f"WARNING: no whole reading of {place}'s switches is left in the logs.")
            continue
        age = now - dt.datetime.fromisoformat(at + "+00:00")
        old = age > dt.timedelta(hours=STALE_HOURS)
        print(f"{'WARNING: ' if old else ''}{place}'s switches were last read whole {int(age.total_seconds() // 3600)} h ago"
              + (f"; run flags.yml with target {place}, action show, then this again." if old else "."))
    print("\nWhy the others stay (a switch can have more than one reason):")
    count = collections.Counter(re.sub(r"( issue |: ).*", "", why) for row in rows for why in row["why"])
    for why, many in count.most_common():
        print(f"- {why}: {many}")
    if everything:
        print(f"\n## All {len(rows)}\n")
        table(rows, reasons=True)
    else:
        free = [row for row in go if not row["busy"]][:first]
        print(f"\n## The first {len(free)}: fewest lines, files nobody is busy in\n")
        table(free)


def selftest():
    fails = 0

    def check(name, got, want):
        nonlocal fails
        print(f"{'ok  ' if got == want else 'FAIL'} {name}" + ("" if got == want else f"\n  got  {got}\n  want {want}"))
        fails += got != want

    t = "2026-12-01T10:00:0{}.123Z "
    target, rows = read_log("\n".join([
        t.format(0) + "Switches of the live experience (1)", t.format(1) + "Wrote bowGuide = true",
        t.format(2) + "bowGuide = true (ON in every server)", t.format(3) + "pets = (no entry) (off (its default)); its older entry says true",
        t.format(4) + "guard = (no entry) (on (its default))", t.format(5) + "guard = false (OFF in every server)"]))
    check("a set and show log", (target, [(k, on) for _, _, k, on in rows]),
          ("live", [("bowGuide", True), ("pets", False), ("guard", True), ("guard", False)]))
    _, rows = read_log("\n".join([
        t.format(0) + "Switches of the dev experience (1)", t.format(1) + "== dev (1) against live (2), 9 switches, same in both: 6 (read only)",
        t.format(1) + "-- ON in dev, not on in live (1):", t.format(1) + "newThing", t.format(1) + "-- ON in live, not on in dev (1):",
        t.format(1) + "oldThing  # why", t.format(1) + "-- Kept off in both on purpose (hold list or split test) (1):", t.format(1) + "holdout  # test"]))
    check("a compare log", {(p, k): on for _, p, k, on in rows}, {
        ("dev", "newThing"): True, ("live", "newThing"): False, ("dev", "oldThing"): False, ("live", "oldThing"): True,
        ("dev", "holdout"): False, ("live", "holdout"): False})
    check("on since the last off", on_since([("3", True), ("1", True), ("2", False), ("4", True)]), "3")
    check("off now", on_since([("1", True), ("2", False)]), None)
    check("never seen", on_since([]), None)
    check("a plain word needs quotes", (names("pets", "feed the pets"), names("pets", "`pets` is on"), names("petRoll", "see petRoll."),
                                        names("petRoll", "petRolls")), (False, True, True, False))
    check("wants off", (wants_off("a1", "only while a1 is off"), wants_off("a1", "needs a1"), wants_off("a1", "in place of `a1`")),
          (True, False, True))
    check("needed by", needed_by({"b": "Needs aOne, cTwo and pets. dThree is new", "aOne": "x"}, {"aOne", "cTwo", "dThree", "pets", "b"}),
          {"aOne": {"b"}, "cTwo": {"b"}})
    found, negative = code_lines({
        "src/shared/Rules.luau": 'Rules.FLAG = "aOne"\n-- "aOne" in a comment\nreturn isOn(Rules.FLAG)',
        "src/client/Use.luau": 'local R = require(Shared.Rules)\nlocal KEY = R.FLAG\nif not LiveFlags.isOn(KEY) then end\nlocal x = other.KEY',
        "src/client/Two.luau": 'local F = "bTwo"\nif LiveFlags.isOn(F) and not LiveFlags.isOn("aOne") then end\nif not LiveFlags.isOn(F) then end'}, {"aOne", "bTwo", "cThree"})
    check("code lines", {k: dict(v) for k, v in found.items()}, {
        "aOne": {"src/shared/Rules.luau": [1, 3], "src/client/Use.luau": [2, 3], "src/client/Two.luau": [2]},
        "bTwo": {"src/client/Two.luau": [1, 2, 3]}})
    check("off while another is on", negative, {"aOne"})
    now = dt.datetime(2026, 12, 28, tzinfo=dt.timezone.utc)
    row = {"key": "aOne", "default": "off", "careful": False, "live": "2026-12-10T00:00:00", "dev": "2026-12-08T00:00:00", "issues": [], "off": []}
    check("may go", why_not(row, now, set(), set()), [])
    check("a careful one waits longer", why_not({**row, "careful": True}, now, set(), set()),
          ["on in live for under 30 days", "on in dev for under 30 days"])
    check("a kill switch, off in dev", why_not({**row, "default": "on", "dev": None}, now, set(), set()), ["kill switch", "not on in dev"])
    check("held, named", why_not({**row, "issues": [7]}, now, {"aOne"}, set()), ["test or held switch", "named by open issue 7"])
    print(f"switch-age.py selftest: {fails} failed" if fails else "switch-age.py selftest passed")
    return 1 if fails else 0


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("--first", type=int, default=10)
    ask.add_argument("--all", action="store_true")
    ask.add_argument("--skip", default="")
    ask.add_argument("--selftest", action="store_true")
    try:
        args = ask.parse_args()
    except SystemExit as stop:
        return 64 if stop.code else 0
    if args.selftest:
        return selftest()
    try:
        report(args.first, args.all, {key.strip() for key in args.skip.split(",") if key.strip()})
    except (Unread, KeyError, ValueError, OSError) as wrong:
        print(f"switch-age.py: no list, something could not be read: {wrong}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
