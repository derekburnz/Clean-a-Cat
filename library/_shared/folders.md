# Folders: what is where, and which area owns it

Read this before you write outside your own area's folders, or to find where a kind of file lives. The files for each feature are in `library/_shared/code-map.md`.

| What | Path | Owner area |
|---|---|---|
| Luau code, synced by Rojo | `games/clean-a-cat/src/{server,client,shared}` | gameplay |
| UI modules | `games/clean-a-cat/src/client/UI/` | ui |
| Effects and audio code, client only | `games/clean-a-cat/src/client/Effects/`, `games/clean-a-cat/src/client/Audio/` | motion-fx |
| Rojo project, tool configs, check gate | `games/clean-a-cat/` | tools |
| CI, Open Cloud publish, live switches | `.github/`, `games/clean-a-cat/tools/opencloud/` | tools |
| Tool versions | `rokit.toml` | tools |
| Design docs and decisions | `docs/design/clean-a-cat/`, `docs/decisions/` (before 2026-12-28: `docs/decisions.md`) | design |
| Style guide, concepts | `docs/art/style-guide.md`, `docs/concepts/clean-a-cat/` (pictures a guide names; one-off sheets go in the shared folder) | model |
| UI mockups | `assets/clean-a-cat/ui/` | design, ui |
| 3D sources, exports, Rojo model files | `assets/clean-a-cat/{blender,exports,rbx}/` (`rbx` becomes `ReplicatedStorage.Assets`) | model |
| Animation, VFX and audio sources, license log | `assets/clean-a-cat/{anim,vfx,audio}/`, `docs/audio/` | motion-fx |
| Code reviews, playtest reports | `docs/reviews/`, `docs/playtests/` | review-qa |
| Research, analytics, store page, launch plan | `docs/growth/` | growth |
| Devlog, setup guide | `docs/devlog.md`, `docs/setup-guide.md` | coordinator |
| Area guides | `library/areas/<area>/` | that area |
| Preferences and recurring checks | `library/vault/` | any thread adds a line; Review-QA keeps the Seen counts |
| Copy of the Claude project's memory and instructions | `library/memory/` | Sync-Agent, which owns nothing outside `library/` |
| Helper roles a thread may start | `.claude/agents/` | the area that owns the role's folders |

- The one-page game design is `docs/design/clean-a-cat/gdd.md`.
- `docs/setup-guide.md` says what to do when a tool is missing on the PC.
- `default.project.json` maps the folders on disk to the Roblox tree. `ReplicatedStorage` is visible to client and server, `ServerStorage` to the server only.
- DataStores hold the saves and the live switches.
- The cloud shared folder is laid out in `library/coordinator/shared-folder-CLAUDE.md`.
