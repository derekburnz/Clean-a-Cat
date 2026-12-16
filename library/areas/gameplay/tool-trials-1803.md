# Tool picks and trials (issue 1803)

Derek, 2026-12-08: "tools pick issue can be cleared for now put it in files somewhere if needed to remember". Issue 1803 is closed and this file keeps what is still open. Derek answered the picks on the decisions page on 2026-12-05.

## Trials: keep or remove calls (2026-12-15, issue 3133)

Each trial ran one week from 2026-12-08. Derek never said one was bad, so the call was made on use and value under the never-wait rule; he can reverse any of them.

| Item | What | Call | Why |
|---|---|---|---|
| 9 | Monthly skills refresh, `.github/workflows/skills-refresh.yml` | Keep | Its first run is 2027-01-01, so there is no use yet; it is read only, costs one short run a month and opens one issue only when a copied skill is behind. Judge it after the January run. |
| 10 | DevForum MCP (`.mcp.json`, `@el4cteo/roblox-devforum-mcp`) | Removed | Not used once: cloud threads cannot reach devforum.roblox.com (the network allowlist refuses it) and the server never loaded there; on the PC the Sync guide told Derek to decline its prompt. The DevForum facts in issues and PRs came from web pages. `.mcp.json`, its THIRD_PARTY row and its lines in `luau-reviewer.md` and the gameplay CONTEXT are gone. |
| 12 | `rbx-studio` Studio MCP on the PC (issue 1781) | Removed | Set up and smoke checked (PRs 2509, 2626, 2913), then never used for a job: every Studio take went through the built-in Roblox_Studio tools, it needs its own `claude` chat open, and Studio work was stopped from 2026-12-11. PC leftovers to delete are in `library/areas/sync/studio-pc.md`. |
| 13 | Headless Blender batch builds as the default | Keep | The only Blender path in a cloud thread and in daily use: every model PR since builds with `build_all.py` on the `bpy` wheel (for example PRs 2480, 2582, 3001, 3039). Already written into `library/areas/model/CONTEXT.md`. |
| 14 | Dead code finder, `games/clean-a-cat/tools/deadcode.sh` | Removed | No thread ran it for a cleanup. On 2026-12-15 it listed 38 modules, all false leads (one-file-per-entry folders such as `BoardUpdates/` are loaded by folder, not by name, since issue 2246). Kept wrong, it would cost a thread time chasing them. |
| 16 | Map walk check, `games/clean-a-cat/tools/cloudcheck/mapcheck.mjs` | Keep | Runs in the full set (nightly, `prepush.sh --full`, live publish), about 40 seconds with its self test. It has never gone red on main, but it guards a stuck-player break (a spa spot nobody can walk to) that no other check sees. The "trial" wording is gone from `check.yml` and `prepush.sh`. |

## Added picks still being worked into the threads

- 2 analytics and live events (Growth, Gameplay). The reference skill is roblox-analytics-liveops.
- 4 phone speed and lag (Gameplay, Model, Sync). The reference skills are roblox-performance and roblox-mobile-playtest; the device work is open.
- 6 easy for little kids (Design, Gameplay).
- 7 economy, quests and retention questions (Design).
- 8 issue triage steps (Coordinator).
- 15 player feedback handling (Growth).

## Other answers

- 3 security deep dive: only as a short link from our own remote checklist, not a second full pass (cost).
- 11 run GitHub checks on the PC first: Derek asked for a better explanation; on the decisions page. Checks run in the cloud too, so the PC is never required.
