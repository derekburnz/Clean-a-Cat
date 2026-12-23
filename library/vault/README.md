---
name: vault
description: Home of the preferences and recurring issues vault. Start here before work and before a review.
tags: [vault, home]
---
# Vault: Derek's preferences and the issues that keep coming back

Derek asked for this on 2026-12-11 (issue 2897): "re-occuring issues and preferences seem to be being forgotten ... make a obsidian vault for now to try and update preferences/reoccuring issues checks so they dont keep happening."

It is plain linked markdown, so it lives in git and every thread reads it like any library file. Derek can open the repo folder (or just `library/vault/`) as a vault in Obsidian on his PC to browse it with search, backlinks and the graph. Obsidian's own settings folder `.obsidian/` is in `.gitignore` and never committed.

## Read this first
- **Building:** before you open a PR, run every line of [checks.md](checks.md) that fits your kind of work. It is the short list; each line links the page with the why and the past cases.
- **Reviewing (Review-QA):** run the same lines for the PR's kind. A miss on a line marked **fail** is CHANGES NEEDED.
- **Preferences:** read the pages for your area (table below). Each line is Derek's own call with its date. A new call he makes goes on its page the same day.

## Preferences
Derek asked on 2026-12-16 (issue 3323) for his preferences to be written down for every area "so it gets followed properly ... without any oversite needed from me". Each line is one call with its date. Read the pages for your area; Review-QA reads the same ones for the PR's area, and a change that goes against a dated call is CHANGES NEEDED.

| Page | What it holds | Read for area |
|---|---|---|
| [talking-and-process](preferences/talking-and-process.md) | how threads run and talk to him | all |
| [ui-and-look](preferences/ui-and-look.md) | HUD, icons, buttons, colours, text | ui, vfx, animation |
| [menus-and-windows](preferences/menus-and-windows.md) | window size, place, opening and closing | ui, design |
| [window-parts](preferences/window-parts.md) | inside a window: claims, buttons, rewards, odds, arrows | ui, design |
| [menu-screens](preferences/menu-screens.md) | single screens: Rewards, advent, shop, expeditions, stall, leave, Index | ui, design |
| [pets-and-crates](preferences/pets-and-crates.md) | pets, rarity, Equip best, crate and gift rolls | gameplay, ui, vfx, animation, design |
| [wash-loop](preferences/wash-loop.md) | the core wash loop, guides, tap targets, game feel | gameplay, ui, vfx, animation, design |
| [world-and-town](preferences/world-and-town.md) | props, signs, marks, gifts, the town | gameplay, model, design, vfx |
| [models-and-art](preferences/models-and-art.md) | cats, models, pictures, store art | model, store-art |
| [game-and-store](preferences/game-and-store.md) | money, prices, rewards, store page, live | gameplay, design, growth, tools, sound, qa |
| [tools-and-skills](preferences/tools-and-skills.md) | tools, skills, checks, usage | tools, qa |

## Recurring issues
| Page | Area | Seen |
|---|---|---|
| [full-check-missing](recurring/full-check-missing.md) | ui, motion-fx | 20+ PRs |
| [new-screen-no-gate-scene](recurring/new-screen-no-gate-scene.md) | ui | 5+ PRs |
| [gate-scene-switch-leak](recurring/gate-scene-switch-leak.md) | ui, motion-fx | 3 PRs |
| [switch-rules-missed](recurring/switch-rules-missed.md) | all code | 60+ verdicts |
| [phone-overlap-and-clipping](recurring/phone-overlap-and-clipping.md) | ui | 45+ issues |
| [menus-not-filling-phone](recurring/menus-not-filling-phone.md) | ui | 8 issues, 3 asks from Derek |
| [menu-opens-by-itself](recurring/menu-opens-by-itself.md) | ui, gameplay | 25+ issues |
| [hud-clutter](recurring/hud-clutter.md) | ui | 35+ issues |
| [text-only-for-kids](recurring/text-only-for-kids.md) | ui | 40+ verdicts |
| [letter-holes-and-contrast](recurring/letter-holes-and-contrast.md) | ui | 15+ issues |
| [blank-or-emoji-pictures](recurring/blank-or-emoji-pictures.md) | model, tools | 9+ issues |
| [floating-model-parts](recurring/floating-model-parts.md) | model | 20+ issues |
| [merge-conflicts-hot-files](recurring/merge-conflicts-hot-files.md) | all | 19+ verdicts |
| [state-not-carried](recurring/state-not-carried.md) | gameplay, ui | 30 verdicts |
| [public-repo-leaks](recurring/public-repo-leaks.md) | all | 12 verdicts |
| [store-sale-mistakes](recurring/store-sale-mistakes.md) | tools, growth | 5+ cases |
| [shared-folder-top-level](recurring/shared-folder-top-level.md) | all | 3 asks from Derek |
| [button-shows-from-afar](recurring/button-shows-from-afar.md) | ui, gameplay | 2 asks from Derek |
| [off-switch-still-costs](recurring/off-switch-still-costs.md) | ui, motion-fx | 3+ PRs |
| [stray-or-cut-files](recurring/stray-or-cut-files.md) | all | 6+ PRs |
| [threads-stop-early](recurring/threads-stop-early.md) | coordinator, all | repeated asks |
| [window-loads-in-view](recurring/window-loads-in-view.md) | ui | 7 asks from Derek |
| [window-empty-space](recurring/window-empty-space.md) | ui | 2 issues |
| [unclear-menu-parts](recurring/unclear-menu-parts.md) | ui, design, gameplay | 5 asks from Derek |
| [tap-answers-late](recurring/tap-answers-late.md) | ui, gameplay | 3 issues |
| [world-button-reach](recurring/world-button-reach.md) | ui, gameplay | 3 issues, 2 asks from Derek |
| [station-ring-broken](recurring/station-ring-broken.md) | gameplay, ui, model | 4 issues |
| [camera-in-walls](recurring/camera-in-walls.md) | motion-fx, model, gameplay | 2 asks from Derek |
| [fix-did-not-hold](recurring/fix-did-not-hold.md) | all code and look work | 17 asks Derek repeated |
| [menus-slow-over-time](recurring/menus-slow-over-time.md) | ui, motion-fx | 2 issues, 1 ask from Derek |

"Seen" counts come from the 181 CHANGES NEEDED verdicts on PRs (2026-11-23 to 2026-12-11) and the 1,211 issue titles, read on 2026-12-11.

## Keeping it current
- **Derek states a preference** (new or said again): the thread that hears it adds one dated line to the matching preferences page in its PR. If he had to say it twice, it also gets a check line in [checks.md](checks.md).
- **Review-QA writes CHANGES NEEDED** for a reason that has a page here: add the PR number to that page's Seen line in its next status PR. A reason seen twice with no page gets a new page and a checks line.
- **Every night** `vault-nightly.yml` reads the day's CHANGES NEEDED verdicts, the quoted Owner's words of new issues and the dated lines of the memory copy, matches each to a page and opens (or comments on) one issue "Vault nightly update" (label qa). Review-QA folds it in the next day: `python3 -I library/_tools/vault.py nightly --days <n> --write` adds the matched PR numbers to the Seen lines and writes the rest to [inbox](inbox.md); it sorts the inbox (rules there) and opens a docs PR that closes the issue. It is routine upkeep: steps in skill `routine-upkeep`, no new issue. The run never pushes: a run on GitHub's own token cannot start the required checks.
- **Every new issue** gets one comment from `vault-issue.yml` listing the checks lines and preferences pages for its area, plus any page whose words it uses; the comment updates when the issue is edited. Try it on any issue: `python3 -I library/_tools/vault.py issue <N>`.
- **Page properties.** Both jobs find pages by their Obsidian properties: `areas` (area labels the page covers, or `all`) and `match` (lower-case words or phrases from verdicts and issues). A new page needs both, and a checks line that links it; `python3 -I library/_tools/vault.py selftest` fails without them. When a verdict lands in the inbox although a page fits, add its words to that page's `match`.
- **A page whose check has not failed for two weeks,** or that a tool now enforces, is removed in a small docs PR with a line here. Removed: gate-scene-leaves-switch-on (PR 2856 makes the UI gate put every switch back after each scene file, 2026-12-10).
- One page per issue, under 4 KB. Use relative markdown links (Obsidian follows them, and the library link check sees them).
- Project memory holds dated calls and ids; this vault holds the lasting preference and the check. Where they disagree, Derek's newest dated words win.
