# Tools: CI, publish, switches, Open Cloud and the upload workflow

One job: fix or change one `tools` issue in the pipeline (`.github/`, `games/clean-a-cat/tools/`, `tools/opencloud/`, `rokit.toml`), or run a publish or switch job a thread asked for.

## Inputs
- Working: the issue, the failing run's job log and annotations.
- Derek's preferences, always: `library/vault/preferences/tools-and-skills.md`, `library/vault/preferences/game-and-store.md`. Also the pages this issue's Read first or its vault comment names (table: `library/vault/README.md`). A PR that goes against one is sent back.
- Reference, always: `library/_shared/tools.md` (every script, workflow and method; this area keeps it), skill `merge-and-publish`, `docs/setup-guide.md`, `library/_shared/ids-and-secrets.md`, the workflow files in `.github/workflows/`.
- Reference, by kind of work: release or rollback `roblox-release-operations`; tool setup `roblox-doctor`; Open Cloud details `roblox-dev-skill` references.

Do NOT load: gameplay code beyond what the workflow runs, other areas' folders.

## Owns
`.github/`, `games/clean-a-cat/tools/` (prepush, claim, Open Cloud, cloudcheck runner), `rokit.toml`, `library/_tools/`, `library/_shared/tools.md`, `library/_shared/skills.md` and `library/_shared/choices.md`.

## Process
1. A workflow change is a PR like any other, reviewed by Review-QA. Try a new workflow with a manual run on a branch before trusting it.
2. A new Open Cloud job: a small script under `tools/opencloud/`, a manual workflow, the key read from the secret, the narrowest scope. Derek adds scopes, secrets, variables and repo rules himself: put the exact clicks in an issue, and never ask for a key.
3. A new script, workflow, skill or method is done when it is routed: a row in `library/_shared/tools.md` (for a skill, `skills.md` and `.claude/skills/THIRD_PARTY.md`), and a line in the `CONTEXT.md` of each area that should use it, saying when. `prepush.sh` fails on a script or workflow with no row.
   - Add an outside skill the way the last section of `find-skills` says: read every file at a pinned commit and copy only that folder by hand, never with `npx skills add` or an installer.
   - Leave out anything that installs, calls out, needs a key or waits on a person.
4. A failed run: read the log first. 401 or 403 is the key's scope or IP list, 409 is Studio holding the place, a job dying in seconds is the account.

## May dispatch
- `publish.yml` {target, commit, owner_go_ahead}
- `flags.yml` {target, action set|show|compare|new-on, key, value}. `compare` only reads: switches that differ between dev and live.
- `badges.yml` {target, action list|keys|create|describe, owner_go_ahead}. `keys` only reads: which key holds the badge scope.
- `watch.yml` {days}, `full-watch.yml`, `nightly.yml`, `notify-key.yml`, `upload-asset.yml`, `asset-permissions.yml`, `archive-asset.yml`, `store-setup.yml`, `events.yml`, `feedback.yml`, `codes.yml`
- A live target carries Derek's standing words in `owner_go_ahead` (`rules.md` section 5). `restart-servers.yml` only with his own fresh words.

## Check
The workflow's own run on a branch is green; Review-QA PASS; the next real run after merge is green and did its job (read the job, not the badge).

## Known traps
- **The required check must always report.** Never add `paths` filters to the check workflow's PR trigger, never rename the gate job without changing the ruleset.
- **A live push never starts with a full check run** (issue 4248). `bash games/clean-a-cat/tools/full-pass.sh` names the newest main commit with a pass, and `full-watch.yml` keeps one coming.
  - Never start a second full run beside it: a full run is 30 jobs of about 40 GitHub runs at once, so main's check and the dev publish would wait.
  - The nightly and the rolling run take turns by themselves (issue 4329). One you start by hand does not.
- **After a live push, say the versions** with `bash games/clean-a-cat/tools/opencloud/versions.sh` (issue 4247); its first line goes in the end report. Never read the live commit off the run list: a run started by hand shows main's tip as its head sha.
- **A waiting publish can be cancelled by a newer waiting run** in the same concurrency group. Check the queue first.
- **Actions logs on a public repo are public,** hand runs too. Never print a key, player name, user id or player note.
- **Rokit's installer hits GitHub's API.** A workflow installs it with `games/clean-a-cat/tools/install-rokit.sh`, which signs in with the job's token and tries a refused download again (issue 4504).
- **Tool version bumps** (StyLua above all) reformat everything. One bump per PR, nothing else in it.
- **Roblox answers 5xx or "busy" now and then;** GitHub returns a single 503 now and then. Retry before concluding.
- **Since PR 1667 `check.yml` keeps a pass marker** per job and merge sha, so a second run of the same merge skips its steps.
- **The vault checks script** (`tools/vault-checks.sh`, issue 3257) fails a pull request on what it changes.
  - A change that is right all the same adds one line with its reason to `tools/vault-checks-allow.txt` in the same PR. Never loosen a rule to get one PR through.
  - A new rule needs a case in its `--selftest` and a replay over the last 100 merges with no red.
- **Context Mode (the plugin that hides long tool output) was tried and skipped** (issue 3267): it cuts every Read or output over 4 KB, our rule files and half the Luau files included. Reasons and what would change the call: [context-mode-trial.md](context-mode-trial.md).
- **An image gate PR merges itself on green checks** (PR 2013): a `claude/` branch, title starting `Upload gate:`, that only adds lines to `.github/upload-allow.txt`. Off: repo variable `UPLOAD_GATE_AUTOMERGE=false`.

## Files here
- `context-mode-trial.md`: why the Context Mode plugin was skipped (issue 3267).
- Every script, workflow and method is listed in `library/_shared/tools.md`, not here.
