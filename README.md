# Clean a Cat

A Roblox game built by a small team with Claude agents. This repo is the source of truth for the game's code, assets, docs and the team's working library.

Every merge to `main` publishes to the dev copy of the game. Live gets each checked batch as a separate step (`CLAUDE.md` rule 17).

## Start here
- **Every agent:** `CLAUDE.md` (studio rules), then `AGENTS.md`, which routes each issue by its label to one area folder in `library/`.
- **Before a PR or a review:** `library/vault/checks.md` (the recurring-issue checks) and the owner's preferences in `library/vault/preferences/`.
- **Setting up a PC, GitHub and the Roblox key:** `docs/setup-guide.md`.
- **The design:** `docs/design/clean-a-cat/gdd.md`. **Decisions and why:** `docs/decisions/`, and `docs/decisions.md` for those before 2026-12-28.

## Layout
| Path | Holds |
|---|---|
| `games/clean-a-cat/` | The Rojo project: `src/server`, `src/client`, `src/shared`, the check gate (`check.sh`, `check.ps1`), `tools/` (prepush, claim, Open Cloud scripts) |
| `assets/clean-a-cat/` | Blender sources, exports, Rojo model files, animation, effects, audio and UI mockups |
| `docs/` | Design, decisions, reviews, playtests, growth, setup guide, devlog |
| `library/` | The working library; its map is `library/CLAUDE.md`. Area guides (`areas/`), shared rules (`_shared/rules.md`), templates, the vault (`vault/`) and a copy of the Claude project's memory (`memory/`) |
| `.claude/skills/` | Know-how each task reads; some are listed to every thread, the rest load by name (`library/_shared/skills.md`). Third-party skills keep their licences: `.claude/skills/THIRD_PARTY.md` |
| `.claude/agents/` | Helper roles a thread may start |
| `.github/workflows/` | `check` (quick set on every PR and main push, full set nightly or by hand), `nightly` (dev server check), `publish`, `flags` (live switches), `restart-servers`, store, badge and upload jobs |
| `.github/ISSUE_TEMPLATE/` | Task, Bug, Research and Claim work forms. Labels in `.github/labels.json` |

## Checks
`bash games/clean-a-cat/tools/prepush.sh` runs what a PR runs (the quick set: Rojo, luau-lsp, Selene, StyLua, unit tests, rule checks). `--full` adds the map check, line checks and UI gate, which run every night on main. A live publish needs a full pass on the exact commit (artifact `full-check-passed-<sha>`). A change only in `docs/`, `library/`, `.claude/` or root `*.md` is documents only: CI skips the game checks and no dev publish runs.
