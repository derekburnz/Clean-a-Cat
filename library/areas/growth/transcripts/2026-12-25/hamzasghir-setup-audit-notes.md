# "Anthropic just released a free skill that audits your setup" (Instagram reel)

- Creator: hamza.sghir.ai, 32 s, talking to camera with slides, ends on "comment AUDIT"
- URL: https://www.instagram.com/reel/DhVayFsq9ly/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption and frames every 1.5 s. Issue 4538.
- Trust: the skill is real and official; it is the `claude-api` skill already built into Claude Code, and Anthropic wrote about the idea ("Unhobbling agent harnesses", https://claude.dev/blog/unhobbling-agent-harnesses/, found by search, not read). The slides' cost and percent figures name no source.

## Verdict per claim
| Claim (our words) | Verdict | Us |
|---|---|---|
| A free official skill audits your rules and clears dead weight | Take, once | Nothing to install or comment for. `prompt-audit` reads rules, skills and helper roles; ran it, below |
| It also finds dead hooks, loops and forced helper agents | Half true for us | `harness-audit` reads code that calls the Claude API. We have none, so it stops at its first step. We read our one hook by hand: it is live and blocks real mistakes |
| Old "always double check before every reply" lines slow new models down | True, have it | Our rules hold no such line. Our checks are scripts that name what they check, which the audit says to keep |
| Big savings in cost and percent | Skip | No source |

## What the audit found (read against Opus 5.6)
Scope: `CLAUDE.md`, `AGENTS.md`, `library/_shared/`, every area `CONTEXT.md`, `.claude/skills/*/SKILL.md`, `.claude/agents/`. A pattern scan with reading where it hit, not every line.

| Finding | Sure? | Done |
|---|---|---|
| Pressure words in capitals: 3 in all, each in the vendored `roblox-dev-skill` | High | Left: vendored |
| Ritual lines ("double check", "think step by step", "be thorough"): none | High | Nothing to do |
| `luau-reviewer` said "use proactively after any code change and before any merge": a second reviewer on every change beside Review-QA | High | Now only when a thread asks |
| Helper roles named files that do not exist: `Config.luau`, `analytics-plan.md`, `UI/README.md` (twice), and a "write the style guide if missing" line though it exists | High | Fixed to today's files |
| The project page on claude.ai says live pushes need no ask; `CLAUDE.md` rule 17 says live is frozen. Both load in every thread | High | Not in the repo and it is Derek's page: told him, with the new line to paste |
| The freeze text stands in full in `CLAUDE.md`, `rules.md` and two more places | Low | Left: the copies agree, and it goes when live opens |

Run it again when the model changes, not on a schedule: the tidy pass and `paths.py` cover the weeks between.
