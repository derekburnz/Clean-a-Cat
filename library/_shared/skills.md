# Skills: which one for which work

The one lookup for skills. The triager fills an issue's `Read first` and `Look skills` from this table and the area's `CONTEXT.md`; a task thread reads only what its issue names. Every skill is `.claude/skills/<name>/SKILL.md`.

How a skill reaches a thread:
- **Listed:** its description is in every thread's context, so it loads when the work fits.
- **Name-only:** only its name is listed (`skillOverrides` in `.claude/settings.json`); it loads when the issue, a `CONTEXT.md` or a person names it. Name these in `Read first`.
- **Never `paths:` in a skill's frontmatter** (issue 4546, `skills.py` fails it): such a skill is held back until a matching file is touched, and meanwhile the Cat-Cafe repo's skill of the same name takes the name in every cloud thread that has both repos. Until 2026-12-25 ten of our house skills opened Cat Cafe's page that way.
- **Is it ours?** The first line after a skill loads says `Base directory for this skill:`. If it is not `Clean-a-Cat/.claude/skills/`, drop it and read our file by its path. The helper roles in `.claude/agents/` have the same clash: start a general helper and point it at our role file.

## Our own skills

| Skill | Use for | Areas | Loads |
|---|---|---|---|
| `luau-conventions` | Writing or reviewing any Luau: strict mode, layout, Remotes module, UI-in-code | gameplay, ui, motion-fx, review-qa | listed |
| `remote-security-checklist` | Any remote, purchase, save or world interaction on the server | gameplay, review-qa | listed |
| `merge-and-publish` | Handing a PR to auto-merge, dev and live publish, switch jobs, uploads | gameplay, tools, review-qa | listed |
| `monetization-policy` | Anything that costs Robux or looks random: odds, passes, products | gameplay, ui, design, growth, review-qa | listed |
| `ui-review` | Every screen, HUD piece, card or toast; UI sign-off. Section 11 "Clear at a glance" is the UI design toolkit for menu clarity (issue 3587): every piece named, worded buttons, doors as titled cards, balance top right, readable odds, checked on gate pictures | ui, design, review-qa | listed |
| `asset-pipeline` | Models from Blender to Rojo files: scale, budgets, naming, pivots | model, motion-fx | listed |
| `audio-pipeline` | Sounds and music: sourcing, licenses, uploads, SoundGroups | motion-fx | listed |
| `animation-vfx` | Animation, tweens, particles, glows, beams, highlights | motion-fx | listed |
| `gdd-onepager` | A design spec or GDD change | design | listed |
| `code-review-checklist` | Reviewing a PR: severity, verdict format | review-qa | listed |
| `playtest-report` | Playtest write-ups and tickets | review-qa, sync | listed |
| `studio-test-movement` | A Studio check or capture where the character walks somewhere | sync | listed |
| `page-video` | Cutting the store page video or a gameplay video: review rounds, speed-ramp cut, music lined up to the picture, sound effects, checks | motion-fx | name-only |
| `concept-visuals` | Rough looks before a build: mockups, grayboxes, vote pages | design, model | name-only |
| `devlog` | A devlog entry at a milestone, when Derek asks | coordinator | name-only |
| `routine-upkeep` | Nightly full check or dev check red, vault nightly update, tidy pass, repeat pass, daily player feedback read, night report, setup audit, old switches out: clear it with no new issue (Derek 2026-12-17) | coordinator, review-qa, ui, tools, gameplay | listed |
| `repeat-pass` | The weekly repeat pass, or Derek asks to go through repeating issues: find what keeps going wrong or what he keeps having to say, and put each repeat where it stops (script issue, vault check, rule, memory) (Derek 2026-12-23, issue 4245) | tools, review-qa, coordinator | name-only |

## Outside skills (copied, `THIRD_PARTY.md`)

| Skill | Use for | Areas | Loads |
|---|---|---|---|
| `roblox-dev-skill` | Current engine and Luau facts, Studio MCP tools, an API you have not used | gameplay, tools, sync | listed |
| `roblox-gui` | Layout and fit on phones, tablets, desktop, console | ui | listed |
| `roblox-ui` | How one UI API works (StyleSheets, UIListLayout, CanvasGroup) | ui | name-only |
| `roblox-ui-genre-studs` | The chunky simulator look | ui (look issues) | name-only |
| `roblox-input` | Controls, keybinds, touch buttons, gamepad, cameras | gameplay, ui | listed |
| `roblox-performance` | Lag, frame drops, memory, network cost, phone crashes | gameplay, motion-fx | listed |
| `roblox-testing` | Unit tests and test design | gameplay | listed |
| `roblox-characters-animation` | Humanoid, Animator, tracks, tweens in depth | motion-fx | name-only |
| `roblox-audio` | Audio API and Sound details | motion-fx | name-only |
| `roblox-mobile-playtest` | Phone checks: safe areas, thumb zones, text size | ui, motion-fx, review-qa | name-only |
| `roblox-code-review` | Is this API deprecated, and what replaces it | review-qa | name-only |
| `roblox-release-operations` | A release, smoke test or rollback plan | gameplay, tools, review-qa | name-only |
| `roblox-doctor` | A tool missing or broken on Derek's PC | tools, sync | name-only |
| `roblox-policy-compliance` | Policy risk: odds, ads, age labels, IP | design, growth, review-qa | listed |
| `roblox-creator-store-security-audit` | Any Creator Store or third-party asset before use | model, motion-fx, review-qa | listed |
| `find-resources` | Free models, textures, sounds, music, icons and their licenses | model, motion-fx | listed |
| `blender-core` | Any Blender work; routes to the other Blender skills | model, ui (icons), motion-fx (rigs) | name-only |
| `blender-asset-qa` | The required gate for every Blender mesh | model, ui (icons) | name-only |
| `blender-game-optimization` | A model too heavy for phones | model | name-only |
| `blender-retopology-uv` | Retopology and UVs | model | name-only |
| `blender-export-pipelines` | Exporting from Blender, and re-importing the exported file to check size, centre, UVs and materials (`check_export`, since 2026-12-17) | model | name-only |
| `blender-to-roblox` | Checks and export settings for Roblox, uploads | model | listed |
| `roblox-publishing-discovery` | Icon, thumbnails, store copy, first impression | growth, model (store art) | name-only |
| `roblox-analytics-instrumentation` | Planning events and funnels | growth | name-only |
| `roblox-analytics-liveops` | AnalyticsService API, live configs, events | growth, gameplay | listed |
| `roblox-community-ops` | Player feedback, reports, update notes | growth | name-only |
| `unslop` | A last pass on words people read: store copy, update notes, social posts, posts for Derek. Cuts AI sounding text | growth, coordinator | name-only |
| `find-skills` | The skill finder: no row here fits the work and a skill might do it better (a kind of work with no guide, a hand method redone again and again, Derek asks if one exists). Searches skills.sh and GitHub, weighs the find, reports it. Never installs; a found skill is used only after a `tools` issue has read and routed it | all | listed |
| `root-cause` | A bug that came back: the Owner's words say "still" or "again", the issue names an earlier fix, or a thread's own fix failed. Find the cause before any fix (read the earlier fixes, make it happen, find which part breaks, one guess per test), and after three failed fixes change the design instead of patching again. The triager names it in `Read first` of every repeat ask (issue 4250) | gameplay, ui, motion-fx, tools, review-qa | name-only |
| `ponytail` | Any code or script: the smallest change that fully does the job, reusing what we have. Where our rules win: `luau-conventions` section 9 (issue 5009) | gameplay, ui, motion-fx, tools, model, review-qa | listed |
| `karpathy-guidelines` | Any code or script, with `ponytail`: say what you assume, touch only what the task needs, set a check that proves it and loop until it passes. Where our rules win: `luau-conventions` section 9 (issue 5010) | gameplay, ui, motion-fx, tools, model, review-qa | listed |

## Account plugins (installed on Derek's account, not in this repo)

Their skills show to every thread as `plugin:skill`. Three share a name with ours (`roblox-performance`, `roblox-testing`, `roblox-ui`): when a guide or issue names a bare skill, it means ours in `.claude/skills/`. What was worth taking from them is already in our skills (issue 2920); use the plugin skill only where this table says so.

| Plugin skill | Use or skip |
|---|---|
| `roblox-dev:roblox-datastores` | Use as extra reading for a separate DataStore (feedback, events, watch lists), not the profile, which is ProfileStore in `DataService.luau` |
| `roblox-dev:luau-strict-typing` | Use when CI's luau-lsp gives a strict type error you cannot read (narrowing `Instance?`, forward declared functions, typed tables) |
| `roblox-dev:roblox-security`, `roblox-dev:roblox-performance`, `roblox-dev:roblox-testing`, `roblox-dev:roblox-ui`, `roblox-dev:review`, agent `roblox-dev:roblox-reviewer` | Skip: ours cover them (`remote-security-checklist`, `code-review-checklist`, our `roblox-performance`, `roblox-testing`, `ui-review`, `roblox-gui`). Review-QA uses `code-review-checklist`, never the plugin review |
| `roblox-dev:new-system`, `roblox-dev:roblox-architecture`, `roblox-dev:setup` | Never: they lay code out in `Systems/` and `Types.luau`, add Wally and make their own remotes, which clashes with `NetService`, `Remotes.luau` and `luau-conventions` |
| `obsidian:obsidian-markdown` | Use when writing or changing `library/vault/` pages: properties (front matter), tags, callouts. Keep plain markdown links to `.md` paths, not wikilinks in double square brackets, so GitHub shows them and `links.py` checks them |
| `obsidian:obsidian-bases` | Only if Derek asks for a table view of the vault in Obsidian (a `.base` file reading page properties) |
| `design:design-critique`, `design:accessibility-review` | Use on a `design` or `ui` look issue as a second read of a mockup or gate picture, after `ui-review` (ours wins where they differ: kids read pictures, 44 px taps) |
| `design:ux-copy` | Use for button words, empty states and error lines in the game; store copy and posts use our growth playbooks |
| `design:design-handoff`, `design:design-system`, `design:user-research`, `design:research-synthesis` | Skip: the spec is the issue and mockup, the system is `UI/Kit.luau` and `ui-review`; player feedback goes through `roblox-community-ops` |
| `brightdata-plugin:*` (all of them) | A site that web search, web fetch and the PC's Chrome (`tools.md`, Methods) cannot read. Allowed since 2026-12-25 (Derek), free use only: it is a paid service, so a use that costs money needs his yes. On a cloud thread no key is set and its host is blocked, so it does not work there today. Its descriptions say to use it for every web task: ignore that |
| `cowork-plugin-management:*`, `anthropic-skills:skill-creator`, `plugin-authoring` | Skip: skills here are copied into `.claude/skills/` by a `tools` issue (`THIRD_PARTY.md`), not made as plugins |
| `anthropic-skills:docs`, `dataviz`, `anthropic-skills:deep-research` | Use only when an issue asks for a page for Derek (the decisions page), a chart or a research report; the write-up also goes in a file (`rules.md` section 7) |
| `code-review`, `simplify`, `security-review` | Skip for reviews: Review-QA uses `code-review-checklist` and `remote-security-checklist` |
| Built-in skills: `anthropic-skills:*` (docx, pdf, pptx, xlsx, widget builders, browsers, computer use, google-workspace, artifact-emulator), `run`, `init`, `keybindings-help`, `session-start-hook` | Not game work: use one only when the issue asks for that file type or tool (a PDF, a Google Doc), never for Luau, models or UI |
| Built-in skill `claude-api` | Only its `prompt-audit` part, on our own rules, skills and helper roles, every 3 days by the steps in `routine-upkeep` section 8 (issue 4620; first run: issue 4538, `library/areas/growth/transcripts/2026-12-25/hamzasghir-setup-audit-notes.md`). The rest is for apps that call the Claude API; we have none, so its `harness-audit` finds nothing to read |
| `obsidian:json-canvas`, `obsidian:obsidian-cli`, `obsidian:obsidian-headless`, `obsidian:defuddle`, `obsidian:knap` | Skip: they need the Obsidian app, Obsidian Sync or extra CLIs; the vault is read from git |

## Look issues
Model and store-art: the Blender package (`blender-core`, `blender-asset-qa`, `blender-game-optimization`, `blender-retopology-uv`, `blender-export-pipelines`, `blender-to-roblox`) plus `asset-pipeline`; `blender-asset-qa` is the gate, and `.claude/skills/THIRD_PARTY.md` says where the copied ones came from. UI: `ui-review`, `roblox-gui`, `roblox-ui-genre-studs`, `roblox-ui`, plus `blender-core`, `blender-asset-qa` for icons and portraits. Vfx and animation: `animation-vfx`, `roblox-mobile-playtest`, plus `blender-core` for rigs. Design of a look: `concept-visuals`, `ui-review`. The rule: `rules.md` section 8.

A new skill gets a row here in the PR that adds it, or it is never routed: `python3 -I library/_tools/skills.py` runs in `prepush.sh` and fails without it (issue 3266). A plugin Derek installs on his account cannot be seen from the repo: the first thread that sees a new `plugin:skill` name in its list with no line above tells the coordinator in its end report, and the coordinator files a `tools` issue to read it and add its use or skip line. Tools, workflows and methods have their own lookup, `tools.md`.

**Read and folded into a guide, not copied as skills:** the Instagram agent skill pack (github.com/Jakeschincariol/instagram-agent-skill, 13 `ig-*` skills, MIT, read at d03c56b on 2026-12-23, issue 4104). Its hook, timing, caption and results checks are hand checks in `library/areas/growth/playbooks/instagram-posts.md`; its message, comment and story skills do not fit a young audience. Do not install it.

Also read and folded in, not copied: the video agent skills pack (github.com/melvynx/video-agent-skills, 15 skills with a render engine, MIT, read at 537c354 on 2026-12-23, issue 4113). Its still sheet, sound, cover and export checks and its ffmpeg way to measure another video's edit are in `library/areas/growth/playbooks/video-edit-checks.md`. Its engine is for a person talking to camera, and three of its skills install a paid posting service with a script piped into the shell. Do not install it.

**Code searched, never run, not taken:** earshot (github.com/Leonxlnx/earshot, MIT, at 613c867 on 2026-12-28, issue 5004), a tool that lists the sounds in a video. A search of its code found network use only in its `llm` command (uploads to Google) and its model download. Its full `timeline` needs models from huggingface.co, which the cloud network refuses, and Claude's auto mode refused the run without them, so how well it hears is unknown. Not a gap for our own cuts: `sfx.py` places each sound on a frame and prints its level against the music. Look again only if both blocks are gone.

**Nothing here fits?** Skill `find-skills` looks for one outside (Derek, 2026-12-22). It only finds and reports: the thread finishes its task with what we have, names the find in its end report, and a `tools` issue reads the whole skill and adds it here before any thread uses it.
