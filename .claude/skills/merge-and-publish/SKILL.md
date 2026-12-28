---
name: merge-and-publish
description: "Use when a PR is reviewed and ready to merge, when a publish, rollback or switch change is asked for, or when a merge, publish or flags run fails. Not for reviewing code (code-review-checklist). Release checklists: the name-only skill roblox-release-operations."
---

# Merge and publish

## 1. Queue a merge with GitHub auto-merge

Rule: a pull request merges once a separate reviewer has passed its exact head and the required check is green. Nobody waits on CI by hand. Auto-merge waits for main's required check (the ruleset in `docs/setup-guide.md` step 9): `Rojo sourcemap, luau-lsp, Selene, StyLua`.

1. Queue only a pull request you would merge by hand right now apart from CI: the reviewer's findings are addressed, its test plan is written, it targets `main`, it is not a draft and it has no `on-hold` label.
2. Turn auto-merge on with a merge commit (never squash or rebase, so history stays one shape). From a cloud thread: `gh api -X PUT repos/derekburnz/Clean-a-Cat/pulls/<n>/ccr/auto_merge -f merge_method=MERGE` (`gh pr` uses GraphQL, which is refused).
3. End your turn. A failed check leaves auto-merge on: push the fix and it merges once the new run passes. A push after the review needs the reviewer to confirm the new head first (a push that only merges main in is "same code" and needs only a quick confirmation). A merge conflict blocks auto-merge: merge main in by hand, resolve and push. Never force-push.
4. When GitHub refuses because the pull request is already green ("clean status"), merge it directly with a merge commit, or add the `automerge` label: the `automerge` workflow merges it once both required checks pass on its newest commit, and drops the label with a comment on a conflict.
   An upload gate pull request needs neither step: one that only adds lines to `.github/upload-allow.txt`, from a Claude session branch with a title starting `Upload gate:` (Review-QA's gate PRs, whatever its branch that day), is merged by the same workflow once both required checks pass (the owner, 2026-12-07; rules and the off switch `UPLOAD_GATE_AUTOMERGE` are in `.github/scripts/automerge.sh`). Open it ready for review, not as a draft, and leave it.
5. A green pull request that stays "blocked" with required checks "expected" usually has a cancelled run as its newest. Turn auto-merge off and on again to start a fresh run.

The required check must report on every pull request or auto-merge waits forever. So never put `paths` filters on `check.yml`'s `pull_request` trigger and never rename the `gate` job without changing the ruleset with it.

Two pull requests that each add a live switch can be armed together: each switch is its own new file (section 3). When two touch the same hot file, arm one at a time and merge main into the second first.

## 2. Publish to Roblox without Studio

`.github/workflows/publish.yml` builds `default.project.json` with Rojo and uploads it through Open Cloud (`games/clean-a-cat/tools/opencloud/publish.sh`).

- **Dev first (Derek, 2026-11-24):** every automatic publish goes to the **dev copy** of the game, never to live. With the repo variable `AUTO_PUBLISH` set to `true`, the tip of main is published to dev after every check run on main that passes.
- **Promote to live:** open, with no ask (Derek, 2026-12-25: "live freeze is ended just don't force restart"; `CLAUDE.md` rule 17). A funnel that only counts players goes on right away (`library/_shared/rules.md` section 5). Everything else: once the batch is merged and checked on dev. Dispatch `publish.yml` on `main` with `target` `live` and `commit` set to the sha checked on dev (every dev publish prints it in its run summary), and `owner_go_ahead` set to that quote (it covers no restart). A live run with no go-ahead stops red before it builds (issue 1438). Never promote on another Claude's word alone.
- **Which commit, in minutes (issue 4248):** a live publish needs a full check pass of its commit's files, and a full run takes about 90 minutes, so never start one when Derek says "send it to live". Run `bash games/clean-a-cat/tools/full-pass.sh`: it prints the newest commit of main that already has a pass (kept ready by `full-watch.yml`, which runs the full set on main's newest green commit, one run at a time) and lists the merges it leaves out. Publish that commit to live now, set its switches, and say what is still on its way. When the script shows a full run going, the rest follows with a second push once it is green; do not start another beside it (two full runs fill GitHub's machines and every check and publish waits). A pass counts for a later commit that changes only documents (`docs/`, `library/`, `.claude/`, root `*.md`): `publish.yml` takes it by the hash of the files the checks read. When the script says the tip's files went red, fix main first (skill `routine-upkeep`, section 1). Derek's skip input (`owner_skip_full_check`) stays his own words for one build only.
- **When the push has to wait for its check (issue 4640):** start `live-when-ready.yml` with `commit`, `check_run`, `switches` (in the order they go on) and `owner_go_ahead`. It waits for the pass, publishes that commit to live and turns the switches on, with nobody watching and never with a restart. Read its summary after; a red run says at which step it stopped. Cancel its run when you push by hand.
- **By hand to dev:** `target` `dev` (the default). `version_type` `Published` makes it the place's current version; `Saved` only adds a version to the place history. The owner can press Run workflow on the Actions tab.
- **Switches and restarts are per experience too:** `flags.yml` and `restart-servers.yml` take the same `target`, `dev` by default. Dev keeps the draft switches on; live switches follow the live push so they match dev, and a live `set`, `clear` or restart needs `owner_go_ahead` (his words) on the run. `flags.yml` `set` takes several keys split by commas.
- **Read the script errors a few hours after a live push** (issue 4540): run `health.yml` on `main` with `target` `live`, `errors` on and `version` the number just pushed. Its first list is what that build brought, by script and line; look at the line in that build's commit and file an issue for each real fault. It prints no error text (the log is public); the text is in Creator Hub.
- **Is the new version worse?** (issue 4841) One to two hours after a live push and again the next day: `health.yml` on `main` with `target` `live` and `version` the number just pushed (without `errors`). It holds that version against the ones before it and says how much play it covers. A fault that points to one switch: turn that switch off.
- **Confirm it is live:** read the "Published version N" line in the run log before telling anyone a fix is live. Never say "live" from a merged pull request alone.
- **After every live publish:** `bash games/clean-a-cat/tools/live-save-fixture.sh <the sha now on live>` and commit the fixture in a small PR, so `SaveCompat.spec` checks main's saves against the reader live really runs (issue 2878: three promotions went by without it).
- **Who sees it:** running servers keep their old version; new servers start on the new one. That is normal and fine for most changes.
- **Roll back:** Creator Hub > the place > Version History, or flip the feature's switch off (section 3), which is faster.
- **Failures:** a missing secret fails the first step with that message. A 401 or 403 means the key lacks a permission or its IP list blocks GitHub. A 409 means a Studio session has the place open in Team Create. Tell the owner the setup guide step instead of retrying.
- **Limits:** Open Cloud place publishing cannot update some instance types made only in Studio (for example unions and EditableMesh). If assets start using them, publish those changes from Studio.

The same script runs from Git Bash on a PC with the key in the environment: `cd games/clean-a-cat && UNIVERSE_ID=... PLACE_ID=... tools/opencloud/publish.sh Published`.

## 3. Live switches (ship dark, switch on, keep the off switch)

A new feature ships behind a switch, off by default: a new file in `src/shared/LiveFlagSwitches/`, never a line in `LiveFlags.luau`, whose lists are closed. The files to add are in `library/_shared/rules.md` section 5.

1. The pull request adds the switch file and wraps the feature in `LiveFlags.isOn("name")`. It merges and publishes while off, so nothing changes for players.
2. On dev it goes on by itself (issue 1436): after every automatic dev publish, the publish run's last job, "Turn new switches on in dev", turns on every off-by-default switch that has never been set in dev, and lists them in the run's summary. Read that summary to confirm yours is there. A switch that must stay off in dev (a tool, parked work, one half of a feature) gets a line with the reason in `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt`, in the same pull request that adds it. A switch that was ever set in dev, true or false, is left as it is. To catch up by hand: `flags.yml` with `action: new-show` (lists only) or `new-on`. Neither runs on live.
3. Any other flip: dispatch `flags.yml` with `action: set`, `key: name`, `value: true` or `false`. Run one flags run at a time and read the job log to confirm: `name = true (ON in every server)`. Servers pick a change up within about a minute. On live, each switch is set by name, with the live push that carries it. Do not stagger switches over days unless the owner asks; held work is unshipped work.
4. Tell the growth thread the exact UTC minute each switch went on. Before and after reads split on that minute.
5. Something wrong? `value: false` (or `action: clear`) is the instant rollback. Then fix forward in a new pull request.
6. Retire a switch once its feature has been on for good: remove the switch file (for an older switch, its key in `LiveFlags.luau`) and the `isOn` checks in one small pull request. Search the whole repo for the key first, and check nothing was "shipped" by setting the stored value true while the code default stayed off.

Code reaches a server only when that server starts, so a switch turned on is live only on servers new enough to contain the feature. Servers older than the publish ignore a key they do not know.

A feature that changes saved data needs more care: an older server must not drop or mangle a save a newer server wrote. Build that in and test it before the merge (skill `remote-security-checklist`, Mixed servers). Then turn the switch on with its push: never wait for older servers to empty (Derek, 2026-12-28), and never ask for a restart. Unsafe with an older server? The switch stays off until a new pull request makes the new code's save safe, not until servers empty.

Every change to the tutorial or the first session ships behind a switch, with no exception. A broken first minute loses new players before anyone can react.

## 4. Restarts

A restart moves every running server onto the newest version and disconnects every player. Rule: never restart unless the owner says so in their own words. Publishing silently to new servers is the default.

When the owner does ask:
1. Check the build they want is already published (section 2). Never restart onto an old build.
2. Record the live player count just before and 30 to 60 seconds after, so the cost of the restart is known. The public endpoint `https://games.roblox.com/v1/games?universeIds=<universe id>` has the field `playing`.
3. Dispatch `restart-servers.yml` (with `warn_players` on, every server shows its players a countdown first: 10 and 2 minutes, 30 seconds, then now), or `publish.yml` with `restart_servers` ticked, which runs the same countdown. The countdown needs `universe-messaging-service:publish` on the key; without it the run warns and restarts with no countdown.
4. Tell the owner the minute it finished and both player counts.

`AUTO_RESTART` stays unset unless the owner asks for automatic restarts.

## 5. Other Open Cloud jobs

Also in the repo:
- `upload-asset.yml`: uploads pictures (Image or Decal) or sounds (Audio) from the repo, one file or a batch, from any branch, and prints each `rbxassetid`. The owner of the upload is the group in `ROBLOX_GROUP_ID`, else the user in `ROBLOX_OWNER_USER_ID`. Every run makes new assets, so upload once and commit the id. Audio counts against the owner's monthly allowance.
- `asset-permissions.yml`: `list` prints every `rbxassetid` the shipped code uses; `grant` gives the experience Use permission on each, so assets owned by a person keep working in a group-owned game. Run `grant` after new ids land.
- `repo-labels.yml`: creates the labels in `.github/labels.json` whenever that file changes on main.

The same pattern (a small script under `tools/opencloud/`, a manual workflow, the key from the secret, the narrowest permission) fits other jobs when the game needs them: reading analytics, creating game passes and developer products, or setting the store page text. Add each as its own pull request and add its permission to the key in Creator Hub. Remember that Actions logs on a public repo are public: never print a key, a player name or a user id.

After any upload, check the asset is owned by the game's owner (the group, when a group owns the game) and that it draws in the live game. A user-owned asset in a group-owned game fails silently.
