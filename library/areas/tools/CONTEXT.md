# Tools: CI, publish, switches, Open Cloud and the upload workflow

One job: fix or change one `tools` issue in the pipeline (`.github/`, `games/clean-a-cat/tools/`, `tools/opencloud/`, `rokit.toml`), or run a publish or switch job a thread asked for.

## Inputs
- Working: the issue, the failing run's job log and annotations.
- Derek's preferences, always (his dated calls; Review-QA sends back a PR that goes against one): `library/vault/preferences/tools-and-skills.md`, `library/vault/preferences/game-and-store.md`. Every other page by subject (issue 4078): the ones this issue's Read first names or the vault comment on it lists; table in `library/vault/README.md`.
- Reference, always: `library/_shared/tools.md` (every script, workflow and method with when to use it; this area keeps it), skill `merge-and-publish`, the game repo's `docs/setup-guide.md`, `library/_shared/ids-and-secrets.md`, the workflow files in `.github/workflows/`.
- Reference, by kind of work: release or rollback `roblox-release-operations`; tool setup `roblox-doctor`; Open Cloud details `roblox-dev-skill` references.

Do NOT load: gameplay code beyond what the workflow runs, other areas' folders.

## Owns
`.github/`, `games/clean-a-cat/tools/` (prepush, claim, Open Cloud, cloudcheck runner), `rokit.toml`, `library/_tools/`, `library/_shared/tools.md`, `library/_shared/skills.md` and `library/_shared/choices.md`.

## Process
1. A workflow change is a PR like any other, reviewed by Review-QA. Try a new workflow with a manual run on a branch before trusting it.
2. A new Open Cloud job: a small script under `tools/opencloud/`, a manual workflow, the key read from the secret, the narrowest scope. Derek adds scopes, secrets, variables and repo rules himself: give him exact clicks in an issue that says Derek does it, never ask for a key.
3. A new script, workflow, skill or method is not done until it is routed: a row in `library/_shared/tools.md` (or `skills.md` and `.claude/skills/THIRD_PARTY.md` for a skill), and a line in the `CONTEXT.md` of each area that should use it saying when. `prepush.sh` fails on a script or workflow with no row. An outside skill a thread found with `find-skills` is added the way that skill's last section says: read every file at a pinned commit, copy only that folder by hand (never `npx skills add` or an installer), leave out anything that installs, calls out, needs a key or waits on a person.
4. A failed run: read the log first. 401 or 403 is the key's scope or IP list, 409 is Studio holding the place, a job dying in seconds is the account.

## May dispatch
`publish.yml` {target, commit, owner_go_ahead}, `flags.yml` {target, action set|show|compare|new-on, key, value} (compare is read only: switches that differ between dev and live), `watch.yml` {days}, `full-watch.yml`, `nightly.yml`, `notify-key.yml`, `upload-asset.yml`, `asset-permissions.yml`, `archive-asset.yml`, `store-setup.yml`, `events.yml`, `feedback.yml`, `codes.yml`, `badges.yml` {target, action list|keys|create|describe, owner_go_ahead} (keys is read only: which key holds the badge scope). Live targets carry Derek's standing words in `owner_go_ahead` (`rules.md` section 5); `restart-servers.yml` only with his own fresh words.

## Check
The workflow's own run on a branch is green; Review-QA PASS; the next real run after merge is green and did its job (read the job, not the badge).

## Known traps
- **The required check must always report.** Never add `paths` filters to the check workflow's PR trigger, never rename the gate job without changing the ruleset.
- **A live push never starts with a full check run** (issue 4248). `bash games/clean-a-cat/tools/full-pass.sh` names the newest main commit with a pass; `full-watch.yml` keeps one coming, one full run at a time. A second full run beside it fills GitHub's machines (about 40 jobs at once, a full run is 30), and then main's own check and the dev publish wait and dev falls behind. The nightly and the rolling run take turns by themselves (issue 4329); one you start by hand does not.
- **After a live push, say the versions** with `bash games/clean-a-cat/tools/opencloud/versions.sh` (issue 4247): its first line goes in the end report. A publish run started by hand shows main's tip as its head sha, so never read the live commit off the run list; the script reads it from the build job's log.
- **A waiting publish can be cancelled by a newer waiting run** in the same concurrency group. Check the queue first.
- **Actions logs on a public repo are public,** hand runs too. Never print a key, player name, user id or player note.
- **Rokit's installer hits GitHub's API.** A workflow installs it with `games/clean-a-cat/tools/install-rokit.sh`, which signs in with the job's token and tries a refused download again (issue 4504).
- **Tool version bumps** (StyLua above all) reformat everything. One bump per PR, nothing else in it.
- **Roblox answers 5xx or "busy" now and then;** GitHub returns a single 503 now and then. Retry before concluding.
- **Since PR 1667 `check.yml` keeps a pass marker** per job and merge sha, so a second run of the same merge skips its steps.
- **The vault checks script** (`tools/vault-checks.sh`, issue 3257) fails a pull request on what it changes. A change that is right all the same adds one line with its reason to `tools/vault-checks-allow.txt` in the same PR; never loosen a rule to get one PR through. A new rule needs a case in its `--selftest` and a replay over the last 100 merges showing no red.
- **Context Mode (the plugin that hides long tool output) was tried and skipped** (issue 3267): it cuts every Read or output over 4 KB, our rule files and half the Luau files included. Reasons and what would change the call: [context-mode-trial.md](context-mode-trial.md).
- **Since PR 2013** an image gate PR (a `claude/` branch, title starting `Upload gate:`; `UPLOAD_GATE_BRANCH` is no longer read) that only adds lines to `.github/upload-allow.txt` merges itself on green checks (off: repo variable `UPLOAD_GATE_AUTOMERGE=false`).

## Files here
- `context-mode-trial.md`: why the Context Mode plugin was skipped (issue 3267).
- Every script, workflow and method is listed in `library/_shared/tools.md`, not here.
