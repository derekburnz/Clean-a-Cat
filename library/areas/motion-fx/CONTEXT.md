# Motion-FX: effects, animation, sound and video cuts

One job: make one `vfx`, `animation` or `sound` issue (or a store video cut) client-side and cosmetic, inside the phone budgets, behind a switch, merged and seen on dev. Works with R6 and R15.

## Inputs
- Working: the issue, `docs/vfx/clean-a-cat/effects-list.md` (every effect, moment, budget and switch) or `docs/audio/clean-a-cat/sound-list.md`, `docs/art/style-guide.md`. Moment names and model parts: `motion-hooks.md` here.
- Derek's preferences, always: `library/vault/preferences/ui-and-look.md`, `library/vault/preferences/wash-loop.md`. Also the pages this issue's Read first or its vault comment names (table: `library/vault/README.md`). A PR that goes against one is sent back.
- Look skills, on every vfx or animation issue (`rules.md` section 8): `animation-vfx`, `roblox-mobile-playtest`; for rigs or meshes also `blender-core`, `blender-asset-qa`. The issue's Look skills field names them.
- Reference, by kind of work:
  - particles, beams, glows: `vfx.md` here, skill `animation-vfx`, `roblox-mobile-playtest`
  - character, customer or prop motion: `animation.md` here, skills `animation-vfx`, `roblox-characters-animation`
  - sound or music: `sound.md` here, skills `audio-pipeline`, `roblox-audio`, `find-resources`
  - store or social video: skill `page-video` (review rounds, cut, music sync, sound effects), `video-tools/README.md`, `library/areas/growth/playbooks/short-video-format.md`
  - any Luau: `luau-conventions`
  - over budget or stutters on a phone: `roblox-performance`

Do NOT load: server code, other areas' folders.

## Owns
`src/client/Effects/`, `src/client/Audio/`, `AudioController`, `EffectsController`, `assets/clean-a-cat/{anim,vfx,audio}/`, `docs/vfx/`, `docs/audio/` (with the license log). `UI/HUD/ShowHow.luau` and `shared/ShowHowRules.luau` belong to ui and gameplay: claim a part and say so in the PR.

## Process
1. Need a hook (a moment, a rig step, a UI anchor)? File a gameplay issue; effects only listen.
2. Effect groups batch into one PR, each behind an off switch (a new file `src/shared/LiveFlagSwitches/<key>.luau`, never a line in `LiveFlags.luau`) with its go-live file `docs/growth/go-live/<key>.md`. Keep the effects or sound list current in the PR.
3. Gate, budgets on a phone profile, Review-QA, merge, seen on dev.
4. Uploads (animations, textures, sounds) go through `upload-asset.yml` under the group, dispatched by a gameplay or tools thread.
5. Video: growth plans the shots, a task thread on the PC records real gameplay on a local build, this area cuts with `video-tools/` (ffmpeg). A cut made on the PC reaches the shared folder through `library/_tools/pc-inbox.sh` (PC `send`, cloud `get`). Derek watches before any upload or post.

## Check
- Budgets met on a phone profile, Reduced Motion respected.
- No more than three flashes a second, no full-screen flash, nothing scary.
- `prepush.sh --screens` passes (`library/_shared/rules.md` section 4), Review-QA PASS, seen on dev.

## Rules of the lane
- Effects only listen: never fire remotes, change gameplay state or move a part the server moves.
- Every animation and texture published under the group; no id from another creator. Every sound file has a license row; licensed Creator Store music never goes in an off-platform video.
- Look: soft and cosy. No stink wisps. Lilac means special customers. Ink is warm berry brown (#662E37, switch `warmTheme`), never a purple outline (Derek, 2026-12-09, `library/areas/ui/CONTEXT.md`). Stars and sparkles use `Icons.IMAGES.Star` or `.Sparkle`. Neon only on small deep-coloured gems.
- Store video: real gameplay only, no on-screen text, no Robux price, sale badge or coin count, smooth takes.

## Known traps
- **The 200 local limit** hits the big Effects and Audio init files: require inside functions.
- **Specs cannot use Instance.new, events, CFrame or TweenInfo;** requiring UI/Kit from Effects breaks them (UI/HUD/Icons and UI/Comfort are fine). Keep maths in pure functions. A frozen table indexed by a string needs `{[string]: boolean}`.
- **Every budget field must exist in every tier,** or that device errors.
- **Tagged templates in ReplicatedStorage carry tags:** check an instance is under Workspace before treating it as live.
- **A model from the server arrives empty** (issue 4925): `DescendantAdded` names it before its pieces are here, and one `task.defer` later only a few are. Look again as pieces arrive. A copy cloned on the device is whole at once, so the counter can look right while a helper's stand does not.
- **Instance-keyed tables leak:** drop on `Destroying`, sweep keys no longer `IsDescendantOf(game)`. Never scan `Workspace:GetDescendants()` per event; collect in a DescendantAdded watcher.
- **Hide figures with each part's own Transparency** (saved and restored), not LocalTransparencyModifier, which CustomerWalkController writes.
- **Camera effects** save and restore the camera type and subject on skip, on a destroyed target and at the end. A skip tap ignores `gameProcessed` input except gamepad A.
- **A looping tween on a property a one-shot also uses** is cancelled and must restart itself.
- **Turning off a Humanoid state globally** can break hidden ladders.
- **Animations that work in Studio but not live** are owned by the wrong creator.
- **Selene rejects `Vector3.yAxis:Cross(...)`;** use `Vector3.new(0, 1, 0)`. Annotate a table read before comparing with nil; guard `script.Parent.Parent`.
- **Keep FOAM_MIN 3** in `Effects.stream`. Moment payloads start with the model; dragSpeed is studs per second.
- **A first diagnosis from code can be wrong** (1595 was lying poses folding legs flat). Get Studio numbers in your own Studio check (`library/_shared/rules.md` section 6) before a second guess.
- **A scripted string replace after StyLua** can silently match nothing: assert the old text is there.
- **CI judges the merge with main:** a red gate can be main's own.
- **Choppy recordings** are usually the capture tool (`video-tools/recording-tips.md`).
- **Set local switches before Play and snapshot the room before recording:** spaInside is read at server start, and one take was redone.
- **Shell:** never leave a bare `cat` reading stdin; wrap gate steps in `timeout`.
- **Claws are tiny and near white** (issue 3180): about 0.057 studs thick in the tub and 0.085 apart. Size a mark from the claw part's own thickness, never in fixed studs, or neighbours merge.
  - Without Studio, `tools/claw_glow_sheet.py` draws the close-up from the model files with the marks on top.
  - To smoke test an effect's logic, a UI gate scene file can build a test cat and fire Moments. Delete it after.
- **A keep-clear zone is one exact rule in the part's own frame** (issue 3336). The old foam guard left the shoulders, neck and upper back bare on every cat. Say what stays clear as a plane and a line in the head's frame, and count what the rule drops per area before you trust it.
  - Without Studio, `tools/foam_wrap_sheet.py` draws the coat on the tub cats before and after; `--check` lays it on all of them.
  - A layout that takes more than a millisecond or two takes a `pause` callback and is worked out over a few frames.
- **Hints on world points are gate-checked** (issue 2385). The gate's camera projects only in a scene that calls `UIShim.setProjecting(true)`. `uigate-scenes/WashHints.luau` fails a hint that leaves the cat or the safe area.
  - Size a motion from the cat's box on the screen, never in design pixels alone. A phone shows the cat about 110 x 150 px.

## Files here
`vfx.md`, `animation.md`, `sound.md` (per kind of work); `video-tools/` (cut scripts, shot lists, recording tips); `tools/` (look sheets drawn from the model files); `page-video-takes-*/` (store video takes, 1798).
