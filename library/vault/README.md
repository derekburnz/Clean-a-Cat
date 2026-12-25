---
name: vault
description: Home of the preferences and recurring issues vault. Start here before work and before a review.
tags: [vault, home]
---
# Vault: Derek's preferences and the issues that keep coming back

Derek asked for this on 2026-12-11 (issue 2897): "re-occuring issues and preferences seem to be being forgotten ... make a obsidian vault for now to try and update preferences/reoccuring issues checks so they dont keep happening."

It is plain linked markdown, so it lives in git and every thread reads it like any library file. Derek can open the repo folder (or just `library/vault/`) as a vault in Obsidian on his PC to browse it with search, backlinks and the graph. Obsidian's own settings folder `.obsidian/` is in `.gitignore` and never committed.

## Read this first
- **Building:** before you open a PR, run every check line for your area: `python3 -I library/_tools/vault.py checks <area>` prints them from [checks.md](checks.md) (issue 4546: a tools thread reads 3 KB, not 15). Name a second area when your change touches its files; each line links the page with the why and the past cases.
- **Reviewing (Review-QA):** run the same lines for the PR's kind. A miss on a line marked **fail** is CHANGES NEEDED.
- **Preferences:** read the pages your area always reads and the pages your issue names (table below). Each line is Derek's own call with its date. A new call he makes goes on its page the same day.
- **History** (`history/`): his exact words behind each call, one page per preferences page, and [the studio rules](history/rules.md). Open one only to settle what a call means. No thread reads it by default.

## Preferences
Derek asked on 2026-12-16 (issue 3323) for his preferences to be written down for every area "so it gets followed properly ... without any oversite needed from me". Each line is one call with its date, and a change that goes against a dated call is CHANGES NEEDED.

**Which pages a thread reads (issue 4078).** Every thread reads `talking-and-process` and the one or two pages that name its area under "Always read for": about 20 KB at most, where a design thread used to read 44 KB before it opened its issue. Every other page is read by subject:
- the issue's Read first names it. Whoever files the issue picks it from the last column (a Pets window issue names `pets-and-crates`, a town issue `world-and-town`);
- the vault comment on the issue lists it under "By this issue's subject". `vault-issue.yml` finds it by the page's `match` words: one in the issue's title, or two in the fields that say what the issue is about;
- your work turns out to touch a subject the issue did not name: read that page then.

**Review-QA** reads the pages the PR's area always reads, the pages the PR's issue names and its vault comment lists (`python3 -I library/_tools/vault.py issue <N>` prints both lists for any issue), and any other page whose last column fits what the PR changes. A dated call counts on whichever page holds it, also when the builder was not told to read that page.

| Page | What it holds | Always read for | Read by subject when the work is about |
|---|---|---|---|
| [talking-and-process](preferences/talking-and-process.md) | how threads run and talk to him | all | |
| [ui-and-look](preferences/ui-and-look.md) | HUD, icons, buttons, colours, text | ui, vfx, animation | a HUD piece, icon, button, colour, font or toast |
| [menus-and-windows](preferences/menus-and-windows.md) | window size, place, opening and closing | ui | a window, menu, pop-up, panel or tabs |
| [window-parts](preferences/window-parts.md) | inside a window: claims, buttons, rewards, odds, arrows | | claim buttons, reward cards, odds, arrows, locked or maxed rows, the recap |
| [menu-screens](preferences/menu-screens.md) | single screens: Rewards, advent, shop, expeditions, stall, leave, Index | | Rewards, advent, Shop, Market, expeditions, daily rewards, the leave screen, Index, What's new, Settings, Looks, decor, quests, helpers |
| [pets-and-crates](preferences/pets-and-crates.md) | pets, rarity, Equip best, crate and gift rolls | | pets, fusing, rarity, Equip best, crates, gifts, a prize reveal |
| [wash-loop](preferences/wash-loop.md) | the core wash loop, guides, tap targets, game feel | gameplay, design, vfx, animation, sound | the wash and its tools, customers, the task list, the tutorial, the first session |
| [world-and-town](preferences/world-and-town.md) | props, signs, marks, gifts, the town | model | the spa building, the town, props, signs, stations, the builder, the Cat Hotel, town gifts, leaderboards |
| [models-and-art](preferences/models-and-art.md) | cats, models, pictures, store art | model, store-art, growth | a model, picture, icon, portrait, thumbnail, cosmetic or upload |
| [game-and-store](preferences/game-and-store.md) | money, prices, rewards, store page, live | gameplay, design, growth, tools, qa | prices, Robux, coins, odds, sales, passes, badges, buffs, upgrades |
| [tools-and-skills](preferences/tools-and-skills.md) | tools, skills, checks, usage | tools, qa | a new script, skill, workflow or plugin, usage |

An area's row count is held by the script: `python3 -I library/_tools/vault.py selftest` fails when an area always reads more than two pages besides `talking-and-process`, and `python3 -I library/_tools/readcost.py` shows the KB per area.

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
| [shared-folder-top-level](recurring/shared-folder-top-level.md) | all | 5 asks from Derek |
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
| [fix-did-not-hold](recurring/fix-did-not-hold.md) | all code and look work | 20 asks Derek repeated |
| [menus-slow-over-time](recurring/menus-slow-over-time.md) | ui, motion-fx | 2 issues, 1 ask from Derek |
| [pop-up-shown-twice](recurring/pop-up-shown-twice.md) | ui, gameplay, motion-fx | 5 asks from Derek |
| [save-mark-in-cleaned-table](recurring/save-mark-in-cleaned-table.md) | gameplay | 2 PRs |

"Seen" counts come from the 181 CHANGES NEEDED verdicts on PRs (2026-11-23 to 2026-12-11) and the 1,211 issue titles, read on 2026-12-11. The repeat pass of 2026-12-24 (issue 4245, [write up](../../docs/reviews/2026-12-24-repeat-pass.md)) read the next 47 verdicts, 709 issues and Derek's chat since 2026-12-22, and added the last two pages.

## Keeping it current
- **Derek states a preference** (new or said again): the thread that hears it adds one line to the matching preferences page in its PR, in the shape **the rule**, then what to do, then (date, issue, switch). His exact words go in a row of the page with the same name in `history/`, never in the preferences line. A newer call replaces the old line; say in the brackets what it replaced. If he had to say it twice, it also gets a check line in [checks.md](checks.md).
- **Review-QA writes CHANGES NEEDED** for a reason that has a page here: add the PR number to that page's Seen line in its next status PR. A reason seen twice with no page gets a new page and a checks line. **Script first (issue 4236):** a correction seen twice gets a script line when a script can catch it, in `games/clean-a-cat/tools/vault-checks.sh` (or a lint rule), with a case in its `--selftest`, a failure message that names the fix and a replay over the last 100 merges showing no red; the checks line is then marked Scripted. It gets a checks line alone only when no script can catch it. A reader forgets; a script does not.
- **Every night** `vault-nightly.yml` reads the day's CHANGES NEEDED verdicts, the quoted Owner's words of new issues and the dated lines of the memory copy, matches each to a page and opens (or comments on) one issue "Vault nightly update" (label qa). Review-QA folds it in the next day: `python3 -I library/_tools/vault.py nightly --days <n> --write` adds the matched PR numbers to the Seen lines and writes the rest to [inbox](inbox.md); it sorts the inbox (rules there) and opens a docs PR that closes the issue. It is routine upkeep: steps in skill `routine-upkeep`, no new issue. The run never pushes: a run on GitHub's own token cannot start the required checks.
- **Every week, the repeat pass** (skill `repeat-pass`, routine upkeep, issue 4245): one thread reads what the nightly run cannot, Derek's own chat and the causes behind a week of verdicts and repeat asks, and puts each repeat in the place that stops it: a script (filed as an issue), a check line here, a rule, or project memory for what only the coordinator can change. It also checks that this net still catches things: verdicts the nightly run did not match, pages whose count has not moved.
- **Every new issue** gets one comment from `vault-issue.yml` listing the checks lines and preferences pages for its area, plus any page whose words it uses (for a preferences page: the pages its subject calls for, as above); the comment updates when the issue is edited. Try it on any issue: `python3 -I library/_tools/vault.py issue <N>`.
- **Page properties.** Both jobs find pages by their Obsidian properties: `areas` (area labels the page covers, or `all`; on a preferences page the areas that always read it, which may be none) and `match` (lower-case words or phrases from verdicts and issues; on a preferences page its subject words, whole words only). A new page needs both, and a checks line that links it; `python3 -I library/_tools/vault.py selftest` fails without them. When a verdict lands in the inbox although a page fits, add its words to that page's `match`.
- **A page whose check has not failed for two weeks,** or that a tool now enforces, is removed in a small docs PR with a line here. Removed: gate-scene-leaves-switch-on (PR 2856 makes the UI gate put every switch back after each scene file, 2026-12-10).
- One page per issue, under 4 KB. Use relative markdown links (Obsidian follows them, and the library link check sees them).
- Project memory holds dated calls and ids; this vault holds the lasting preference and the check. Where they disagree, Derek's newest dated words win.
