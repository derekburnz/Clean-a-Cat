---
name: routine-upkeep
description: "Use when the nightly full check, the nightly dev check or the vault nightly update needs doing, or for the tidy pass or the weekly repeat pass: the steps to clear each one directly, with no new issue and no sign-off from Derek. Not for feature work or bugs Derek reports (those start as issues)."
---

# Routine upkeep: clear it, no new issue

Derek, 2026-12-17: "Those ones should also be just saved into memory slash instructions so that we don't have to keep making issues to do them ... so that they do it with no oversight and don't have to create issues for each time."

The jobs below are the **standing exception** to "every piece of work starts as an issue" (`CLAUDE.md` rule 15). Nobody files an issue for them, nobody waits for Derek, and nobody asks Sync-Agent to triage them. Where a workflow opens its own tracking issue by itself (the first three), that bot issue is the tracker: the fixing PR says `Closes #<that issue>`, and no claim is needed. Every other rule still holds: one PR, Review-QA for anything that is not plain documents, the gate passes, switches for new features, no live publish or restart without Derek's words.

**Who starts it.** The coordinator starts one task thread for each routine job it sees on its regular check (a bot issue below is open, or the tidy pass is due), with the brief "Routine upkeep: <job>, skill routine-upkeep". Any thread that runs into one with nothing else to do may take it. Before starting, search open PRs for the bot issue's number: never two threads on one job.

**Report.** Only the thread's normal one-line end report. Nothing goes to Derek unless a fix needs his call (a real look change, a price, live).

## 1. Nightly full check failed on main
Signal: issue "Nightly full check failed on main" (label `qa`, filed by `check.yml`'s last job), or a red scheduled or by-hand `check` run on main. Area ui (the UI gate) or tools (line or map check); model per `library/coordinator/CONTEXT.md`.
1. Newest full run on main: `gh api "repos/derekburnz/Clean-a-Cat/actions/workflows/check.yml/runs?per_page=10" --jq '.workflow_runs[] | [.id,.event,.head_sha[0:8],.status,.conclusion] | @tsv'` (events `schedule` and `workflow_dispatch` run the full set). If a newer full run on main is green, comment that on the issue and close it.
2. Findings of every red job: `for j in $(gh api "repos/derekburnz/Clean-a-Cat/actions/runs/<run>/jobs?per_page=50" --jq '.jobs[] | select(.conclusion=="failure") | .id'); do gh api repos/derekburnz/Clean-a-Cat/actions/jobs/$j/logs | cut -c30- | grep -E "^  [a-z0-9]+ [A-Za-z]+ " | sort -u; done`
3. Open PRs that already touch those scenes or modules: leave those findings to them.
4. Reproduce each scene: `node uigate.mjs --sizes <size> --scene <Scene>` in `games/clean-a-cat/tools/cloudcheck` (cached tools on PATH). It fails alone: a real fault, fix the UI module. It passes alone: state left by an earlier scene. Every size runs in parts (8 for a size ending in `dev`, 2 for the others): `node uigate.mjs --names --plan | grep -P '^<size>\t.*\t<Scene>$'` says which part holds the scene, and `--sizes <size> --parts <k>` runs that part as GitHub does (10 to 30 minutes, run it in the background and wait in the same turn). `--scene <Earlier>,<Scene>` runs just those in list order.
5. Fix the cause: the UI module when players could hit it too (a switch turned on with a window open, a row wider than a narrow window), else the scene's `close` putting state back. Never refresh a baseline to hide a fault; a baseline refresh is only for a look change someone asked for, named in the PR.
6. Quick `prepush.sh`, plus each fixed scene at every gated size: `node uigate.mjs --sizes $(node uigate.mjs --gated --list | paste -sd,) --scene <Scene>`; say so on the PR. Once it merges, `full-watch.yml` starts the full check on the new main by itself (issue 4248; `bash games/clean-a-cat/tools/full-pass.sh` shows the run and the newest pass). Start `check.yml` by hand with `commit` only when that script shows no run going.

## 2. Nightly dev check is failing
Signal: issue "Nightly dev check is failing" (labels `qa`, `tools`, filed by `nightly.yml`; it closes itself when a night passes). Area gameplay (a module or service error) or tools (key, ids, the workflow). Read the run summary: step 1 is a module that does not load, step 2 a service that errors at start. Fix in a PR that says `Closes #N`, or, for an Open Cloud outage (HTTP 5xx), rerun once: `gh api -X POST repos/derekburnz/Clean-a-Cat/actions/runs/<id>/rerun-failed-jobs`.

## 3. Vault nightly update
Signal: issue "Vault nightly update" (label `qa`, filed or commented by `vault-nightly.yml`). Review-QA does it in its next status PR; any idle thread may when Review-QA is busy.
1. `python3 -I library/_tools/vault.py nightly --days <days since the issue opened> --write`: it extends the Seen lines and rewrites `library/vault/inbox.md`.
2. Sort the inbox (rules at its top). For each owner's line, `grep -l <issue number>` and the topic in `library/vault/preferences/` first: most calls already have a line. A lasting call not there gets one dated line `(date, issue N)` on its page; keep each page under 4 KB. A verdict reason seen twice gets a recurring page and a `checks.md` line; a one-off and the dated memory lines (memory keeps those) are dropped.
3. Empty the inbox below `<!-- nightly -->` (keep the marker), quick `prepush.sh`, one documents PR "Closes #N". Plain vault pages take the quick documents path and merge by themselves.

## 4. Tidy pass, every 3 days
The checklist in `library/coordinator/CONTEXT.md` section 6, as one small PR. No issue: the PR title says "Tidy pass <date>".

## 5. Repeat pass, every 7 days
The steps in skill `repeat-pass`, as one PR titled "Repeat pass <date>" with its write up in `docs/reviews/`. No issue for the pass itself; the follow-up issues it files are normal issues. Derek, 2026-12-23: "mini recursive improvement is what we are tryna implement (maybe make a skill for this and instruction/memory to repeat it)". Due when the newest `docs/reviews/*-repeat-pass.md` is over a week old.

## Adding a job here
A job is routine when it recurs on a schedule or from a bot, its steps are the same each time and it needs no call from Derek. Add it as a section in a small PR and say so in the end report so the coordinator updates project memory. Anything Derek reports himself is never routine: it starts as an issue.
