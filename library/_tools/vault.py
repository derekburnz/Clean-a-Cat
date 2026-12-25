#!/usr/bin/env python3
"""Keep the vault (library/vault/) current and check issues against it (issue 2918).

Commands (run from the repo root; the GitHub calls go through `gh api`, REST only, so a cloud thread can run it):

  python3 -I library/_tools/vault.py issue <N> [--post]
      Pick the vault checks and pages that fit issue N: the checks.md lines whose page covers the issue's area
      (the form's "### Area" field or its area label), plus any page whose `match` words appear in the issue.
      Then Derek's preference pages: the few every thread of that area reads, and the ones this issue's subject
      calls for (their `match` words are in the issue, or its Read first names them; issue 4078).
      Prints the comment. --post writes it as one comment on the issue, or edits the comment it left before.

  python3 -I library/_tools/vault.py checks <area> [<area> ...]
      Print only the checks.md lines for these areas (issue 4546), so a thread need not read the whole page: the
      lines of the sections for its kind of work, plus any line whose page covers the area. `qa` prints them all.
      No network.

  python3 -I library/_tools/vault.py nightly [--days N] [--write]
      Read the last N days (1) of GitHub: Review-QA CHANGES NEEDED verdicts on pull requests and the "Owner's words"
      of issues, plus the dated lines in the memory copy (library/memory/). Match each to a vault page.
      Prints a report. --write also applies what is certain: a matched verdict's PR number is added to that page's
      Seen line, and everything that needs a person's judgment (a verdict no page matches, a new owner's call) is
      written to library/vault/inbox.md for Review-QA to turn into pages or preference lines.

  python3 -I library/_tools/vault.py selftest
      Checks the matching on sample bodies, with no network.

A page takes part through its Obsidian properties (frontmatter): `areas` (area labels it covers, or `all`) and
`match` (lower-case words or phrases). Add both to a new page or the scripts never pick it.
On a preference page `areas` means "every thread of these areas reads it" (at most two pages an area, plus the
`all` page) and `match` holds the subject words that bring it in for any other issue.
Exit codes: 0 done, 1 GitHub could not be read, 64 bad usage. Template: yes (no game names in the code).
"""

from __future__ import annotations

import datetime as dt
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VAULT = ROOT / "library" / "vault"
MEMORY = ROOT / "library" / "memory"
REPO = os.environ.get("GITHUB_REPOSITORY", "derekburnz/Clean-a-Cat")
MARKER = "<!-- vault-check -->"
# A Review-QA verdict opens its comment with the words, in any of the wordings seen on pull requests: "Review-QA:
# CHANGES NEEDED", "**CHANGES NEEDED** at <sha>", "Review-QA: **CHANGES NEEDED**", "Review-QA, head <sha>: CHANGES
# NEEDED". An author's answer ("Fixed the CHANGES NEEDED at ...") and the vault comment do not open with them.
# Issue 4245: the first wording alone missed 32 of 47 verdicts in 13 days, so their reasons never reached a page.
VERDICT = re.compile(r"\A[\s*_`>]*(?:Review-QA\b[^\n.]{0,40}?)?[\s*_`]*CHANGES NEEDED\b")
AREAS = ["gameplay", "ui", "design", "tools", "model", "store-art", "vfx", "animation", "sound", "growth", "qa"]
# An area folder that holds several labels.
FOLDERS = {"motion-fx": {"vfx", "animation", "sound"}, "review-qa": {"qa"}, "sync": set()}
MOTION = {"vfx", "animation", "sound"}
# Which areas run a whole checks.md section, by the heading's first words. A section not named here goes to everyone,
# so a new one is never hidden.
SECTIONS = {
    "Code": {"gameplay", "ui"} | MOTION,
    "UI, effects": {"ui"} | MOTION,
    "Wash loop": {"gameplay", "model"} | MOTION,
    "Models": {"model", "store-art"},
    "Store": {"tools", "growth", "store-art"},
}
# Words that make an owner's quote sound like a lasting preference rather than a one-off ask.
LASTING = re.compile(r"\b(always|never|every time|stop|again|don'?t want|do not want|we want|i want|still|"
                     r"no more|from now on|should not|shouldn'?t|each time|any time|not like|looks? bad|feels?)\b", re.I)
# Report issues opened by workflows: never checked, never mined.
BOT_TITLES = {"Vault nightly update", "Nightly dev check is failing", "Monthly skills refresh"}


# ---------- the vault on disk ----------


def front(text: str) -> tuple[dict, str]:
    """The simple YAML frontmatter the vault uses: `key: value` and `key: [a, "b c"]` lines."""
    if not text.startswith("---\n"):
        return {}, text
    head, _, body = text[4:].partition("\n---\n")
    props: dict = {}
    for line in head.splitlines():
        key, sep, value = line.partition(":")
        if not sep:
            continue
        value = value.strip()
        if value.startswith("[") and value.endswith("]"):
            props[key.strip()] = [v.strip().strip('"').lower() for v in re.findall(r'"[^"]*"|[^,\[\]]+', value) if v.strip()]
        else:
            props[key.strip()] = value
    return props, body


def pages(kind: str) -> list[dict]:
    out = []
    for path in sorted((VAULT / kind).glob("*.md")):
        props, body = front(path.read_text(encoding="utf-8"))
        title = next((line[2:].strip() for line in body.splitlines() if line.startswith("# ")), path.stem)
        out.append({"name": path.stem, "path": path, "rel": f"{kind}/{path.name}", "title": title,
                    "areas": props.get("areas", []), "match": props.get("match", [])})
    return out


def check_lines() -> list[dict]:
    """Each checks.md line: section, text, strength (fail, should or none) and the recurring page it links."""
    lines, section = [], ""
    for line in (VAULT / "checks.md").read_text(encoding="utf-8").splitlines():
        if line.startswith("## "):
            section = line[3:].strip()
        elif line.startswith("- [ ]"):
            page = re.search(r"\(recurring/([a-z0-9-]+)\.md\)", line)
            strength = re.match(r"- \[ \] \*\*(fail|should)\*\*", line)
            lines.append({"section": section, "text": line[5:].strip(), "page": page.group(1) if page else "",
                          "strength": strength.group(1) if strength else ""})
    return lines


def covers(page_areas: list[str], areas: set[str]) -> bool:
    return "all" in page_areas or bool(areas & set(page_areas))


def checks_for(names: list[str]) -> list[dict]:
    """The checks.md lines a thread of these areas runs."""
    areas = set(names).union(*(FOLDERS.get(n, set()) for n in names))
    rec = {p["name"]: p for p in pages("recurring")}
    out = []
    for line in check_lines():
        section = next((who for start, who in SECTIONS.items() if line["section"].startswith(start)), None)
        page = rec.get(line["page"])
        if "qa" in areas or section is None or areas & section or (page and covers(page["areas"], areas)):
            out.append(line)
    return out


def checks_text(names: list[str]) -> str:
    out, section = [f"Vault checks for {', '.join(names)} (library/vault/checks.md; pages in library/vault/). "
                    "**fail**: a miss is CHANGES NEEDED. **should**: a should-fix. **note**: what not to ask for.\n"
                    "Your change also touches another area's files? Name that area too."], ""
    for line in checks_for(names):
        if line["section"] != section:
            section = line["section"]
            out.append(f"\n## {section}")
        out.append("- " + re.sub(r"\[[^\]]+\]\(((?:recurring|preferences)/[a-z0-9-]+)\.md\)", r"(\1)", line["text"]))
    return "\n".join(out)


def matched_words(page: dict, text: str) -> list[str]:
    low = text.lower()
    return [w for w in page["match"] if w and w in low]


def area_prefs(prefs: list[dict], areas: set[str]) -> list[dict]:
    """The preference pages every thread of these areas reads (the `all` page is named apart)."""
    return [p for p in prefs if "all" not in p["areas"] and covers(p["areas"], areas)]


# The form fields that say what an issue is about. Steps, Done means and How to check hold the same stock lines in
# every issue ("run prepush", "pictures in the shared folder"), so they say nothing about the subject.
SUBJECT_FIELDS = ["Goal", "What happened", "What should happen", "Where in the game", "Question",
                  "What the answer is for", "Owner's words", "Files"]


def subject_words(page: dict, text: str) -> list[str]:
    """The page's `match` words that stand as whole words in the text, with a plain ending allowed: "pet" is in
    "pets" and in "PetsWindow.luau", not in "petition"; "fuse" is in "fused", not in "refuses"."""
    low = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", text).lower()
    found = [w for w in page["match"]
             if w and re.search(rf"(?<![a-z]){re.escape(w)}(?:s|'s|es|d|ed|ing)?(?![a-z])", low)]
    kept: list[str] = []
    for w in sorted(found, key=len):  # "accessory" and "accessories", "town" and "town gift" count once
        if not any(w.startswith(k) or w[:6] == k[:6] for k in kept):
            kept.append(w)
    return kept


def subject_prefs(prefs: list[dict], areas: set[str], title: str, body: str) -> list[tuple[dict, list[str]]]:
    """The preference pages an issue calls for by its subject, among the pages its area does not read anyway:
    a page its Read first names, a page with a `match` word in the title, or a page with two or more different
    `match` words in the fields that say what the issue is about. One stray word in the body is not enough, or
    most issues would be told to read most pages again (tried on 52 issues, issue 4078)."""
    body = (body or "").replace("\r", "")
    named = field(body, "Read first").lower()
    about = "\n".join(field(body, heading) for heading in SUBJECT_FIELDS)
    out = []
    for p in prefs:
        if "all" in p["areas"] or covers(p["areas"], areas):
            continue
        in_title, in_body = subject_words(p, title), subject_words(p, about)
        if f"preferences/{p['name']}.md" in named:
            out.append((p, ["named in Read first"]))
        elif in_title:
            out.append((p, in_title))
        elif len(in_body) >= 2:
            out.append((p, in_body))
    return out


# ---------- GitHub ----------


def gh(path: str) -> list | dict:
    try:
        out = subprocess.run(["gh", "api", "-H", "Accept: application/vnd.github+json", path],
                             check=True, capture_output=True, text=True).stdout
    except (OSError, subprocess.CalledProcessError) as e:
        sys.stderr.write(f"vault: GitHub could not be read ({path}): {getattr(e, 'stderr', e)}\n")
        sys.exit(1)
    return json.loads(out or "null")


def gh_pages(path: str, limit: int = 10) -> list:
    """Page by page=N (gh --paginate can stop after one page)."""
    sep = "&" if "?" in path else "?"
    items: list = []
    for n in range(1, limit + 1):
        batch = gh(f"{path}{sep}per_page=100&page={n}")
        items += batch
        if len(batch) < 100:
            break
    return items


def gh_write(method: str, path: str, body: str) -> None:
    subprocess.run(["gh", "api", "-X", method, path, "-f", f"body={body}", "--silent"], check=True)


def field(body: str, heading: str) -> str:
    """The text under '### <heading>' in an issue form body, up to the next heading."""
    m = re.search(rf"^### {re.escape(heading)}\s*\n(.*?)(?=^### |\Z)", (body or "").replace("\r", ""), re.M | re.S)
    return m.group(1).strip() if m else ""


# ---------- issue check ----------


def issue_areas(issue: dict) -> set[str]:
    labels = {lb["name"] if isinstance(lb, dict) else lb for lb in issue.get("labels", [])}
    found = {a for a in AREAS if a in labels}
    form = field(issue.get("body") or "", "Area").lower()
    found |= {a for a in AREAS if re.search(rf"(?<![a-z-]){re.escape(a)}(?![a-z-])", form)}
    return found


def issue_comment(issue: dict) -> str:
    areas = issue_areas(issue)
    text = f"{issue.get('title', '')}\n{issue.get('body') or ''}"
    rec = {p["name"]: p for p in pages("recurring")}
    by_area, by_words = [], []
    for line in check_lines():
        page = rec.get(line["page"])
        if line["section"] == "Every PR" or not page:
            continue
        if covers(page["areas"], areas):
            by_area.append(line)
        elif words := matched_words(page, text):
            by_words.append((line, words))
    all_prefs = pages("preferences")
    prefs = area_prefs(all_prefs, areas)
    by_subject = subject_prefs(all_prefs, areas, issue.get("title", ""), issue.get("body") or "")
    blob = f"https://github.com/{REPO}/blob/main/library/vault"

    def link(rel: str, label: str) -> str:
        return f"[{label}]({blob}/{rel})"

    def show(line: dict) -> str:
        # checks.md links are relative to the vault; make them absolute for a comment.
        return "- " + re.sub(r"\]\((recurring/[a-z0-9-]+\.md)\)", lambda m: f"]({blob}/{m.group(1)})", line["text"])

    out = [MARKER, f"**Vault checks for this issue** (area: {', '.join(sorted(areas)) or 'not set'})", ""]
    if not areas:
        out.append("No area found in the form or the labels, so only the word matches are listed. Add the area.")
        out.append("")
    if by_area:
        out.append("Run these before the PR; Review-QA runs them on it (a **fail** miss is CHANGES NEEDED):")
        out += [show(line) for line in by_area]
        out.append("")
    if by_words:
        out.append("Words in this issue match these pages too:")
        out += [show(line) + f" (matched: {', '.join(words[:3])})" for line, words in by_words]
        out.append("")
    out.append(f"Plus the Every PR lines of {link('checks.md', 'checks.md')}.")
    if prefs:
        out.append("Derek's preferences for this work: " + ", ".join(link(p["rel"], p["name"]) for p in prefs)
                   + ", and " + link("preferences/talking-and-process.md", "talking-and-process") + ".")
    if by_subject:
        out.append("By this issue's subject, read these preference pages too: "
                   + ", ".join(link(p["rel"], p["name"]) + f" ({', '.join(words[:3]).strip()})"
                               for p, words in by_subject) + ".")
    out += ["", "_Vault check (issue 2918). It updates itself when the issue is edited._"]
    return "\n".join(out)


def cmd_issue(number: int, post: bool) -> None:
    issue = gh(f"repos/{REPO}/issues/{number}")
    if "pull_request" in issue or issue.get("title") in BOT_TITLES or issue.get("user", {}).get("type") == "Bot":
        print(f"vault: #{number} is a pull request or a report issue; skipped.")
        return
    body = issue_comment(issue)
    print(body)
    if not post:
        return
    mine = [c for c in gh_pages(f"repos/{REPO}/issues/{number}/comments", 3) if MARKER in (c.get("body") or "")]
    if mine and mine[0]["body"].strip() == body.strip():
        print("vault: comment already up to date.")
    elif mine:
        gh_write("PATCH", f"repos/{REPO}/issues/comments/{mine[0]['id']}", body)
        print("vault: comment updated.")
    else:
        gh_write("POST", f"repos/{REPO}/issues/{number}/comments", body)
        print("vault: comment posted.")


# ---------- nightly ----------


def seen_line(path: Path) -> str:
    m = re.search(r"^\*\*Seen:\*\*.*$", path.read_text(encoding="utf-8"), re.M)
    return m.group(0) if m else ""


def verdict_reason(body: str) -> str:
    """The 'To fix' sentence, or else the first sentence after the verdict line; one line, short."""
    text = body.replace("\r", "")
    m = re.search(r"To fix:?\s*(.+)", text)
    v = VERDICT.match(text)
    reason = m.group(1) if m else text[v.end():] if v else text
    # Drop what follows the words on the verdict line: the stars, "at <sha>", a "(head <sha>)" or "(Review-QA)".
    reason = re.sub(r"\A[\s*:,]*(?:at\s+`?[0-9a-f]{7,40}`?)?[\s*]*(?:\([^)\n]{0,60}\))?[\s*:,.]*", "", reason)
    reason = re.sub(r"\s+", " ", reason).strip()
    return reason[:220] + ("..." if len(reason) > 220 else "")


def in_vault(snippet: str) -> bool:
    key = re.sub(r"\W+", " ", snippet.lower()).strip()[:50]
    if len(key) < 12:
        return True
    corpus = " ".join(re.sub(r"\W+", " ", p.read_text(encoding="utf-8").lower()) for p in VAULT.rglob("*.md"))
    return key in corpus


def collect(days: int) -> dict:
    since = (dt.datetime.now(dt.timezone.utc) - dt.timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%SZ")
    rec = pages("recurring")
    prefs = pages("preferences")
    hits: dict[str, set[int]] = {}
    unmatched: list[tuple[int, str]] = []
    # A busy day has several hundred comments, so the page limit grows with the days asked for (issue 4245: ten
    # pages in all stopped a 13 day read after its first week).
    for c in gh_pages(f"repos/{REPO}/issues/comments?since={since}&sort=created&direction=asc", limit=10 * max(1, days)):
        body = c.get("body") or ""
        verdict = VERDICT.match(body)
        if not verdict:
            continue
        if (c.get("created_at") or "") < since:
            continue
        pr = int(c["issue_url"].rsplit("/", 1)[1])
        # Match on what must change: from "To fix" on, else everything after the verdict line (not the praise).
        fix = re.search(r"To fix", body)
        part = body[fix.start():] if fix else body[verdict.end():]
        names = [p["name"] for p in rec if matched_words(p, part)]
        for name in names:
            hits.setdefault(name, set()).add(pr)
        if not names:
            unmatched.append((pr, verdict_reason(body)))
    calls: list[tuple[int, str, str]] = []
    for issue in gh_pages(f"repos/{REPO}/issues?state=all&since={since}"):
        if "pull_request" in issue or issue.get("title") in BOT_TITLES or (issue.get("created_at") or "") < since:
            continue
        words = field(issue.get("body") or "", "Owner's words")
        quote = re.sub(r"\s+", " ", words).strip()
        # Only quoted words that sound like a lasting call, not a one-off task ask.
        if not quote.startswith('"') or not LASTING.search(quote) or in_vault(quote.strip('"')):
            continue
        # The page the call most likely belongs on: the one whose subject words the issue uses most, else the
        # first page its area reads.
        areas = issue_areas(issue)
        by_subject = subject_prefs(prefs, set(), issue.get("title", ""), issue.get("body") or "")
        by_subject.sort(key=lambda found: -len(found[1]))
        page = next((p["name"] for p, _ in by_subject), None) or next(
            (p["name"] for p in area_prefs(prefs, areas)), "talking-and-process")
        calls.append((issue["number"], quote[:300], page))
    memory: list[tuple[str, str]] = []
    today = dt.date.today()
    dates = {(today - dt.timedelta(days=d)).isoformat() for d in range(days + 1)}
    for path in sorted(MEMORY.glob("*.md")):
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith("- ") and any(d in line for d in dates) and "Derek" in line and not in_vault(line[2:]):
                memory.append((path.stem, re.sub(r"\s+", " ", line[2:])[:300]))
    new_hits = {}
    for p in rec:
        seen = seen_line(p["path"])
        fresh = sorted(n for n in hits.get(p["name"], set()) if not re.search(rf"\b{n}\b", seen))
        if fresh:
            new_hits[p["name"]] = fresh
    return {"since": since, "hits": new_hits, "unmatched": unmatched, "calls": calls, "memory": memory}


def report(found: dict) -> str:
    out = [f"Vault nightly report since {found['since']} (issue 2918).", ""]
    if found["hits"]:
        out.append("**Seen lines to extend** (a CHANGES NEEDED verdict matched the page):")
        out += [f"- `{name}`: PRs {', '.join(map(str, prs))}" for name, prs in sorted(found["hits"].items())]
        out.append("")
    if found["unmatched"]:
        out.append("**Verdicts no page matches** (a reason seen twice gets a new page and a checks line):")
        out += [f"- PR {pr}: {reason}" for pr, reason in found["unmatched"]]
        out.append("")
    if found["calls"]:
        out.append("**Owner's words not yet in the vault** (if lasting: the rule on the preferences page, his words on the history page of the same name):")
        out += [f"- Issue {n} -> `{page}`: {quote}" for n, quote, page in found["calls"]]
        out.append("")
    if found["memory"]:
        out.append("**Dated memory lines not yet in the vault** (memory copy, library/memory/):")
        out += [f"- `{name}`: {line}" for name, line in found["memory"]]
        out.append("")
    if len(out) == 2:
        out.append("Nothing new.")
    return "\n".join(out)


def write(found: dict) -> None:
    for name, prs in found["hits"].items():
        path = VAULT / "recurring" / f"{name}.md"
        text = path.read_text(encoding="utf-8")
        old = seen_line(path)
        if old:
            add = f" Nightly: PRs {', '.join(map(str, prs))} ({dt.date.today().isoformat()})."
            text = text.replace(old, old.rstrip() + add, 1)
            path.write_text(text, encoding="utf-8")
    inbox = VAULT / "inbox.md"
    head = inbox.read_text(encoding="utf-8").split("<!-- nightly -->")[0] if inbox.exists() else ""
    rest = report({**found, "hits": {}})
    inbox.write_text(head.rstrip() + "\n\n<!-- nightly -->\n" + rest + "\n", encoding="utf-8")


def cmd_nightly(days: int, do_write: bool) -> None:
    found = collect(days)
    print(report(found))
    if do_write:
        write(found)
        print(f"\nvault: wrote {len(found['hits'])} Seen line(s) and library/vault/inbox.md.")


# ---------- selftest ----------


def selftest() -> None:
    ui = {"title": "Pass card title cut off on iPhone 7", "labels": [{"name": "bug"}],
          "body": "### What happened\nThe title clips.\n\n### Area\nui\n"}
    model = {"title": "Bow floats off the cat", "labels": [{"name": "model"}], "body": "### Area\nmodel\n"}
    tools = {"title": "Add a sale-prices dry run", "labels": [], "body": "### Area\ntools\n\n### Goal\nput passes on sale"}
    none = {"title": "Something", "labels": [], "body": "no form"}
    a = issue_comment(ui)
    assert "phone-overlap-and-clipping" in a and "hud-clutter" in a and "floating-model-parts" not in a, a
    assert "ui-and-look" in a, a
    b = issue_comment(model)
    assert "floating-model-parts" in b and "blank-or-emoji-pictures" in b and "hud-clutter" not in b, b
    c = issue_comment(tools)
    assert "store-sale-mistakes" in c and "game-and-store" in c and "phone-overlap" not in c, c
    d = issue_comment(none)
    assert "No area found" in d, d
    # Preference pages (issue 4078): an area reads at most two pages by default (plus the `all` page); the others
    # come in by the issue's subject or when its Read first names them.
    assert "pets-and-crates" not in a and "By this issue's subject" not in a, a
    pets = {"title": "Fuse all leaves an empty slot", "labels": [{"name": "ui"}],
            "body": "### What happened\nThe Pets list keeps a hole after fusing.\n\n### Area\nui\n\n"
                    "### Look skills\nui-review\n\n### Read first\n`library/areas/ui/CONTEXT.md`\n"}
    e = issue_comment(pets)
    assert "By this issue's subject" in e and "pets-and-crates" in e and "tools-and-skills" not in e, e
    named = {"title": "Tidy a card", "labels": [], "body": "### Area\ntools\n\n### Read first\n"
             "`library/vault/preferences/world-and-town.md`\n"}
    assert "world-and-town.md) (named in Read first)" in issue_comment(named)
    word = {"match": ["pet", "fuse", "accessory", "accessories", "town", "town gift"]}
    assert subject_words(word, "A petition the watch refuses") == []
    assert subject_words(word, "PetsWindow.luau fused two accessories, an accessory") == ["pet", "fuse", "accessory"]
    assert subject_words(word, "the first town gift") == ["town"]
    stray = {"title": "Tidy a card", "labels": [], "body": "### Area\ntools\n\n### Goal\nOne crate line.\n\n"
             "### Steps\nPut pet and fuse pictures in the shared folder.\n"}
    assert "pets-and-crates" not in issue_comment(stray), "one word in the body, or words in Steps, are not a subject"
    prefs = pages("preferences")
    for p in prefs:
        assert "all" in p["areas"] or p["match"], f"{p['name']} has no match property"
    for area in AREAS:
        mine = [p["name"] for p in area_prefs(prefs, {area})]
        assert len(mine) <= 2, f"{area} reads {len(mine)} preference pages by default, at most 2: {mine}"
    assert issue_areas({"labels": [], "body": "### Area\nstore-art\n"}) == {"store-art"}
    # Verdict wordings (issue 4245): every one Review-QA has used opens a verdict; an answer to one does not.
    for opens in ("Review-QA: CHANGES NEEDED (head aa4d5db)\nOne fix.", "**Review-QA: CHANGES NEEDED** (9f33095)\n- x",
                  "**CHANGES NEEDED** at 4091a16\nCode passes.", "Review-QA: **CHANGES NEEDED** (store text)\nTwo.",
                  "Review-QA, head d7a1fe3c: CHANGES NEEDED, only for the merge."):
        assert VERDICT.match(opens), opens
    for other in ("Fixed the CHANGES NEEDED at d5.", "Review-QA: PASS at 1234567", "Run these before the PR; a "
                  "**fail** miss is CHANGES NEEDED", "- Verdict match `Review-QA:\\s*CHANGES NEEDED` fits"):
        assert not VERDICT.match(other), other
    assert verdict_reason("**CHANGES NEEDED** at 4091a167e9 (Review-QA)\nOne fix: close the switch.") == \
        "One fix: close the switch."
    for p in pages("recurring"):
        assert p["areas"] and p["match"], f"{p['name']} has no areas or match property"
    for line in check_lines():
        assert not line["page"] or (VAULT / "recurring" / f"{line['page']}.md").exists(), line
    # `checks <area>` (issue 4546): no line is lost to every area, and an area is spared the lines of other work.
    everything = [line["text"] for line in check_lines()]
    builders = [a for a in AREAS if a != "qa"]
    seen = {line["text"] for a in builders for line in checks_for([a])}
    assert all(t in seen for t in everything), [t for t in everything if t not in seen]
    assert [line["text"] for line in checks_for(["review-qa"])] == everything
    for start in SECTIONS:
        assert any(line["section"].startswith(start) for line in check_lines()), f"checks.md has no section {start}"
    ui_only = next(t for t in everything if "recurring/menus-not-filling-phone.md" in t)
    assert ui_only in [line["text"] for line in checks_for(["ui"])]
    assert ui_only not in [line["text"] for line in checks_for(["tools"])]
    assert checks_for(["motion-fx"]) == checks_for(["vfx", "animation", "sound"])
    print("vault selftest: PASS")


def main(argv: list[str]) -> None:
    if len(argv) >= 2 and argv[0] == "issue" and argv[1].isdigit():
        cmd_issue(int(argv[1]), "--post" in argv)
    elif argv[:1] == ["nightly"]:
        days = int(argv[argv.index("--days") + 1]) if "--days" in argv else 1
        cmd_nightly(days, "--write" in argv)
    elif len(argv) >= 2 and argv[0] == "checks" and all(a in AREAS or a in FOLDERS for a in argv[1:]):
        print(checks_text(argv[1:]))
    elif argv[:1] == ["selftest"]:
        selftest()
    else:
        sys.stderr.write(__doc__ or "")
        sys.exit(64)


if __name__ == "__main__":
    main(sys.argv[1:])
