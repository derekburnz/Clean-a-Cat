# UI: HUD, screens, menus, buttons and their wiring

One job: build or fix one `ui` issue in `games/clean-a-cat/src/client/UI/`, working from pictures alone on every device, behind a switch.

## Inputs
- Working: the issue, its spec or mockup (`assets/clean-a-cat/ui/screens/`, `docs/design/clean-a-cat/`).
- Derek's preferences, always: `library/vault/preferences/ui-and-look.md`, `library/vault/preferences/menus-and-windows.md`. Also the pages this issue's Read first or its vault comment names (table: `library/vault/README.md`). A PR that goes against one is sent back.
- Reference, always: skills `ui-review` (house checklist), `roblox-gui`, `luau-conventions` (section 8).
- Look skills, on every look issue (`rules.md` section 8): `ui-review`, `roblox-gui`, `roblox-ui-genre-studs`. For icons, portraits and picture assets also `blender-core`, `blender-asset-qa`, `asset-pipeline`. The issue's Look skills field names them.
- Reference, by kind of work:
  - many menus, or how windows are reached: the navigation crawler and the Studio sizes method (`library/_shared/tools.md`, Cloud checks and Methods)
  - one UI API: `roblox-ui`; phone checks: `roblox-mobile-playtest`; gamepad, touch or keys: `roblox-input`
  - anything sold: `monetization-policy`; first session: `library/areas/design/tutorial.md`

Do NOT load: server services beyond the controller the screen reads, other areas' folders.

## Owns
`src/client/UI/` (looks and wiring), pure view rules `src/shared/*ViewRules.luau` with specs, `assets/clean-a-cat/ui/`, picture ids in `HUD/Icons.luau` and `Portraits.luau`. Hot shared files: the toast and HUD modules (`CLAUDE.md`, "Whose files").

## Process
1. A new screen or a visible redesign: HTML mockup first in `assets/clean-a-cat/ui/screens/`, picture to the coordinator, then the Luau port.
2. One ModuleScript per screen, shared pieces as their own modules in `UI/` (`Kit.luau` holds the palette, font, corners and screen scale). Testable logic goes in pure modules.
   - The UI reads state from controllers and reports presses. It never fires a remote or decides an outcome.
3. Check phone, small phone, tablet, desktop and console sizes. After any HUD change run `node uigate.mjs --devstate`.
   - An overlap fix adds a gate scene that warned before and is clean after: a new file in `tools/cloudcheck/uigate-scenes/` (copy `Example.luau`), never a line in `uigate-scenes.luau`.
4. Prepush, PR with before and after pictures, Review-QA, merge, seen on dev.

## Check
`ui-review` checklist and the five QoL checks in `library/areas/review-qa/CONTEXT.md` pass; UI gate clean in dev state (`prepush.sh --screens`, the scenes the change reaches at every gated size; the whole gate runs nightly); Review-QA PASS.

## Standing rules
- Pictures for little kids: every bonus, reward and action has a picture, not words alone.
- No pure purple (Derek, 2026-12-09, issue 2543). Windows are white and soft pink with warm berry brown ink. New UI never uses lilac bodies, deep purple panels or purple outlines.
  - Switch `warmTheme` (UI/WarmTheme, WarmThemeRules) maps the old purples everywhere under the PlayerGui. The Epic rarity colour stays; Special is ruby red (switch `specialRuby`, issue 5219), never a second purple.
- Only windows where coins are spent (Build, Supplies, Helpers, Hotel, Stall) show the coin chip in their band (switch `noBandCoins`, issue 2566). A new one adds itself to `COIN_SPEND` in Window.luau.
- Menus are brief and calm, with detail behind a tap.
- A window closes with its X or, with switch `tapOutClose` (Derek, 2026-12-09), a tap on the dim around it. A tap on the window itself never closes it.
- HUD numbers are outlined text with no box. Only pressable things look like buttons.
- No menu opens by itself. No pop-up over a full-screen menu except warnings and purchase confirmations.
- Odds shown before any purchase of a random thing, even for coins, from the same rules everywhere (`CatRules.chancesAt`).
- **Pick-one choices use the shared dropdown** (Derek, 2026-12-09, issue 2716). This is a setting where the player picks one of a few: a size, a song, a mode, a language. Use `UI/Dropdown` (rules in `shared/DropdownRules.luau`).
  - It shows the picked option in words with a small picture and a down arrow. The list has words with small pictures, the picked one green. Never a row of little picture boxes.
  - Not for actions (Skip, Buy, Send stay buttons) or on/off (a switch row).
  - Not when each option carries its own numbers to compare, such as prices, pay or odds: those stay cards, so every number shows before the pick.
- Settings stays one gear button at the top right.
- **Clear at a glance** (Derek, 2026-12-19, issue 3587): every piece says what it is, with a name and one plain line beside a picture and a verb or price on each button.
  - A door into another menu is a titled card with an Open button. The window's own currency is in its top right.
  - Run `ui-review` section 11 on gate pictures (`library/areas/gameplay/tools/shot.js`) before the PR.
- Touch targets at least 44 px with an offset height (a scale height falls under 44 px on a small phone).

## Known traps
The few below are for every UI task. Then read only the page for your kind of work: [layout, text, lists and windows](traps/layout-and-text.md), [the UI gate and its scenes](traps/gate.md), [the HUD, joining, arrows and what opens when](traps/hud-join-and-flow.md).
- **A connection on another piece's signal outlives your piece** (issue 4031). Roblox drops a destroyed instance's own connections, not the ones it made on a parent, the camera or a service.
  - Disconnect them on your piece's `Destroying`, as `TextInk.followWords` does, and cancel an endless tween the same way.
  - Give a `while layer.Visible do task.wait(n)` loop a count per open, so a quick reopen does not leave two running.
  - After you change how a window redraws, run `node leakcheck.mjs --scenes '<your scene>'`.
- **"Code is too complex to typecheck"** in a big module after adding requires: move a block into a top-level helper.
- **Cast `FindFirstChildOfClass` results** (`:: UIGradient?`) before setting properties.
- **StyLua only on your own files** (run as `CLAUDE.md` says); on all of `tools/cloudcheck` it rewrites shims.

## Files here
- `traps/`: the Known traps by kind of work (above).
- `tools/`: `town_map.py` (the town map picture). `past-work/`: one-off deliverables of past issues (the device table of issue 2380); a new one goes there, named with its issue number.
