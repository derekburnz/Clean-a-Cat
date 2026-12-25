# Issue body (how the coordinator writes a small task)

Everything starts as an issue on `derekburnz/Clean-a-Cat`, research included. Pick the form that fits: **Task** (build or change something), **Bug** (something is broken), **Research** (a question to answer before building) or **Claim work** (multi-PR work or a shared file). A good issue is one PR of work for one fresh thread: one area, one feature or one batch of tiny same-area fixes, done in a day.

Filed through the API, the body uses the form's headings so `issue-labels.yml` can read them: it adds the area label from `### Area` and `simple` when `### Simple` says yes. `gh api repos/derekburnz/Clean-a-Cat/issues -f title=... -F body=@file -f 'labels[]=task'` (or `bug`, `research`).

Task:
```
### Goal
<what a player sees, or what the thread delivers, in one or two lines>

### Area
<one of: ui, animation, gameplay, model, sound, vfx, store-art, tools, qa, design, growth>

### Files
<exact paths the thread changes, Config keys, numbers looked up from Config or tuning.md>

### Steps
1. <step>

### Done means
- [ ] <checkable result>
- [ ] Checks green, the fix merged and checked, then the issue closed (`library/_shared/rules.md` section 2, step 9)

### How to check on dev
<what Derek or Review-QA does in the dev game to see it work; "not visible" for tools work>

### Simple
<Yes: small, clear, one file or two | No: normal>

### Needs a live switch
<switch key, or "no"; anything in the first session always needs one>

### Owner's words
"<Derek's words>" (Derek, <date ET>)

### Read first
<exact files and skills the thread reads, from the area CONTEXT: its CONTEXT.md, skill names, extra files; and each preference page the subject calls for that the area does not always read, see below>

### Look skills
<REQUIRED; "none" only when the issue is not about how something looks. See the look rule below>

### Related issues
<numbers, or none>
```

Bug: `### What happened`, `### What should happen`, `### Where in the game`, `### Area`, `### How to check it is fixed`, `### Files`, `### Screenshot, clip or console error`, `### Simple`, `### Read first`, `### Steps`, `### Done means`, `### Related issues`. Research: `### Question`, `### What the answer is for`, `### Area`, `### Done means`, `### Sources to start from`, `### Read first`, `### Related issues`; its result is a doc or a file in the shared folder linked on the issue, then follow-up Task issues. A Bug's first step is the test or gate scene that fails because of the bug, and its Done means says that same test passes with the fix (`library/vault/checks.md`, Code; issue 4069). A repeat ask (the Owner's words say "still" or "again", or Related issues names an earlier fix of the same thing) also names skill `root-cause` in Read first (issue 4250).

Preference pages in Read first (issue 4078): the area's guide already names the one or two pages it always reads, so Read first adds only the pages the subject calls for, picked from the last column of the Preferences table in `library/vault/README.md`. A Pets window issue names `library/vault/preferences/pets-and-crates.md`, a town issue `library/vault/preferences/world-and-town.md`, a Shop issue `library/vault/preferences/menu-screens.md`. The vault comment on the issue lists the pages its words point to; name any it misses.

Look rule (Derek, 2026-12-09: "when modeling or working on things that require ui design or look we want it to always be clean"): every model, store-art, UI, vfx, animation or look-design issue fills `### Look skills` with the skills and tools below, and the same names go first in Read first. Model and store-art: the Blender skill package (EL4CTEO/blender-skills). UI: `ui-review`, `roblox-gui`, `roblox-ui-genre-studs`, and the Blender package for icons and portraits. Vfx and animation: `animation-vfx`, plus `blender-core` for rigs. Design of a look: `concept-visuals`, `ui-review`. The Task and Bug forms carry the field.

Model and store-art issues (Derek, 2026-12-08: "I just really need the models in this game to be top quality"): the Read first list must start with "REQUIRED, Blender skill package" naming blender-core, blender-asset-qa (the mandatory gate), blender-game-optimization, blender-retopology-uv, blender-export-pipelines, blender-to-roblox and asset-pipeline, and may ask for extra high effort (models: `CLAUDE.md` rule 11). Derek's own Catch a Cat Cafe repo (public, github.com/derekburnz/Cat-Cafe, `git clone --depth 1 --filter=blob:none --sparse` then `git sparse-checkout set assets/cat-cafe/blender`) is the quality reference and may be copied freely: it is his own game and models.

The triager (Sync-Agent or the coordinator) fills every field, so the task thread never decides what to read: it looks up the exact files in the repo (`library/_shared/code-map.md`), picks the area CONTEXT, the skills for the kind of work from `library/_shared/skills.md` (exact names, every one must exist under `.claude/skills/`), the tools and methods from `library/_shared/tools.md` (named in Steps, so the thread runs the check that exists instead of writing one) and extra files, sets type (the form), size (Simple) and related issues.

Done means (issue 4538): each line can be answered yes or no, and says what answers it where that is not plain (a spec, a gate scene, a cloud check, a look on dev). "The Pets window looks better" is not a line; "scene `PetsPhone` shows two whole rows at 667 x 375" is.

Title: a verb and the thing in Derek's words ("Fix bubble button on small phones"). Extra labels: `launch-blocker` when it blocks launch, an issue that waits on Derek says so under Where it stands (no owner label).

Split it when it needs two areas, two PRs, a spec first (file a `design` issue and write "depends on #n" under Steps), or a file another open issue also changes. Work on a shared file (`Services/DataService.luau`, `src/shared/SaveSchema.luau`, `Remotes.luau`, the design document) or multi-PR work also gets a "Claim work" issue first (`CLAUDE.md` rule 15).

When a thread stops before the work is done, it leaves a handoff comment on the issue: what is done, what is left, the branch and PR.
