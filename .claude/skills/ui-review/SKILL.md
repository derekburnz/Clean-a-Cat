---
name: ui-review
description: "Use before building, changing or reviewing any screen, HUD piece, card or toast in src/client/UI, and before signing off a UI PR. Not for single engine API questions (the name-only skill roblox-ui) or the stud look (name-only roblox-ui-genre-studs); layout and fit: roblox-gui."
---

# UI review

The house rules for the game's screens, in one place. Use it with:

- `roblox-gui` for layout, safe insets, input, gamepad focus and cleanup (the engineering rules).
- `roblox-ui-genre-studs` for the simulator look (outlines, colour meanings, HUD zones, motion numbers). Its numbers are starting values. Where it and the game's own theme differ, the game's `Kit.luau` and this file win.
- `roblox-ui` when you need how one engine API works (StyleSheets, flex layouts, CanvasGroup, RichText). `roblox-input` for controls, the Input Action System and button prompts per device. On text filtering, `remote-security-checklist` wins over both.

Derek's dated calls for this game come first: `library/vault/preferences/ui-and-look.md` and `library/vault/preferences/menus-and-windows.md` (plus `wash-loop.md` for anything on the wash screen). Read them before building and before signing off; where this file and a dated call differ, the call wins.

These are the owner's default tastes from a first game. Setup confirms them, and the game's style guide may change them.

## 1. Boundaries
- The UI is a view. It reads the state it is given and reports presses. It never fires a remote and never decides an outcome. A Claim button shows "..." until the server says the claim happened.
- Logic that can be tested goes in a pure module with no Roblox services, so it can be unit tested without Studio.
- Colours, sizes and fonts come from one `Kit.luau`. No hex codes in a screen.
- No pure purple (Derek, 2026-12-09, issue 2543: "It's just very clashy, the pure purple. Don't use that design."). The window look is white and soft pink: cream or white body, soft pink title band, raspberry panels, a warm berry brown ink (662E37) for text and outlines. No lilac bodies, deep purple panels or purple outlines in new UI; the switch `warmTheme` maps the old ones (`WarmThemeRules`). Only the Epic rarity colour stays purple; Special is ruby red (issue 5219).

## 2. Standing rules
- **Brief by default.** A screen shows the one thing the player needs; details sit behind a tap. Hide rows and pictures that say nothing new.
- **Pictures over writing** where a picture says it.
- **HUD status is outlined text with no box.** Only pressable things look like buttons. A number with a plate behind it reads as a button.
- **A red "!" or count means something to claim or new to buy.** Never light it for news the player cannot act on. A buy button the player cannot afford yet is the one clear red of `UI/ShortLook` (Derek, 2026-12-16, issue 3372; before that grey, which the warm theme drew pink); anything locked, owned or not usable is grey.
- **Fewer pop-ups.** No banner for every small event, and none while a full-screen menu is open except warnings and purchase confirmations. Many rewards at once get one Claim all and one summary.
- **One window at a time.** A new window replaces the old. It closes on its X, its key or a tap outside, and a window opened from another goes back one step (Derek, 2026-12-16 and 2026-12-23; `library/vault/preferences/menus-and-windows.md`).
- **No menu opens by itself.** The player opens every window. A window that pops open unasked reads as an ad and gets closed unread.
- **Tutorial steps are tapped by the player:** dim the screen, point an arrow at the one thing to press and wait. Never press it for them, and never auto-open the menu the step is about.
- **Clear wording.** A description says exactly what the item gives (numbers, durations, contents). A rename reaches every label.
- **Original art only**, and no placeholder characters in mockups.

## 3. Sizes and fit
Check every changed screen on a phone (about 844 x 390), a small phone (about 667 x 375), a tablet, a desktop and a 1080p console view.
- Anything pressable is at least 44 real pixels in both directions on touch and at least 36 with a mouse. The X on a window too.
- Body text stays at 14 or more after scaling; nothing renders under 9 real pixels. TextScaled labels get a `UITextSizeConstraint` with a sensible minimum.
- Nothing runs off the screen or under Roblox's top bar, the thumbstick (bottom left) or the jump button (bottom right) on touch.
- Two things that can show at once do not overlap. Reflow before you shrink.
- Long names and big numbers fit: try a 20-letter name and "$1,234,567,890".
- Every menu scrolls on touch, and sideways scrollers get arrows.
- Responses are instant: no visible wait after a press, and images are preloaded rather than loaded on open.
- Scale for the big frame, Offset for padding, strokes and icons. Pin shapes with `UIAspectRatioConstraint` and cap them with `UISizeConstraint`, so a window does not stretch across a wide desktop.
- A phone is not a small desktop: collapse two columns to one and scroll before you shrink text. Check a tall phone as well as a wide one.
- **The player's Roblox settings win** (#181). Read them through `UI/Comfort.luau`, never per screen:
  - *Text size* (`GuiService.PreferredTextSize`, up to Largest). Roblox draws fixed-size text bigger itself; leave room with `AutomaticSize` or `TextWrapped`, keep `TextScaled` off body text (it ignores the setting) and never set `MaxTextSize` below the normal size. It adds up to 14 screen pixels to every word (issue 4512), so words on or beside a picture are held with `TextRoom.hold` or `Kit.keepSmall`. The UI gate's `phonecomfort` and `a06bigdev` sizes draw every screen at Largest.
  - *See-through backgrounds* (`GuiService.PreferredTransparency`, 0 means solid). Every see-through panel goes through `Comfort.backdrop`.
  - *Reduced motion* (`GuiService.ReducedMotionEnabled`): see section 4.
  - *Input in use* (`UserInputService.PreferredInput`, through `Comfort.input` and `Comfort.onInputChanged`). Swap prompts and layout on it, not on `TouchEnabled`.
  - *Safe areas*: words and buttons sit in a gui with `ScreenInsets = CoreUISafeInsets`; only edge art goes full bleed.
  - *Controller prompts* show the button picture for the device (`InputActionLabel`, or `UserInputService:GetImageForKeyCode`), never a keyboard letter on a gamepad.
  - *Vibration* uses `HapticEffect` (`HapticService` is retired), is short, and is skipped when Reduced Motion is on.
- **Console from the sofa:** a player 8 to 10 feet from a TV can read every word and reach every control with the D-pad, A and B alone.
- Nothing important depends on hover (touch has none). On a controller every button is `Selectable`, the window picks its first button when it opens, focus is easy to see, D-pad moves in a sensible order and B closes.

## 4. Look
- One font pair. Buttons use one component, and colour keeps its meaning: green buy or claim, red close or can't afford yet, gold rare or featured, grey owned or disabled. A grey must be neutral (no lilac in it), or the warm theme draws it pink. A green picture never sits on a green button (issue 3283): give it a white badge.
- Motion: windows pop in and close fast (under 0.2 s). Press feedback is a scale, not a size change. Nothing with text pulses forever. Check `GuiService.ReducedMotionEnabled` before shakes, bobs and long tweens.
- Other small transitions take about 0.12 to 0.3 s; window open and close stay under 0.2 s. Save Back, Elastic and Bounce easing for reward moments. Cancel the old tween before starting a new one on the same thing.
- Show the press was taken: pressed, disabled, waiting ("...") and failed states where they apply. Show real progress when there is any, never fake progress.
- A reward moment goes in order: the result, then the reward, then the sparkle and sound, then details, then one clear next button.
- Layers stand apart (issue 1502, Derek 2026-12-02: "stop using light on light on light for backgrounds"). Page, window, panel, card and control each stand apart from the one under it: their fills differ by at least 1.25 to 1, or the upper one has a solid ink edge (2 px or more, 3 to 1 against the fill under it). Never three pale fills in a row with nothing between them. A card on a pale panel gets an ink edge or the panel goes deeper (`Contrast.PANEL`); a picture tile takes a solid mid tone (the Build window's sky blue), not cream on white. Pressable things get a solid fill, never white on white. Check: `Design-Agent/contrast-1502/layers.py` in the shared folder over the gate's scene dumps (the dev state run of `prepush.sh` writes them to `/tmp/uigate-devstate/scenes`) must report no hits.

## 5. Anti-slop check
Adapted from the anti-slop rules in [izzyfrm/roblox-ui-skill](https://github.com/izzyfrm/roblox-ui-skill) (MIT, licence in `LICENSE-anti-slop`) and the list in `roblox-ui-genre-studs`, rewritten in our words. Treat each as a defect unless the design asks for it:

- a card around every group, cards inside cards, or big empty padding;
- an outline on things that are not pressable and not the window itself;
- glow, blur, gradient text or extra shadows added to fill space;
- more accent colours than the screen's header colour plus the button meanings;
- every button the same size whatever its importance;
- pills or badges on everything;
- a permanent upsell button or a timer that nags;
- more than one looping idle motion on screen (pulse, bounce, shimmer): keep one, on the thing the player should do now;
- a red dot or NEW tag that does not clear once the player has seen what it points at;
- lasting HUD pieces, banners or tips in the middle of the screen, which belongs to the game;
- one window with its own close button, back behaviour or tab style when the others share one;
- replacing a working screen with a new one when a fix would do, or dropping a working button or piece of information on the way.

Then ask:
- Does it look like this game and not a generic simulator?
- Did decoration replace good layout?
- Is there anything the player does not need right now?

## 6. Fixing an existing screen
Adapted from the debugging rules in the same izzyfrm repo. Look before you rebuild:
- Check for a second copy of the same gui, connections made twice, wrong `DisplayOrder` or `ZIndex`, a wrong `AnchorPoint`, `AutomaticSize` fighting a fixed size, stretched images, two tweens on one thing, and a hidden frame still eating presses.
- Before renaming or moving an instance, search the code for its name (`WaitForChild`, `FindFirstChild`, tags, attributes). Do not break code to tidy the tree.
- Fix the cause (anchor, layout, padding, constraints), not one more offset that only suits one screen size.
- Order: what works today, structure, fit on every device, look, motion, input, then replay the game around it. Do not decorate a broken layout.

## 7. Known traps
- Before signing off, walk the list of problems we keep catching in `playtest-report` section 7 (text sticking out, clutter, untappable buttons, pictures a young child can read). Most of the UI ones are there.
- **A UIGradient on a TextLabel or TextButton tints its text as well.** Put the letter on a child label.
- **`Active = true` on a Frame does not stop buttons under it firing.** A popover must be a blank button itself or hold a full-size blank sink button.
- **`GuiObject.AbsolutePosition` is measured below the top inset** even in a gui that ignores the inset. Anything placed from a world position needs the inset added.
- **A gui with `ScreenInsets = None` puts text under the phone notch.** Keep words in a safe-area gui and only edge art in a second gui.
- **ScrollingFrame canvas numbers are on-screen pixels** under a UIScale. Multiply design pixels by the scale.
- **SurfaceGui axes are not the part's axes.** On the Top face of a default-oriented part, the canvas top left is the part's (-X, +Z) corner, canvas +X runs along part -Z and canvas +Y along part +X. Probe a face in Studio before drawing on it.
- **SurfaceGuis that hold sliding pieces** need `ClipsDescendants = true`, or the pieces draw past the part.

## 8. Device check in Studio (a must before a screen is signed off)
Roblox ships its own Studio skills, and the Studio MCP serves them through `list_roblox_skills` and `get_roblox_skill` (Studio 0.748; the old `skill` tool is gone). The thread that built the change runs them, in its own Remote Control session on the PC (`library/_shared/rules.md` section 6).
- **Device check, every screen:** `rbx-device-simulator-lua` captures the screen at four presets: iPhone 14 (the same 844 x 390 screen as the owner's iPhone 12), iPad 10th gen, Xbox One and an average Windows PC. A screen is not signed off until Review-QA has seen all four captures from a build of the change, not only the HTML mockup. The captures go in the playtest report (see `playtest-report`).
- The emulator sets the screen size and the graphics level only, not a phone's speed. Treat its frame rate as the PC's.

## 9. Before you open the pull request
- The gate passes: `prepush.sh --screens` (`library/_shared/rules.md` section 4).
- A visible change has a before and after picture or an HTML mockup saved in the repo or the shared folder, and the pull request says what to look at in Studio.
- The pull request quotes the owner's words for the ask it answers.
- A change to the tutorial or first session sits behind an off switch.

## 10. Easy for little kids (tool pick 6, Derek 2026-12-05)
Many players cannot read yet. Run this on every screen, card and hint before sign off. A "no" is a finding.
1. **Cover the words.** With every word hidden, can a child still tell what each button does and what each reward is? Every action, bonus and reward has its own picture.
2. **One thing to press.** Each screen has one main button, bigger and brighter than the rest. Closing is always the same X in the same corner.
3. **Digits over words.** Amounts are a picture with a number ("x5", "+10%"), never a sentence. Time is "30 min", not "half an hour".
4. **Colour is never the only sign.** Each state also differs by shape, size, a tick, a lock or a tag (today, next, done; owned, locked).
5. **Big enough for small hands.** Taps are 44 real px or more with 8 px between them; nothing to press sits under the thumbs' resting spots or at the very edge.
6. **Show the action.** A hint shows a finger doing the thing on the spot (press, hold, rub, drag), then gets out of the way the moment the player touches.
7. **No reading to recover.** A mistake never needs a sentence to fix: the wrong tap does nothing bad, and anything taken by mistake can be put back.
8. **No tricks.** No timers that rush a buy, no button that swaps places, no "are you sure you want to miss out". Odds show before any paid random item.
9. **Same picture, same meaning.** A coin, a crate or a tick looks the same everywhere. A new picture is checked against the ones in `Icons` first.
10. **Motion and sound can be turned down** and nothing is told by sound or flashing alone.

## 11. Clear at a glance (Derek 2026-12-19, issue 3587)
Derek's calls: `library/vault/preferences/window-parts.md`; check page `library/vault/recurring/unclear-menu-parts.md`. Derek on the Winter Bells and Snow Globe windows: "its not clear what epic / the crate even is ... not sure what +50 or the calendar buttons are for ... the gacha globe isnt even clear your supposed to click into that". Pictures first (section 10) never means pictures alone: every piece must also say what it is. Run this on every window before sign off, on a picture of it, as a player who has never seen it. A "no" is a finding.
1. **Name every thing.** A picture, number or chip with no name beside it is a riddle ("+50", a calendar, "Epic+ 12%"). Give each thing its name ("Daily gift", "Snow Crate") and one plain line of what it is ("A pet! 12% Epic or better").
2. **Buttons say their action.** A button holds a verb or a price: Open, Take, Buy, Odds, Back. A bare picture button is fine only for the X and the standard top row icons.
3. **Doors look like doors.** A way into another window is a titled card with a big Open button, never a lone picture tile.
4. **Balance in the top right corner.** A window where a currency is spent shows the player's amount in its top right, under the X (the HUD's coin pill does this for coins).
5. **Dates and timers top left,** small, under the title ("Event ends Jan 3"), never in the middle of a row of buttons.
6. **One card per thing, the same shape.** Offers share one card layout: picture on the left, name and line in the middle, buttons on the right. The most important card is first and biggest.
7. **Every section of the window is as clear as the top.** Lower sections (pity, shard shop, results) get a title and their own card; no loose rows of chips and prices.
8. **Odds read like a table.** The odds button says "Odds". The odds page is dark words on white cards, one card per rarity with its colour as the head, the item on the left and its chance on the right, and the notes in their own card.
9. **Dark ink on light cards.** Body lines on a pale card are dark ink (`Kit.INK`); outlined white is for titles and buttons.

**How to look:** render the window's gate scene and read the picture, do not judge from code. `node uigate.mjs --profile desktop --scene <Scene> --out /tmp/look` writes SVGs; `library/areas/gameplay/tools/shot.js` turns them into PNGs. Check `desktop`, `ipadpro` and `a06dev` (the shortest phone), and add a scene that scrolls to the lower sections (`EventClear.luau` scrollTo). Then run `design:design-critique` on the PNGs as a second read; this section and Derek's calls win where it differs.

Outside game UI skills looked at for this (2026-12-19): gamedev-skills/awesome-gamedev-agent-skills `game-ui-ux` (Apache-2.0) and omer-metin `game-ui-design` cover layout, scaling and safe areas, which `roblox-gui` already has; neither covers menu clarity, so this section is ours. Not copied.
