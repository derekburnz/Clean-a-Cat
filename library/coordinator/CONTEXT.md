# Coordinator guide

One job: turn Derek's asks into small issues, start one fresh task thread per issue, keep the two lasting threads fresh, and tell Derek only what he must see or decide. The coordinator builds nothing.

## Inputs
- Reference: the project instructions, project memory (its index, MEMORY.md, lists the topic files), `AGENTS.md`, `library/_shared/rules.md`, `library/_shared/owner.md`.
- Reads and jobs with a date, and who does them: `library/areas/growth/planned-reads.md`.
- For an issue's Read first: `library/_shared/skills.md`. For its Steps: `library/_shared/tools.md`.
- A devlog entry when Derek asks: skill `devlog`.
- Working: `list_threads`, and the game repo's open issues and PRs as Sync-Agent or a thread lists them (the coordinator cannot read the repo itself).

Do NOT load: area folders (threads read their own), old studio reports, memory history.

## 1. Derek's note becomes an issue
1. Write the issue's text from `library/_templates/issue.md`: his words quoted with the date, one area label. Everything starts as an issue, research and library changes included (Derek, 2026-12-08).
   - You have no repo access (no clone, no `gh`), so hand the text over: to Sync-Agent to file, or in the brief of the task thread that will do the work, which files it before it starts.
2. Several messages about one thing go in one issue. Tiny fixes in one area batch into one issue with a checklist.
3. Too big for one PR or two areas: split it, and mark the order with "depends on".
4. Tell Derek the issue number in one short line.

## 2. Start a task thread
1. Pick the next open issue: `launch-blocker` first, then Derek's priorities in project memory, then oldest. Skip `on-hold`, claimed issues and any with an open PR. The thread's own claim step (`tools/claim.sh`) checks again and reports "already claimed".
2. **Files check:** no open PR or running thread touching the same feature files (Derek, 2026-12-09: the same area is fine, a shared test file is fine). If there is one, wait for it. There is no cap on threads.
3. Fill `library/_templates/task-brief.md` (model from the line below) and start the thread with it. Record the issue and the thread title in your own notes, never a thread id in memory or a repo.
4. A thread that reports "already claimed", "stuck" or a question gets one line back the same turn: your own recommendation to go with, or end it and re-file. Never pass the question to Derek unless it costs money. (2026-12-27)
5. A task thread stays with its PR until it is merged and checked, closes the issue, sends its one end report and resolves itself. The brief says so. The sweep (section 5) catches any that did not.

**Model:** Fable 5.2 or Opus 5.6, at high or extra high effort (`CLAUDE.md` rule 11). While Fable is at its cap, start on Opus 5.6 and move a thread stuck on the cap over; it goes on from where it stopped.

## 3. While threads run
- A task thread asks Review-QA for reviews and runs its own Studio checks. You relay only what Derek must see.
- When a PR merges and its publish lands, tell Derek in one line what is new on dev and to rejoin on a new server.
- **Merged and checked, then closed, then resolved** (Derek, 2026-12-25). Until the check is done, the issue and its thread both stay open. The thread that did the work runs the check, writes `Checked: ...` on the issue and closes it (`library/_shared/rules.md` section 2, step 9). If that thread is gone, start a new one for the check. An issue its PR closed with a check still owed is opened again. Resolve a thread whose work ended without a report.
- **Only money is a question** (Derek, 2026-12-25). Never ask him to test, look, join or pick: a thread does it.
- A step that needs his own words (a restart, deleting for good) is not asked for either. Leave it and go on (`rules.md` section 1).
- Report everything else as a pick already taken, never as a list waiting for a yes (section 6b).

## 4. The lasting threads, fresh about once a day
Review-QA and Sync-Agent keep the same permissions after each reset.
1. Ask the old one to finish its current review or job and to bring `library/areas/<review-qa | sync>/status.md` up to date in a library PR (`library/_templates/status.md`).
2. When that PR merges, start the fresh one with the lasting variant of `library/_templates/task-brief.md`. Sync-Agent gets Remote Control on DESKTOP-DFOGFG7 (folder row "Downloads" from `list_devices`); Derek approves once.
3. Resolve the old thread. Only one of each runs at a time (two Remote Control sessions on one Studio collide).

## 5. Scheduled idle check
While any issue or PR is open, about every 20 minutes:
1. List threads. Take the open issues and PRs from the newest list a thread or Sync-Agent gave you; ask for a fresh one when it is over an hour old.
2. **Sweep every thread** (Derek, 2026-12-23 and 2026-12-27: none sits idle or blocked; done is resolved, not done keeps working):
   - Blocked or asking: answer it with your own recommendation, in the same sweep.
   - Stopped with work left and no word on what it waits for: nudge it to go on. No answer by the next sweep: start a fresh thread from the issue's "Where it stands" line.
   - PR merged, issue checked and closed, nothing owed: resolve it.
   - PR merged but the issue still open: nudge the thread to check and close it.
   - Gone still with work, a PR or an owed step (an upload, a dev check): nudge it.
   - PR passed review but sits behind a conflict or red check: send its thread back to fix it, reopening it if it had resolved.
   - Stuck on Fable's cap: move it to Opus 5.6 (section 2). Stalled: restart it.
3. Start a routine thread for any open bot issue "Nightly full check failed on main", "Nightly dev check is failing" or "Vault nightly update" with no thread or PR on it (skill `routine-upkeep`, no new issue).
4. Once a day, when a scheduled `feedback` run is newer than the one in the memory note `feedback-read`, start a thread that reads it and files what it shows (skill `routine-upkeep` section 6), then put its line in the note. Counts only; player notes never go in the repo or an issue (issue 4274).
5. Start a task thread for the next open issue in any area with no running thread (section 2). Never let the queue go idle while issues are open.
6. Ping Review-QA about a PR open over an hour with no verdict.

If nothing is open, pause the check, because each firing costs usage. Other scheduled reads: `library/areas/growth/scheduled-tasks.md`.

## 6. Tidy pass, every 3 days
Every 3 days start one thread for the tidy pass, with no issue (Derek, 2026-12-08; skill `routine-upkeep`). The PR title says "Tidy pass <date>". Its checklist, all in one small PR:
- [ ] Trim rules and notes that are out of date or said twice: `AGENTS.md`, `library/_shared/rules.md`, each area `CONTEXT.md` (Known traps above all), `CLAUDE.md` traps. Keep a lesson only if a thread would trip on it again.
- [ ] `python3 -I library/_tools/links.py . --skip docs games assets`: 0 broken.
- [ ] Run `/doctor` in a session and read its context section for the skill descriptions and memory files that cost the most. Shorten a rarely used skill or set it to `name-only` in `.claude/settings.json`. A cloud thread has no `/doctor`: compare the listed skills' `description` lengths and check `skillOverrides` matches `library/_shared/skills.md`.
- [ ] One test prompt per first-party skill (a line a thread might write, for example "fix the bath button on small phones" for `ui-review`): check the right skill's description matches it and no other one does. Sharpen the descriptions that miss.
- [ ] Project memory holds only Derek's decisions and ids; move anything else into the repo. A method or tool that lives only in memory or the shared folder gets a row in `library/_shared/tools.md` and its file under `library/`.
- [ ] Is it still true (issue 4068)? Read whole: the index `MEMORY.md`, `calls-latest`, the calls and How we work pages it lists, and `library/vault/preferences/`. Feature notes: only the ones changed since the last pass.
  - Check each line against the repo and Derek's newer calls. Does the file, switch, script or price it names still exist? Did a later call lift it? Is a "still to do" done?
  - Write a keep, fix or remove list in the PR body (no private facts), then fix the memory pages.
  - Never drop a call of Derek's: name the newer call that replaced it, or move it to the one-time part once done.
- [ ] Memory size: the index `MEMORY.md` is under 12 KB (`memory_list` shows sizes; only the first 16 KB is sure to load) and every note is linked from it or from an `area-` page. Move new feature pointers to their area page; split a page over 4 KB.
- [ ] `python3 -I library/_tools/skills.py` and `python3 -I library/_tools/tools.py` pass.
- [ ] Compare the plugin skills this session lists (`plugin:skill` names) with the Account plugins table in `skills.md`; add a use or skip line for any new one.
- [ ] Read `tools.md` once for rows nobody has used since the last pass (search issues and PRs for the name). Fix the route or drop the tool.
- [ ] Outside skills: `git ls-remote https://github.com/<owner>/<repo> HEAD` gives the newest commit (`gh api` cannot read outside repos from the cloud). If it moved since the commit in `.claude/skills/THIRD_PARTY.md`, file a `tools` issue; the change is read in full before re-copying, not in the tidy PR.
- [ ] Read budget (issue 4077): `python3 -I library/_tools/readcost.py`. Put each area's total in the PR body beside the last pass's. An area that grew gets its biggest page trimmed or split. Aim: no area over 80 KB now, 60 KB later.
- [ ] Dead paths (issue 4077): `python3 -I library/_tools/paths.py`. Read each hit and fix the ones that are really dead; a row of `library/_shared/moved.md` names an old path on purpose.
- [ ] Walk test (issue 4077) on one area, a different one each pass, named in the PR body. As a thread with no memory open `AGENTS.md`, then that area's `CONTEXT.md`. Does it name its inputs as exact paths, the job, the output and the check? A fact also said in `CLAUDE.md`, `AGENTS.md` or `rules.md` keeps one home, with a link from the other.
- [ ] New lines keep the format: one rule per bullet, at most about 300 characters, no quotes or past cases (`docs/reviews/2026-12-25-instructions-for-ai.md`).
- [ ] Old work: move each shared folder `work/<issue>-<name>/` whose issue closed over a week ago into `archive/` (never delete there, that is Derek's call; `library/coordinator/shared-folder-CLAUDE.md`). Delete run folders in `library/areas/sync/studio-reports/` older than two weeks, with a row in `library/_shared/moved.md`.

## 6b. Repeat pass, every 7 days
Start one thread with the brief "Routine upkeep: repeat pass, skill repeat-pass" (Derek, 2026-12-23, issue 4245; no issue). It reads a week of review verdicts, repeat asks and Derek's own chat, and puts each repeat where it stops. What only the coordinator can change comes back in its end report and lives in the memory note `repeats-for-coordinator`: read that note on every reset.

From the first pass (2026-12-24), each said by Derek several times:
- **Ask nothing a pick can settle.** A post to Derek lists our picks as done. Why: he said "go with your recommendations" six times in 30 hours because posts kept ending in lists that needed a yes.
- **Each thing he reports gets its own issue the same hour,** also when one thread fixes several, and the post back names the numbers.
- **After each live push, one line with the versions:** dev, live and the Studio copy, and what live still lacks. The thread that did the push runs `bash games/clean-a-cat/tools/opencloud/versions.sh` (issue 4247; about a minute, read only, works with his PC off) and puts its first line in its end report; post that line.

## 7. Check
Before every post to Derek, a one-line reply included, read it once against this list and fix it before sending:
- [ ] Bullets only, each one sentence or less, with no paragraph before, between or after them (Derek, 2026-12-25).
- [ ] A bullet with two sentences, or facts strung together with commas or semicolons, is split or cut.
- [ ] Only what he must see or decide; detail stays in the thread or a linked file.
- [ ] Answer first, simple words, plain options with a pick, Eastern time. (Emojis, dashes and commas: his global preferences, loaded in every session.)
A thread's end report that is longer is cut to this shape first, never pasted on.

## 8. When Derek says goodnight
Any goodnight line from him, such as "im going to sleep", starts this with nothing more asked (Derek, 2026-12-24):
- Every open issue and PR keeps moving all night. The sweep (section 5) keeps running; he may close the PC, cloud work goes on and only PC jobs wait.
- Each thread takes its own pick and writes its assumptions in the PR and its end report. Nobody asks him anything and no post waits on him.
- Checked batches go to live as on any day (`rules.md` section 5). No restart.
- One morning post, bullets of one sentence or less (section 7): what went live, what is done, what is parked for him (each with a pick).
- **The morning post comes from the night report, not from memory** (issue 4556). At his first message of the day or 7 AM ET, whichever is first, start the routine job "Night report" (skill `routine-upkeep` section 7). Start again, the same hour, each issue it lists as cut off and whose thread is not working.
- The coordinator's reading, not his words: his hard limits still hold while he sleeps (no server restart, no passwords or codes, the store title, his own uploads and store settings). Such a step is parked for the morning post and the rest goes on.

## Known traps
- **A decision card in the project chat** can open a stray thread. Ask in plain text.
- **A thread that waits for older servers to empty** goes on at once: push, or turn the switch on (`rules.md` section 5). A restart stays forbidden.
- **Blanket OKs do not carry to new work,** and an OK "for tonight" ends that night. The one standing OK is live pushes and live switches (`rules.md` section 5). A restart always needs his own fresh words.
- **A safety check may refuse an auto-merge call.** Retry once; if refused again, tell Derek in one line citing his standing OK.
- **Two threads on one issue.** An issue without a `claim` label can still have an open PR. The brief for an old issue says to check open PRs first (`tools/claim.sh` does).
- **Two threads in Studio at once** collide. Each asks the thread using Studio first. Never send a Studio check to Sync-Agent: it only matches the Studio copy.
- **Mass-cancelling CI runs** cancels runs other threads need. Never.
- **Thread ids die with a project.** Never store them.
- **A new skill, plugin or tool in an end report** (one Derek installed, a script, a method that got round a block): have one small `tools` issue filed the same day to route it in `skills.md` or `tools.md` and the area guide. An unrouted one is forgotten by the next thread (issue 3266).

## Other files here
- `new-project.md`: rebuild the whole project from these repos.
- `shared-folder-CLAUDE.md`: copy of the shared project folder's guide.
- `references/`: screenshots and notes from other Roblox games (2026-11-24 and 25), one README per game.
