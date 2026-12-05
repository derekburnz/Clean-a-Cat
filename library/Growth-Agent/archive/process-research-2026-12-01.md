# Process research and decisions for Derek (Growth-Agent, 2026-12-01)

Marks: SEEN means I read it or counted it today. OFFICIAL means a Roblox or Anthropic page says it. JUDGMENT means my own call. Nothing here has been changed; this is findings and recommendations only.

## What the numbers say
- SEEN: 287 pull requests merged in 5 days (Nov 27 to Dec 1), a typical one in about 6 minutes from open to merge, and only 13 were closed without merging. Review is not slowing us down.
- SEEN: of the last 100 CI runs, 79 passed, 1 failed and 2 were cancelled. The check gate is healthy.
- SEEN: 8 role threads, 10 GitHub workflows, 34 skills in the repo, 57 memory copies in the library.

## What hurts today
1. Duplicate work: three threads built one issue overnight. Rule 15 asks each thread to search open pull requests and then claim, but it is a manual step and easy to skip when busy.
2. Switches left off after a merge: turning a switch on in dev is a manual workflow run, one at a time, by one thread.
3. The Studio bottleneck: only Sync-Agent can drive Studio, and the laptop sometimes refuses. Other threads wait or idle.
4. Idle lanes: threads finish their issues and run out of core work, so they produce side documents.
5. Stale instructions: the repo's rules table still names the nine old roles (luau-engineer and so on), not the eight real threads, and says "most of these folders do not exist yet".
6. Handoff files grow: Review-QA's handoff file is about 60 KB. Working Rules itself says a starting file that grows a dated section a day stops being read.
7. A hook gives false alarms: the stop hook says "29 unpushed commits" and later "71", but those are commits that came in when main was merged, and all are already on main. It should count only commits not on main.

## What the outside sources say
- OFFICIAL (Anthropic): keep CLAUDE.md under about 200 lines with an owner, put procedures in skills, use hooks for anything that must always happen, and use path scoped rules so they load only when needed. "Never do this" written in CLAUDE.md is the wrong tool for a hard guardrail.
- OFFICIAL (Roblox): Open Cloud Luau Execution is stable. It loads a place headlessly, runs Luau with full engine access and returns logs and results. Tasks run up to 5 minutes, 10 at once per place, with an API key.
- OFFICIAL (Roblox): since August 2026 every Studio MCP call must name its Studio (studio_id). Playtest takes over the whole Studio and edit tools fail while it runs. The thread has no answer on several agents sharing one Studio.

## Decisions (each with my pick)

1. Claiming issues. Options: A) keep the manual rule. B) a small script that checks open pull requests and existing claims, then labels and comments in one step, plus a workflow that flags two claims on one issue. C) B plus a rule that the first claim comment wins. Pick: B, because it removes the step people skip and costs one script.
2. Turning switches on in dev. Options: A) keep manual. B) after each publish, one workflow run turns on every switch the merged change added, in dev only. C) B plus a nightly list of switches still off in dev. Pick: B. It matches Derek's rule that every switch goes on in dev, and live stays on Derek's word.
3. The Studio bottleneck. Options: A) accept it. B) batch Studio work into Sync-Agent sessions from a queue file, and move every check that does not need real pixels to headless runs (Open Cloud Luau Execution on dev). C) B plus a nightly headless smoke test of dev. Pick: C. The smoke test issue already shipped, so this extends it. Pixel checks stay with Studio.
4. Hard guardrails as hooks. Options: A) leave them as written rules. B) a small shared settings file with hooks that block force pushes, live publishes and server restarts unless Derek's go ahead is set, and fix the stop hook to count only commits not on main. Pick: B. Rules written in prose were skipped before; hooks cannot be.
5. Instructions cleanup. Options: A) leave. B) one pass by Sync-Agent: rewrite the CLAUDE.md role table to the eight real threads, drop "most folders do not exist yet", retire or map the nine old agent files. Pick: B. Also keeps CLAUDE.md short and owned.
6. Handoff files. Options: A) leave. B) cap each starting file at about 150 lines and move older daily handoffs into an archive folder. Pick: B, using Working Rules' own idea of lasting rules, not a diary.
7. Idle lanes. Options: A) rely on the never stop rule. B) keep a stocked list of core launch issues with a ready label (first session flow, phone speed budget, store page readiness) so an idle thread always has real work. Pick: B. I will help write the first ten from the design and the known gaps.
8. Memory. Options: A) leave. B) a monthly prune of the 57 memory copies, with the index kept to key facts. Pick: A for now; the index is already slim and this is low cost to wait.

## Not recommended
- More roles or more threads: usage cost, and the gap is process, not headcount.
- Making Review-QA faster: merges already average minutes.
