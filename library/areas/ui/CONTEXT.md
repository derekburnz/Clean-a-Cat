# UI: HUD, screens, menus, buttons and their wiring

One job: build or fix one `ui` issue in `games/clean-a-cat/src/client/UI/`, working from pictures alone on every device, behind a switch.

## Inputs
- Working: the issue, its spec or mockup (`assets/clean-a-cat/ui/screens/`, `docs/design/clean-a-cat/`).
- Derek's preferences, always (his dated calls; Review-QA sends back a PR that goes against one): `library/vault/preferences/pets-and-crates.md` (pets, crates and rolls), `library/vault/preferences/ui-and-look.md`, `library/vault/preferences/menus-and-windows.md` (with `library/vault/preferences/window-parts.md` and `library/vault/preferences/menu-screens.md`), `library/vault/preferences/wash-loop.md`.
- Reference, always: skills `ui-review` (house checklist), `roblox-gui`, `luau-conventions` (section 8).
- Look skills, REQUIRED on every look issue (`rules.md` section 8): `ui-review`, `roblox-gui`, `roblox-ui-genre-studs`; for icons, portraits and picture assets also the Blender package (`blender-core`, `blender-asset-qa`, `asset-pipeline`; github.com/EL4CTEO/blender-skills). The issue's Look skills field names them.
- Reference, by kind of work: a pass over many menus or how windows are reached: the navigation crawler and the Studio sizes method (`library/_shared/tools.md`, Cloud checks and Methods); chunky simulator look `roblox-ui-genre-studs`; one UI API `roblox-ui`; phone checks `roblox-mobile-playtest`; gamepad, touch or keys `roblox-input`; anything sold `monetization-policy`; first session `library/areas/design/tutorial.md`.

Do NOT load: server services beyond the controller the screen reads, other areas' folders.

## Owns
`src/client/UI/` (looks and wiring), pure view rules `src/shared/*ViewRules.luau` with specs, `assets/clean-a-cat/ui/`, picture ids in `HUD/Icons.luau` and `Portraits.luau`. Hot shared files: the toast and HUD modules (`library/_shared/rules.md`, game `CLAUDE.md` "Before every push").

## Process
1. A new screen or a visible redesign: HTML mockup first in `assets/clean-a-cat/ui/screens/`, picture to the coordinator, then the Luau port.
2. One ModuleScript per screen, shared pieces as their own modules in `UI/` (`Kit.luau` holds the palette, font, corners and screen scale). The UI reads state from controllers and reports presses; it never fires a remote or decides an outcome. Testable logic in pure modules.
3. Check phone, small phone, tablet, desktop and console sizes; run `node uigate.mjs --devstate` after any HUD change. An overlap fix adds a gate scene as a new file in `tools/cloudcheck/uigate-scenes/` (copy `Example.luau`; never append to `uigate-scenes.luau`, issue 2246) that warned before and is clean after.
4. Prepush, PR with before and after pictures, Review-QA, merge, seen on dev.

## Check
`ui-review` checklist and the five QoL checks in `library/areas/review-qa/CONTEXT.md` pass; UI gate clean in dev state (`prepush.sh --screens`, the scenes the change reaches at every gated size; the whole gate runs nightly); Review-QA PASS.

## Standing rules
- Pictures for little kids: every bonus, reward and action has a picture, not words alone.
- No pure purple (Derek, 2026-12-09, issue 2543). Windows are white and soft pink with warm berry brown ink; new UI never uses lilac bodies, deep purple panels or purple outlines. The switch `warmTheme` (UI/WarmTheme, WarmThemeRules) maps the old purples everywhere under the PlayerGui; the Epic and Special rarity colours stay. Only windows where coins are spent (Build, Supplies, Helpers, Hotel, Stall) show the coin chip in their band (switch `noBandCoins`, issue 2566); a new coin-spending window adds itself to `COIN_SPEND` in Window.luau.
- Menus brief and calm, detail behind a tap, a window closes with its X or, with switch `tapOutClose` (Derek, 2026-12-09), a tap on the dim around it; a tap on the window itself never closes it. HUD numbers are outlined text with no box; only pressable things look like buttons. No menu opens by itself; no pop-up over a full-screen menu except warnings and purchase confirmations.
- Odds shown before any purchase of a random thing, even for coins, from the same rules everywhere (`CatRules.chancesAt`).
- **Pick-one choices use the shared dropdown** (Derek, 2026-12-09, issue 2716: "dropdown menus with options in text are better for these"). A setting or option where the player picks one of a few (a size, a song, a mode, a language) is one `UI/Dropdown` (rules in `shared/DropdownRules.luau`): the picked option in words with a small picture and a down arrow, the list of options in words with small pictures, the picked one green. Never a row of little picture boxes for this. Not for actions (Skip, Buy, Send stay buttons), on/off (a switch row) or a choice whose options each carry their own numbers to compare, such as prices, pay or odds (those stay as cards so every number shows before the pick). Settings stays one gear button at the top right.
- **Clear at a glance** (Derek, 2026-12-19, issue 3587): every piece says what it is (name and one plain line beside a picture, a verb or price on each button), a door into another menu is a titled card with an Open button, the window's own currency in its top right. Run `ui-review` section 11 on gate pictures (`library/areas/gameplay/tools/shot.js`) before the PR.
- Touch targets at least 44 px with an offset height (a scale height falls under 44 px on a small phone).

## Known traps
The few below are for every UI task. Then read only the page for your kind of work: [layout, text, lists and windows](traps/layout-and-text.md), [the UI gate and its scenes](traps/gate.md), [the HUD, joining, arrows and what opens when](traps/hud-join-and-flow.md).
- **A connection on another piece's signal outlives your piece** (issue 4031). Roblox drops a destroyed instance's own connections, not the ones it made on a parent, the camera or a service: each redraw left two handlers per word on the box that stayed, and every later fade of that box ran them all. Disconnect them on your piece's `Destroying` (as `TextInk.followWords` does), cancel an endless tween the same way, and give a `while layer.Visible do task.wait(n)` loop a count per open so a quick reopen does not leave two running. Run `node leakcheck.mjs --scenes '<your scene>'` after changing how a window redraws.
- **"Code is too complex to typecheck"** in a big module after adding requires: move a block into a top-level helper.
- **Cast `FindFirstChildOfClass` results** (`:: UIGradient?`) before setting properties.
- **StyLua only on your own files** (run as `CLAUDE.md` says); on all of `tools/cloudcheck` it rewrites shims.

## Files here
- `traps/`: the Known traps by kind of work (above).
- `tools/`: `town_map.py` (the town map picture). `past-work/`: one-off deliverables of past issues (the device table of issue 2380); a new one goes there, named with its issue number.
