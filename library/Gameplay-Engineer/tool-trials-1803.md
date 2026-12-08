# Tool picks and trials (issue 1803)

Derek, 2026-12-08: "tools pick issue can be cleared for now put it in files somewhere if needed to remember". Issue 1803 is closed and this file keeps what is still open. Derek answered the picks on the decisions page on 2026-12-05.

## Trials: ask Derek keep or remove on 2026-12-15

Each trial runs one week. If Derek has not said it is bad, put the keep or remove question on the decisions page on 2026-12-15.

| Item | What | Owner | Where | Started |
|---|---|---|---|---|
| 9 | Monthly Roblox knowledge refresh: `skills-refresh.yml` compares each skill's upstream commit on the 1st of each month and opens one issue | Gameplay-Engineer | Clean-a-Cat PR 2039 | 2026-12-08 |
| 10 | Roblox DevForum and docs lookup (read only DevForum MCP) | Gameplay-Engineer, Review-QA | issue 1778, PR 2033 | 2026-12-08 |
| 12 | Community Studio MCP on the PC | Sync-Agent | PC, rbx-studio-mcp v1.3.0, smoke check passed; issue 1781 closed (trial ends 2026-12-15) | 2026-12-08 |
| 13 | Faster Blender path: headless batch builds as the default (no live connector in the cloud) | Model-Agent | Model-Agent's 1803 comment | 2026-12-08 |
| 14 | Dead code finder: `games/clean-a-cat/tools/deadcode.sh`, read only | Gameplay-Engineer | Clean-a-Cat PR 2039 | 2026-12-08 |
| 16 | Map walk check: `tools/cloudcheck/mapcheck.mjs` in CI and prepush, with a self test | Gameplay-Engineer | Clean-a-Cat PR 2042 | 2026-12-08 |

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
