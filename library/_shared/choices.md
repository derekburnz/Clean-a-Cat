# Choices in this repo

What is set up this way on purpose, one line each, so a reader does not "fix" it. The reasons and dates are in `docs/decisions.md`; the rules are in `CLAUDE.md`, `AGENTS.md` and `library/_shared/rules.md`. This repo began from the Game-Template starter; the template's own choices live in that repo.

## Repo and tools
- One game, `games/clean-a-cat/`, synced by Rojo. Code lives in files; Studio holds the world only.
- `rokit.toml` pins every tool, and CI and `prepush.sh` use those exact versions. StyLua is held at 2.1.0: a formatter bump reformats code, so it gets its own PR. Any tool bump is a PR with nothing else in it.
- Every text file checks out with Unix line endings (`.gitattributes`), Windows included, because StyLua and the gate compare bytes.
- The repo is public: no secrets, player names, user ids or sales numbers. Keys are GitHub secrets; ids are repo variables.
- Big library videos and pictures live on the `library-media` release, not in git (`library/_shared/media.md`).
- The repo root holds `CLAUDE.md`, `AGENTS.md`, `README.md` and `LICENSE` only, and the top of `library/` holds `CLAUDE.md` and folders only (Derek, 2026-12-22, issue 4073). A new page goes in the folder for its subject.
- Obsidian settings (`.obsidian/`) stay local; the vault itself (`library/vault/`) is tracked.

## Code
- Small starter modules, not a framework: `NetService` (remotes, rate limits), `Guard` (argument checks), `DataService` on a vendored ProfileStore (session-locked saves), `SaveSchema` (save shape and migrations), `Telemetry` with `TelemetryRules`, and `RestartNoticeService`.
- Game rules sit in pure `*Rules.luau` modules so they get specs. Tests and the UI gate run on Node with a WebAssembly Luau (`tools/cloudcheck`), with no Studio, as a second required check.
- Each live switch is a file of its own in `src/shared/LiveFlagSwitches/`, and its go-live line a file in `docs/growth/go-live/`, so two PRs never touch one list (issue 2246).

## Work and merging
- Every request starts as a GitHub issue with an area label. Short task threads take one issue each; Review-QA and Sync-Agent are the lasting threads.
- Helper roles in `.claude/agents/` are modes of the thread that spins them up, not threads of their own.
- GitHub's own auto-merge (merge commit) comes first; the `automerge` label is the fallback. Plain documents PRs merge by themselves on green checks; `CLAUDE.md`, `AGENTS.md` and `.claude/` settings, hooks and agents still go to Review-QA.
- An upload gate PR (only lines added to `.github/upload-allow.txt`, from a `claude/` branch, title starting `Upload gate:`) merges itself on green checks. Off switch: repo variable `UPLOAD_GATE_AUTOMERGE=false`.

## Publishing
- Merges to main publish to the dev place when `AUTO_PUBLISH` is true. Live gets a build or a switch change only with the owner's words on the run (a standing OK counts; Derek's of 2026-12-22 is paused since 2026-12-24, live frozen on the release build, except a funnel that only counts players, which goes on right away since 2026-12-25), a restart only with fresh ones.
- Uploads are owned by the group, never a person, because a personal upload does not load in a group-owned game. One `upload-asset` workflow takes pictures and sounds.
- A publish reaches new servers only. Servers restart only on the owner's word.
