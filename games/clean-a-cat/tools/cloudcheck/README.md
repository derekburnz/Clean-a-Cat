# tools/cloudcheck: tests and screen checks without Roblox Studio

Node 20 or newer only, no Rokit tools and no Studio. It runs on any PC and in the cloud, and CI runs it on every
pull request (the jobs `quick`, `motion` and `ui` in `.github/workflows/check.yml`, added up by the required job
`tests`).

```
cd games/clean-a-cat/tools/cloudcheck
npm ci                       # once
npm test                     # tests/specs/*.spec.luau, one fresh Luau state per spec file
npm run analyze:tests        # strict type check and lint of src/ and tests/, Roblox API types included
npm run linecheck            # the customers each device builds: whole when built, no part left behind on any walk
npm run linechecks           # its three runs (--jointed, dev's switches, --motion) side by side, as CI and prepush.sh run them
node ringcheck.mjs           # every town station ring walked onto and off: its window opens and closes (--selftest, --on k,k, --off k,k, --verbose)
node mapcheck.mjs            # every spa plot with its street walkable from the spawn (--selftest: proves it catches a block)
npm run uigate               # the UI gate at desktop, laptop and phone sizes, plus the phone at the largest text size
npm run uigate:tablets       # the same on iPad mini, a 4:3 iPad, iPad Pro, a 16:10 Android tablet and a Fire 7
npm run uigate:devices       # a 10th-gen iPad, the smallest iPhone, a small Android phone and a console
npm run uigate:devstate      # the phone, the small phone, the shortest phone (a06dev), the iPad mini, the Fire 7 (fire7dev) and the phone with a notch (notchdev) with every switch dev has on (all but dev-switch-hold.txt), plus the small phone as is
npm run uigate:gated         # the three sets a pull request is gated on (uigate, tablets, devstate) as one run, one size per core
node uigate-pick.mjs         # the quick screen check (prepush.sh --screens): scenes picked from the diff at every gated size, about 8 min; --dry lists them
node uigate.mjs --names      # every scene name and the file that adds it
npm run check                # everything CI runs
node run-tests.mjs --filter Guard        # one spec
node uigate.mjs --profile phone --scene Example --out /tmp/look   # one scene at one size, pictures in /tmp/look
```

| File | What |
|---|---|
| `run-tests.mjs` | Builds the instance tree from `tests.project.json`, loads every ModuleScript with its own `script` and `require`, and runs `tests/StudioRunner.luau` as Studio would. Exit code 1 on any failure. |
| `analyze.mjs` | The Luau type checker (the engine luau-lsp wraps) in strict mode, with the Roblox API definitions. Also compiles every module at Roblox's optimization levels, so a file over Luau's 200 local limit fails here. |
| `rojo-tree.mjs` | Rojo project file to instance tree. |
| `roblox-shim.luau` | A small fake Roblox (`game`, `task`, `Enum`, `Vector3`, `UDim2` and friends) for pure modules. DataStores, Players events and `Instance.new` in the world are not there on purpose: a module that needs them is tested in Studio. |
| `world-shim.luau`, `ui-shim.luau` | The fuller fake Roblox the UI gate uses: a client with PlayerGui, camera and input, signals on a virtual clock and Roblox's 2D layout. The camera puts every world point off the screen unless a scene calls `UIShim.setProjecting(true)` (issue 2385, the WashHints scenes): then `WorldToViewportPoint` projects through the camera's CFrame and FieldOfView. |
| `uigate.mjs`, `uigate-checks.mjs` | The UI gate: builds the real UI (`src/client/UI`) at each screen size, opens every scene and fails on buttons too small to tap (44 px on touch, 36 px with a mouse), text under 9 px, anything off screen or under Roblox's top bar, more than two fonts, and anything that keeps flickering once settled. `pillfit` (issue 1599) is a word whose letters and outline cross the round end of the pill it sits in, measured at the height its capitals reach, with 2 px to spare: it fails the gate at the sizes run in dev's switch state (phonedev, smallphonedev), where the pills are the ones a player on dev sees, and is a warning at the default switches until those pills' switches are on everywhere. Issue 2317: `centre` fails a window whose middle sits more than 2 px from the screen's middle across; `coverpct` is a word with a "%" (odds, a bonus) that hides more than 15% of a window's picture, gated in dev's switch state like `pillfit`; `coverpic` is any other word or drawn button doing the same (a count plate or "Zzz" over a portrait), gated at every size since issue 2398; a word on a solid panel that already lies over the picture (a card popped up over the town map) hides nothing more and is left out. The fake `TextService:GetTextSize` measures each font by its own widths, as the labels are drawn, so a row the game sizes from a measured word is laid out here as it is on a device. |
| `linecheck.mjs`, `linecheck.luau` | The line check (issue 1579): with every switch dev has on, the server's own `FigureService` writes a door line as records and the game's own `CustomerLineController` and `CustomerWalkController` build and walk the customers. Fails if a customer is built before all of its model has arrived, is short of a piece, or has a part that moves against it during a walk in, a step up, a leave or a hand-over to a helper. It also splits one customer the old way on purpose and fails if it does not see that. With dev's switches the customers are the flat models (switch `flatCustomers`, step two), drawn by `Spa/FlatFigures` with Motion-FX's `CustomerFigure`: then every part must also stay exactly in its piece, every piece on its joint and the carrier on the hand, a leave is walked off, and the owner waiting by the door is checked. `--jointed` turns `flatCustomers` off and checks step one alone with no slack. `--motion` starts the game's own `EffectsController` as well, so the crate's set-down and the cats' idles play on those customers; then the dev game's own split counter (`FigureWatchController`, switch `figureWatch`) is the judge: no customer built on the device may count as split, and the one split on purpose must. |
| `mapcheck.mjs`, `mapcheck.luau` | The map check (issue 1803 item 16, a one week trial from 2026-12-08): each spa plot model with the street the game lays under it is walked from `SpotSpawn` on a 1 stud grid (a cell is open when a ray finds a solid top and a body column fits above it; neighbours join when their tops differ by a step of at most 2 studs). Fails when a place people stand (spawn, line mats, counter places, pick up, opening, back doors) has no floor, no room or no walk from the spawn, or when a station, stand or board has nowhere to stand within 7 studs. `--selftest` blocks each plot's first line mat and passes only when all three are reported. |
| `ringcheck.mjs`, `ringcheck.luau` | The ring check (issue 3593): with every switch dev has on, the server's own `TownMapService` stands the stations on the town square and the real `WalkUpController` (with the stall, gift card, mailbox, advent and board controllers) draws their rings. A character with a cat waiting at the door (issue 3309) stands far off, steps into each ring's middle (a window must open) and out again (it must close), before and after the free pet gift is claimed; then every hand prompt a station still shows is pressed and the character walks away (the window must close). With ringBack on, every ring of a stand that steps back must keep its inner rim off the tan road round the fountain (`TownPropRules.ROAD_EDGE`; issue 3600). The stations come from the code, so a new one is checked with no edit here. `ringcheck-known.txt` lists findings that already have an open issue (they print as KNOWN; the fix removes its line). `--selftest` turns `ringDoorCat` off and passes only when every ring visit is reported. About 50 seconds; ProximityPrompt `Triggered` is live in `ui-shim.luau` for it. |
| `uigate-scenes.luau`, `uigate-scenes/` | What the gate opens. `setup()` starts the UI as `Controllers/UIController` does; each entry in `SCENES` opens one window. **Add a scene for every new window** as a file of its own in `uigate-scenes/` (copy `Example.luau`; issue 2246), never as an edit of `uigate-scenes.luau`. |
| `uigate-window-allow.txt` | (issue 3594) Two window checks Derek kept seeing on his phone. `loadsin`: ui-shim's window watch counts each window (`HUD/Root/<name>/Holder/Card`) on the first frame it is drawn and again 0.5 s on, only what is on screen; it fails when the window gains 4 pieces and a fifth of what it showed, 2 pictures or 3 words in that time, or when 3 or more of its first frame's pictures were never preloaded (`ContentProvider:PreloadAsync`) before it opened: on a device those come down one by one while the player watches. Every scene counts as a first open after the join: what the join preloaded is warm, what an earlier scene preloaded is not. A window shown while the scene's own code still ran after it (a tab tap, new data) is skipped. `emptyspace`: from the top of a window's body to its card's bottom, a band with nothing drawn (no word, picture, filled button or filled box) taller than 56 px and 18% of that height. Both are gated in dev's switch state and warnings elsewhere, like `pillfit`. A line `check scene window # reason` (`*` for any) keeps a finding in the report, marked allowed, without failing: for a window that grows in on purpose, or a known case until the pull request that fixes it lands. |
| `uigate-pick.mjs` | (issue 3702) The quick screen check for a pull request. Picks the scenes a change reaches from its diff against main: every scene of a changed scene file, scenes that name a switch key on a changed line of `src/`, and scenes that name a changed `src/client/UI` module (or one requiring a changed `src/` module), its window (`ShopWindow` as `"Shop"`) or a `UI.<function>` that calls it; plus the smoke set (Shop, Pets, Settings, Quests). Capped at 20 scenes (`--max`), built at all 18 gated sizes one per core, about 8 minutes on a 4 core cloud box. A picked list is an order the full gate never runs, so each new finding is built again alone (after only its own file's earlier scenes) at its size: it fails only if it holds there, otherwise it is printed as an order note for the nightly run. A change to the gate, the shims or a module most windows use (`Window`, `Kit`, `HUD`, init) is marked WIDE: the run is a sample and the nightly full gate is the real check. |
| `uigate-baseline.json` | Known findings that do not fail. Starts empty; keep it that way where you can. `node uigate.mjs --update-baseline` rewrites it from a full run. |
| `enum-keep.txt` | Enums kept in the type definitions (the full list is too big for the WebAssembly checker). Add a name here if you see `Unknown type 'Enum.X'`. |

The gate writes a report, a picture of each scene (SVG) and an `index.html` to the `--out` folder (default: the
system temp folder), never into the repo. In CI they are kept for a week as the artifacts `uigate-report-<machine>`
(the machine ids in `check.yml`). Every size is built in fixed parts of the scene list, each in a fresh state: eight for
a size in dev's switch state, two for the others (`partsOf` in `uigate.mjs`, issue 3865). `--sizes notchdev --parts 5-8`
builds and checks some of them, which is what each machine of the `ui` job does; `--names --plan` prints which scenes
each part holds, and `tools/check-sizes-test.sh` proves the machines build every scene of every size once.

## Comfort settings run
`phonecomfort` is the phone again with Roblox's largest text size and fully solid backgrounds
(`GuiService.PreferredTextSize = Largest`, `PreferredTransparency = 0`) and the `comfortSettings` switch on, so every screen is checked the way a player
who picked those settings sees it (#181). Roblox does not publish how much bigger each text size draws; the shim uses
1.15, 1.3 and 1.5 for Large, Larger and Largest (`TEXT_SCALE` in `ui-shim.luau`) until a Studio measurement replaces
them. Text that outgrows its box shows as a `fit` note, like on every other size; taps, tiny text and anything pushed
off screen or under the top bar fail as usual.

## Limits to know
- The runtime is `@luau-rs/luau`, Luau compiled to WebAssembly. The real type gate is still `./check.sh` with the
  pinned luau-lsp, which CI also runs. Green here means "very likely fine"; red here means "definitely look".
- Each spec file runs in its own fresh Luau state with the garbage collector stopped: in one shared state the
  WebAssembly build can fail tests that pass alone. If a spec fails here but passes with `--filter` and in Studio,
  suspect the runtime first and say so in the pull request.
- `analyze.mjs --tests` fails a `*.spec.luau` file over 100,000 bytes: past about 120,000 the checker gives up on
  the whole file. Split big spec files early.
- `Enum.X` for an enum not in `enum-keep.txt` type checks as `any`. `script.Parent.Foo` outside `require()` is
  typed as `Instance` here.
