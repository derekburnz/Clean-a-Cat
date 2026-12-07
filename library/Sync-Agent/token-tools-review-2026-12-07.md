# Token-saving repos: verdicts (Derek's ask, 2026-12-07)

Sync-Agent. Each repo was shallow-cloned and read as text. Nothing was installed or run (installing a global tool from a cloud thread was refused by the safety check, so no numbers below are ours; they are each repo's own claims). Repowise was Derek's "repo-wise". The 4 Instagram reels were read on the PC (notes in library/Growth-Agent/transcripts-2026-12-07/, library PR 99). Only one names tools: a list of Claude Code plugins led by Ponytail. The other three are about trial reels and Roblox story scripts, which Growth can use.

## How our threads spend tokens
Our 7 threads are cloud Claude Code sessions in fresh containers. The biggest costs are re-reading the same Luau files to find where something lives, long tool output (prepush logs, test runs, gh api JSON) and long thread-to-thread notes. A tool must work in a fresh cloud container with no local login, or it only helps the PC session.

## Picks

| Repo | What it is | Pick | Why |
|---|---|---|---|
| colbymchenry/codegraph (MIT, 12-05) | Local code graph of every symbol, call and require, served to the agent as MCP tools | **Try, one week** (Gameplay and Review-QA) | Best Luau fit of the five: "full" Luau support, including types and Roblox `require(script.Parent.X)` paths. Claims 62% fewer tokens and 88% fewer tool calls on code questions. 100% local. Telemetry is on by default: run with `CODEGRAPH_TELEMETRY=0`. Needs installing in each cloud container, so it goes in the environment setup script (Derek's settings) or a SessionStart hook; my thread could not install it. |
| JuliusBrussee/caveman (Apache-2.0) | Local proxy plus skills: short replies, shrinks tool output, picks model per ask | **Skip the install, adopt 3 ideas** | The real savings (42.9% claimed) come from a proxy on your own machine that rewrites what Claude reads. Our threads run in Anthropic's cloud, so they cannot go through it. Its "Auto" model picker would fight the Roster. Caveman voice must never reach Derek (he wants plain full sentences). Ideas worth copying as a rule: (1) thread-to-thread notes answer first, one idea per sentence, no recap; (2) never read a whole log, grep for the pass line or the first error; (3) keep repeat scripts in a file and rerun them instead of retyping. |
| repowise-dev/repowise (AGPL-3.0) | Code index plus health scores, risk, dead code, dashboard | **Skip** | Same job as codegraph but Luau is only "partial", it is heavier (Python, dashboard), and AGPL is a poor fit for a template we will open source. Pick one graph tool, not two. |
| Graphify-Labs/graphify (Apache-2.0) | Turns code and docs into a knowledge graph you query | **Skip** | Reads Luau with the plain Lua parser, so no types or Roblox require paths. Docs, PDFs and images go through the model, which costs tokens. Pushes a paid hosted tier. |
| DietrichGebert/ponytail (MIT, 11-22), from the reels | A skill that makes the agent write the smallest complete change and a short reply | **Try, one week** (Gameplay) | Claims 45% fewer tokens and 26% lower cost on 39 tasks with Opus 5.5. The useful part is one 3.5 KB SKILL.md, plain text, which we can copy into .claude/skills like our other third-party skills. Skip its hooks, status line and "band" board (the band can post to a webhook). It keeps validation, security and tests, which matches our rules. |
| thedotmack/claude-mem (Apache-2.0) | A second agent takes notes as you work; next session gets a memory index | **Skip** | We already have project memory plus the library memory copy. Its store sits in ~/.claude-mem, which a cloud container loses. The note-taking agent itself spends tokens, analytics are on by default and the paid observer wants a sign-in. |

## Next steps if the coordinator agrees
1. Open one issue: codegraph one-week trial for Gameplay and Review-QA (telemetry off, install in the environment setup script), then ask Derek keep or remove (his trial rule). Template: yes.
2. Copy Ponytail's SKILL.md alone into .claude/skills/ponytail with a THIRD_PARTY.md line, for a one-week trial by Gameplay. Template: yes.
3. Add a short "lean tokens" section to library/Working-Rules.md with the 3 caveman ideas. Template: yes.
