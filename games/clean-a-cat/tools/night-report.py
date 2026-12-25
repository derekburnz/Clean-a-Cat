#!/usr/bin/env python3
"""night-report.py: what really happened in the night, read from GitHub, not from memory (issue 4556).

  python3 -I games/clean-a-cat/tools/night-report.py                      the last 12 hours
  python3 -I games/clean-a-cat/tools/night-report.py --since 2026-12-25T03:00Z
  python3 -I games/clean-a-cat/tools/night-report.py --hours 9 --still 3
  python3 -I games/clean-a-cat/tools/night-report.py --selftest           no network

It prints, in this order: one line of counts; what looks cut off; pull requests still open and what each waits on;
what merged, grouped by on live, on dev or not published yet (documents are only counted); what those pull requests
say is not proven; new issues still open; the main check and the versions line.

"Looks cut off" is a claimed open issue with no open pull request, or an open pull request that is red, in conflict or a
draft, with no sign of life for --still hours (3): no comment, no push. GitHub cannot see a thread that works without either, so look at the
thread list before starting one again. Its last "Where it stands" line is printed,
so the thread that takes it over goes on from there (library/_shared/rules.md section 2).

Read only: the gh CLI (REST), git, and tools/opencloud/versions.sh for the dev and live commits. Prints no player data.
Exit 0 with a report, 1 when GitHub could not be read (never a report with a part quietly missing), 64 bad usage.
"""
import argparse
import datetime as dt
import json
import pathlib
import re
import subprocess
import sys

REPO = "derekburnz/Clean-a-Cat"
TOOLS = pathlib.Path(__file__).resolve().parent
ROOT = TOOLS.parents[2]
CLOSES = re.compile(r"\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?|part of)\s+#(\d+)", re.I)
DOCS = "documents only"
PLACES = ("not on dev yet", "on dev", "on live", DOCS)
NOTHING = re.compile(r"^(nothing|none|n/?a)\b", re.I)


def when(text):
    return dt.datetime.fromisoformat(text.replace("Z", "+00:00"))


def eastern(moment):
    try:
        from zoneinfo import ZoneInfo

        return moment.astimezone(ZoneInfo("America/New_York")).strftime("%b %d %I:%M %p ET").replace(" 0", " ")
    except Exception:  # no time zone data on this machine (Windows without tzdata)
        return moment.strftime("%b %d %H:%M UTC")


def not_proven(body):
    """The "Not proven" line of a pull request body, or "" when there is none or it says nothing."""
    for line in (body or "").splitlines():
        plain = re.sub(r"[*_`]", "", line).strip(" -\t")
        if plain.lower().startswith("not proven"):
            rest = re.sub(r"^\s*yet\b", "", plain[len("not proven"):], flags=re.I).strip(" :.")
            return "" if not rest or NOTHING.match(rest) else rest
    return ""


def stands(comments):
    """The newest "Where it stands" line in an issue's comments (and the line under it when it is only a heading)."""
    for comment in reversed(comments):
        lines = [re.sub(r"[*#`]", "", x).strip() for x in (comment["body"] or "").splitlines()]
        lines = [x for x in lines if x]
        for i, line in enumerate(lines):
            if line.lower().startswith("where it stands"):
                rest = line[len("where it stands"):].strip(" :.")
                return rest or (lines[i + 1] if i + 1 < len(lines) else "")
    return ""


def waits_on(pull):
    """Why an open pull request has not merged: (reason, whether its own thread has to act)."""
    if "on-hold" in pull["labels"]:
        return "on hold", False
    if pull["draft"]:
        return "still a draft", True
    if pull["state"] == "dirty":
        return "conflict with main", True
    if pull["red"]:
        return "red check: " + ", ".join(sorted(set(pull["red"]))), True
    if pull["running"]:
        return "checks running", False
    if pull["auto"]:
        return "passed review, merges by itself", False
    return "waiting for review", False


def report(data):
    """The report text from plain data (see gather)."""
    now, since, still = data["now"], data["since"], dt.timedelta(hours=data["still"])
    named = {int(n) for p in data["open"] for n in CLOSES.findall(p["body"] or "")}
    cut, open_lines = [], []
    for issue in data["claimed"]:
        quiet = now - when(issue["last"])
        if issue["number"] in named or "on-hold" in issue["labels"] or quiet < still:
            continue
        where = stands(issue["comments"]) or "no note of where it stands: look for its branch"
        cut.append(f"- #{issue['number']} {issue['title']}: quiet {quiet.total_seconds() / 3600:.0f} h. {where}")
    for pull in data["open"]:
        reason, own = waits_on(pull)
        quiet = now - when(pull["last"])
        if own and quiet >= still:
            cut.append(f"- PR {pull['number']} {pull['title']}: {reason}, quiet {quiet.total_seconds() / 3600:.0f} h")
        else:
            open_lines.append(f"- PR {pull['number']} {pull['title']}: {reason}")
    merged = []
    for place in PLACES:
        rows = [f"- {p['title']} (PR {p['number']})" for p in data["merged"] if p["where"] == place]
        if rows and place == DOCS:
            merged.append(f"- and {len(rows)} that change documents only")
        elif rows:
            merged += [f"{place[0].upper()}{place[1:]} ({len(rows)}):"] + rows
    unproven = [f"- PR {p['number']}: {not_proven(p['body'])}" for p in data["merged"] if not_proven(p["body"])]
    new = [f"- #{i['number']} {i['title']}" for i in data["new"] if i["state"] == "open"]
    solved = len(data["new"]) - len(new)
    out = [
        f"# Night report, {eastern(since)} to {eastern(now)}",
        f"{len(data['merged'])} merged, {len(open_lines)} on their way, {len(cut)} look cut off, "
        f"{len(data['new'])} new issues ({solved} already closed).",
    ]
    for head, lines, none in (
        ("Looks cut off: check its thread, else start it again", cut, "Nothing."),
        ("Still open", open_lines, "Nothing."),
        ("Merged", merged, "Nothing."),
        ("Merged, and its own pull request says this is not proven", unproven, ""),
        ("New issues still open", new, "None."),
    ):
        if lines or none:
            out += ["", f"## {head}"] + (lines or [none])
    return "\n".join(out + ["", "## Main and versions", f"- Main's newest check: {data['main']}", f"- {data['versions']}"])


# ---- reading GitHub ----


def run(*command):
    done = subprocess.run(command, capture_output=True, text=True, cwd=ROOT)
    if done.returncode:
        raise RuntimeError(f"{' '.join(command[:3])}: {done.stderr.strip()[:300]}")
    return done.stdout


def api(path):
    return json.loads(run("gh", "api", f"repos/{REPO}/{path}"))


def pages(path, stop=lambda batch: False):
    rows, page = [], 1
    while True:
        batch = api(f"{path}&per_page=100&page={page}")
        rows += batch
        if len(batch) < 100 or stop(batch):
            return list({row.get("number", row.get("id")): row for row in rows}.values())  # a row can move a page
        page += 1


def on(commit, tip):
    return bool(tip) and subprocess.run(
        ["git", "merge-base", "--is-ancestor", commit, tip], cwd=ROOT, capture_output=True
    ).returncode == 0


def gather(since, still):
    run("git", "fetch", "-q", "origin", "main")
    labels = lambda row: [x["name"] for x in row["labels"]]
    versions = run("bash", str(TOOLS / "opencloud/versions.sh"), "--line", "--no-switches").strip()
    tips = {k: (re.search(rf"\b{k} ([0-9a-f]{{7,40}})", versions) or [None, ""])[1] for k in ("dev", "live")}
    docs = re.search(r"^DOCS_RE='(.+)'$", (ROOT / ".github/scripts/docs-paths.sh").read_text(), re.M)[1]

    merged = []
    closed = pages("pulls?state=closed&sort=updated&direction=desc", lambda b: when(b[-1]["updated_at"]) < since)
    for p in closed:
        if not p["merged_at"] or when(p["merged_at"]) < since:
            continue
        commit = p["merge_commit_sha"]
        files = run("git", "diff", "--name-only", f"{commit}^1", commit).split("\n")
        if all(re.match(docs, f) for f in files if f):
            where = DOCS
        else:
            where = "on live" if on(commit, tips["live"]) else "on dev" if on(commit, tips["dev"]) else "not on dev yet"
        merged.append({"number": p["number"], "title": p["title"], "body": p["body"], "where": where})

    opened = []
    for row in pages("pulls?state=open"):
        p, sha = api(f"pulls/{row['number']}"), row["head"]["sha"]
        checks = api(f"commits/{sha}/check-runs?per_page=100")["check_runs"]
        pushed = api(f"commits/{sha}")["commit"]["committer"]["date"]
        opened.append({
            "number": p["number"], "title": p["title"], "body": p["body"], "draft": p["draft"], "labels": labels(p),
            "state": p["mergeable_state"], "auto": bool(p["auto_merge"]), "last": max(pushed, p["updated_at"]),
            "red": [c["name"] for c in checks if c["conclusion"] in ("failure", "timed_out")],
            "running": any(c["status"] != "completed" for c in checks),
        })

    issues = lambda path: [i for i in pages(path) if "pull_request" not in i]
    claimed = [{
        "number": i["number"], "title": i["title"], "labels": labels(i), "last": i["updated_at"],
        "comments": pages(f"issues/{i['number']}/comments?") if i["comments"] else [],
    } for i in issues("issues?state=open&labels=claim")]
    stamp = since.strftime("%Y-%m-%dT%H:%M:%SZ")
    new = [i for i in issues(f"issues?state=all&since={stamp}") if when(i["created_at"]) >= since]
    checks = api("actions/workflows/check.yml/runs?branch=main&per_page=1")["workflow_runs"]
    main = f"{checks[0]['conclusion'] or checks[0]['status']} on {checks[0]['head_sha'][:7]}" if checks else "none"
    return {"now": dt.datetime.now(dt.timezone.utc), "since": since, "still": still, "merged": merged, "open": opened,
            "claimed": claimed, "new": new, "main": main, "versions": versions}


# ---- self test ----


def selftest():
    now = when("2026-12-25T12:00:00Z")
    old, fresh = "2026-12-25T05:00:00Z", "2026-12-25T11:30:00Z"
    pull = lambda n, **k: {"number": n, "title": f"P{n}", "body": "", "draft": False, "labels": [], "state": "blocked",
                           "auto": False, "last": old, "red": [], "running": False, **k}
    issue = lambda n, **k: {"number": n, "title": f"I{n}", "labels": ["claim"], "last": old, "comments": [], **k}
    note = [{"body": "Where it stands: branch x, tests left"}, {"body": "thanks"}]
    text = report({
        "now": now, "since": when("2026-12-25T00:00:00Z"), "still": 3,
        "merged": [
            {"number": 1, "title": "P1", "where": "on dev", "body": "- **Not proven yet**: a real phone"},
            {"number": 2, "title": "P2", "where": "documents only", "body": "**Not proven:** nothing"},
        ],
        "open": [
            pull(3, state="dirty"), pull(4, state="dirty", last=fresh), pull(5, body="Closes #12"), pull(6, auto=True),
            pull(7, red=["check", "check"]), pull(8, labels=["on-hold"], draft=True), pull(9, running=True),
        ],
        "claimed": [issue(10, comments=note), issue(11, last=fresh), issue(12), issue(13), issue(14, labels=["on-hold"])],
        "new": [{"number": 20, "title": "I20", "state": "open"}, {"number": 21, "title": "I21", "state": "closed"}],
        "main": "success on abc", "versions": "Same version: yes.",
    })
    part = lambda head: text.split(f"## {head}\n")[1].split("\n\n")[0]
    cut, still_open = part("Looks cut off: check its thread, else start it again"), part("Still open")
    cases = {
        "counts": "2 merged, 5 on their way, 4 look cut off, 2 new issues (1 already closed)." in text,
        "a quiet claim shows where it stands": "#10 I10: quiet 7 h. branch x, tests left" in cut,
        "a quiet claim with no note says so": "#13 I13" in cut and "look for its branch" in cut,
        "a fresh claim is not cut off": "#11" not in text,
        "a claim with an open pull request is not cut off": "#12" not in text,
        "an issue on hold is not cut off": "#14" not in text,
        "a quiet conflict is cut off": "PR 3 P3: conflict with main, quiet 7 h" in cut,
        "a fresh conflict is its thread's": "PR 4 P4: conflict with main" in still_open,
        "a quiet red check is cut off": "PR 7 P7: red check: check, quiet" in cut,
        "a wait for review is never cut off": "PR 5 P5: waiting for review" in still_open,
        "an armed one says so": "PR 6 P6: passed review" in still_open,
        "on hold wins over draft": "PR 8 P8: on hold" in still_open,
        "running checks": "PR 9 P9: checks running" in still_open,
        "where a merge is": "On dev (1):\n- P1 (PR 1)\n- and 1 that change documents only" in part("Merged"),
        "not proven is quoted": "PR 1: a real phone" in text,
        "not proven: nothing is left out": "PR 2:" not in text,
        "a closed new issue is only counted": "#20" in text and "#21" not in text,
        "a heading's next line": stands([{"body": "### Where it stands\n\nhalf done"}]) == "half done",
        "Eastern time": "7:00 AM ET" in text or "UTC" in text,
    }
    bad = [name for name, good in cases.items() if not good]
    print(f"night report self test: {len(cases) - len(bad)} of {len(cases)} passed" + "".join(f"\nFAIL {b}" for b in bad))
    return 1 if bad else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--since", help="UTC time, such as 2026-12-25T03:00Z")
    parser.add_argument("--hours", type=float, default=12)
    parser.add_argument("--still", type=float, default=3, help="hours with no sign of life that count as cut off")
    parser.add_argument("--selftest", action="store_true")
    try:
        args = parser.parse_args()
        if args.selftest:
            return selftest()
        since = when(args.since) if args.since else dt.datetime.now(dt.timezone.utc) - dt.timedelta(hours=args.hours)
        if since.tzinfo is None:
            since = since.replace(tzinfo=dt.timezone.utc)
    except SystemExit as stop:
        return 64 if stop.code else 0
    except ValueError as wrong:
        print(f"night-report.py: {wrong}", file=sys.stderr)
        return 64
    try:
        print(report(gather(since, args.still)))
    except (RuntimeError, KeyError, TypeError, json.JSONDecodeError) as wrong:
        print(f"night-report.py: no report, GitHub or git could not be read: {wrong}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
