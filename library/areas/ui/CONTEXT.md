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
- **The player attribute `CarryCat` is not "a cat in the arms".** It is `door` whenever the next customer's cat waits at the counter, so `~= nil` is true in nearly every running spa. For something a carried cat holds back, compare with `CarryRules.ARMS`. It shut every town ring (issue 3309) and hid the Spa button in town (issue 3885).
- **A UIGradient on a TextLabel or TextButton tints the text.** Put the letter on a child label.
- **`Active = true` on a Frame does not block buttons under it.** Use a blank sink button.
- **`AbsolutePosition` is below the top inset** even when the gui ignores it; add the inset for anything placed from a world position.
- **`ScreenInsets = None` puts text under the notch.**
- **`Kit.minText`'s floor is screen pixels in Studio:** a UIScale does not scale it, so on a phone (scale 0.75) such words draw at 19 px and a second line is lost, while the UI gate draws them at 14. For words in a tight box use `Kit.shrinkToFit` or `UI/SmallFit` (issue 3888), and check the box, not the gate picture.
- **Scroll canvas numbers are on-screen pixels** under a UIScale.
- **SurfaceGui axes differ from the part's.** On a default part's Top face the canvas top left is the part's (-X, +Z) corner, canvas +X runs along -Z, +Y along +X. Probe before drawing.
- **A window that opens over a cutscene or another window** waits for calm, not only "no window open".
- **A notch phone held sideways** (gate size `notchphone`, issue 2275) keeps 47 px at each side out of the safe area, and Roblox cuts off anything a ScreenGui draws there. Size a window from its layer's `AbsoluteSize.X`, not `camera.ViewportSize.X`; a full screen cover (fade, wipe, dim) gets `ScreenInsets = None` so it leaves no bar at the sides, and holds no button near its edges.
- **Short screens (705 x 338):** tighten rows to the tap size plus 2 and put secondary lines inline before cutting content. After a phone turns, a window keeps the width it chose; re-run its fit on resize.
- **The dev-state gate** builds with every dev switch on, which normal CI does not; a new HUD button can overflow only there.
- **The cloud gate draws text a little smaller than a real phone** (Studio at 667 x 375, issue 2483: tab words about 15% wider, rows a few px taller), so a window that fits by 2 px in the gate ran off the bottom in Studio. Leave real room, and measure words with about 1.2 on top before deciding they fit. The gate's `cardfit` check fails a card past the bottom; switch `windowRoom` trims the list of one that still is.
- **The cloud gate cannot load asset images,** so a real picture renders blank; do not "fix" a blank that is a real id.
- **An outlined card at the edge of a scroll list** has its stroke cut by the scroll (`strokeclip`), but only in the full gate run where an earlier scene changed the state; a `--scene` run alone passed (PR 2679, fixed in issue 2685 follow-up). Put the card in a holder with a few px of room on every side. And size a centred row of fixed-width cards from the list's real inside (both its UIPadding sides): the Build window's tub cards were drawn for a list 10 px wider than its inside, overflowed and lost the left outline (issue 2801). A list that `windowBig` grows ends exactly at its last row, so the last row's outline needs bottom room inside the list too (a UIPadding on the list's inside frame; issue 3253: the booth's Snow Globe button, the Snow Globe's roll cards at the top).
- **A Border outline draws outside its piece,** so a ringed row in a tight list runs over its neighbours and a rimmed round is bigger than its size says (issue 3306: the leaderboard's own row ring reached the tabs, and the rank badge's fill showed beside its rim). In a tight row draw a ring or rim as a filled shape with the fill shape inside it (`BoardScreen` rimmed, switch `boardTidy`).
- **A text outline thicker than half a letter's hole leaves a light dot in it** (Roblox folds the stroke there; a thicker one makes the dot bigger). Never thicken an outline to fill holes: the switch `inkPlugs` (UI/TextInkPlugs, issue 2715) fills them for every text outline. Its copies are TextLabel children of the words, so find a button's words by name, not by class.
- **A wrapped label grown by AutomaticSize in a window that scales to fit** can flip the window between two scales (gate `jitter`): at one scale the words take one more line, the window shrinks, the line goes, it grows back. Give such text a height in design px from `TextService:GetTextSize` with about 1.2 slack (CatPassInfo, issue 2815).
- **"Code is too complex to typecheck"** in a big module after adding requires: move a block into a top-level helper.
- **Cast `FindFirstChildOfClass` results** (`:: UIGradient?`) before setting properties.
- **StyLua only on your own files** (run as `CLAUDE.md` says); on all of `tools/cloudcheck` it rewrites shims.
- **The gate's phone is 844 px wide; Studio's iPhone 14 game view is 749 x 388 and a Galaxy A06's 705 x 338.** A piece placed beside a card can fit at 844 and have no room on the device (issue 3212: the recap's waiting cat faces beside the wide card). Run such a scene at `a06dev` and `smallphonedev` too, and make it fail when the piece is missing, not only when it overlaps.
- **A window that sits small on a phone** (issue 3239) is listed in `shared/PhoneFillRules.luau` (switch `phoneFill`): its redraw asks `Window.phoneWidth` for a wider card, and `Window` draws it up to 1.4 times larger where the room allows. Such a window's scale is no longer `Kit.screenScale()`: words sized in screen px must go through `Kit.shrinkToFit` (it follows the larger scale), and a window in a tab group must not grow (its tabs share one scale). The gate scene `PhoneFill` fails a listed window under its least share of a phone's free width.
- **A board's SurfaceGui in the world is not under the PlayerGui,** so `warmTheme` never recolours it and `Kit.INK` stays purple there: give world board text the warm ink itself (UI/BoardReadView, issue 3315). Its screen is small (the What's new board is 5.4 by 5 studs): three rows is what reads from a walk away.
- **A window's list that moves by 1 to 3 px as it opens** (issue 3868) is a size read at the wrong moment, not rounding to allow for: a size divided by the open's pop comes back a hair over a whole number, so `ceil` or `floor` it with `WIDE_NOISE`; the tab row is built after the window is first placed (`Window.tabsComing` keeps its room); and room windowBig gave a list is still room for the tab's fill (`heldBare`). Trace every pass of `keepOnScreen` over 24 opens at `a06dev` (scene `WindowSteadyPopPetsTimes`) before widening a scene's slack.
- **A yellow arrow over a price or a word** (issue 3884): any new pointing arrow takes its turn and its place from `UI/ArrowRoom` and `shared/ArrowClearRules` (switch `arrowClear`): one shows at a time, clear of buttons and words, never on a paid offer. A new paid HUD offer adds its frame's name to `PAID` there. Dev-state gate sizes keep every switch on, so prove a scene fails with the switch off at a plain size.
- **An arrow whose target moved** points at nothing; a UI change near the start re-runs the tutorial on a phone.

## Files here
- `tools/`: `town_map.py` (the town map picture). `past-work/`: one-off deliverables of past issues (the device table of issue 2380, the board tidy picture of issue 3306); a new one goes there, named with its issue number.
