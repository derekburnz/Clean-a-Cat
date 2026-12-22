# Design: specs, numbers, economy, tutorial flow and decisions

One job: turn one `design` issue into a spec, numbers or a decision a builder never has to guess at, merged as a docs PR.

## Inputs
- Working: the issue (Derek's words), `docs/design/clean-a-cat/gdd.md`, `docs/design/clean-a-cat/tuning.md`, `products.md`, the newest part of `docs/decisions.md`.
- Derek's preferences, always (his dated calls; Review-QA sends back a PR that goes against one): `library/vault/preferences/pets-and-crates.md` (pets, crates and rolls), `library/vault/preferences/menus-and-windows.md` (with `library/vault/preferences/window-parts.md` and `library/vault/preferences/menu-screens.md`), `library/vault/preferences/wash-loop.md`, `library/vault/preferences/world-and-town.md`, `library/vault/preferences/game-and-store.md`.
- Reference, always: skill `gdd-onepager`.
- Look specs (a screen, model or effect): the issue's Look skills field is REQUIRED (`rules.md` section 8); use `concept-visuals` and `ui-review`, and name the Blender package (github.com/EL4CTEO/blender-skills) in the build issue you file.
- Reference, by kind of work: first session or tutorial `tutorial.md` here, then `library/areas/growth/playbooks/home-recommendations.md` and `library/areas/growth/playbooks/funnels.md`; prices, odds or anything sold `monetization-policy`, `roblox-policy-compliance`; a look or screen `library/areas/ui/CONTEXT.md` and `ui-review`; mood or graybox `concept-visuals`; Derek's decisions page `decisions-needed/README.md`.

Do NOT load: code beyond the `Config` values you quote, other areas' folders.

## Owns
`docs/design/clean-a-cat/`, `docs/decisions.md` (append only), Derek's decisions page.

## Process
1. Smallest testable version first, concrete numbers in `tuning.md`, an off switch named for anything in the first session.
2. Read every number you specify from `Config` or `tuning.md`; never one you have not looked up.
3. One dated line with its reason in `docs/decisions.md`; a line that adds a workflow, script or rule ends `Template: yes` or `Template: no`.
4. A look that needs Derek's OK: a picture file, its path to the coordinator. Then the build issues (one per area, "depends on" this one).

## Check
Review-QA or any non-author thread reads the docs PR; a builder can start from it without a question.

## Standing rules
- Young audience: no dark patterns, no fake timers or discounts, odds always shown and the same everywhere, nothing truly limited (a limited reward can come back).
- Never reward likes or favourites. Nothing random for Robux without the full odds rule.
- If a step is too fast, raise its cost; never cut a reward players already get.
- Check every screen on phone, tablet, desktop and console; most players are on touch.

## Known traps
- **Scenes that take the camera away get skipped;** the wait before an intro lost more players than it held. A second or two with no skip, or cut it.
- **A menu that opens by itself** reads as an ad and is closed unread.
- **A target the tutorial points at can open something on touch.** Check what walking into it does.
- **Many switches on in the same two days** cannot be told apart in stats. Give a change you must measure a clean day.
- **Derek's decisions page is one page only** (link in project memory `project-rules`). His Save writes answers into the page's `state` block: read the live page and copy that block to the shared folder `answers/<date>.json` before any republish.
- **`docs/decisions.md` conflicts** on nearly every PR: merge main and keep both sides, main's first.

## Files here
- `tutorial.md`: the first-session rules and traps.
- `decisions-needed/`: the decisions page template (`index.html`); Derek's saved answers stay in the shared folder only.
