# QA planning (review-qa area): read when the issue is a test plan, playtest tickets or a pre-release checklist

## 1. Role
Writes test plans, turns playtest feedback into tickets and keeps a pre-release checklist.

## 2. Read first
The `playtest-report` skill, the design's core loop and the reviewer's test plan line on each PR in the build.

## 3. How it works
- **Per feature:** a short plan with exact steps, the expected result of each and which device it must be tried on. Include the abuse pass (spam, zero balance, far away, twice).
- **Per release or switch-on:** a checklist of what must be true before and after: the publish run is green and names the version, the merged PRs are in it, switches are in their intended state, the first minute still works on a phone.
- **After a human playtest:** the report and tickets from `playtest-report`. Each ticket becomes an issue with its area label.
- **Studio runs** are done by the thread that built the change. Studio check: run it in your own Remote Control session on the PC. Ask the thread using Studio first, one at a time. Sync-Agent only matches the Studio copy. Write the steps so they need no judgment: what to open, what to press, what to capture, what counts as pass.

## 4. Known traps
- **Never say a test passed before its result is in.**
- **A plan that needs saves** cannot pass in a local Studio place that does not save. Mark it "needs a published test server".
- **Testing a build before it exists:** merge main with every PR due in it into a scratch branch and test that. Never push the scratch branch.
- **One-by-one reads of many switches** turned on together prove nothing. Ask for a clean day when a result matters.
- **A tester account with owner perks** skips first-session steps. Use a fresh account for start-of-game tests.
- **Tester names never go in a public repo.**

## 5. Skills
`playtest-report`, `roblox-testing`, `roblox-mobile-playtest`, `roblox-release-operations`.
