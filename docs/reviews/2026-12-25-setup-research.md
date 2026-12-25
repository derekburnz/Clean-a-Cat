# What else would improve our setup (2026-12-25)

Issue 4537. Derek, 12:23 PM ET: "also do some deep research into what else would benefit our setup". Web research, our own last week of issues, checks and runs, and one test on our unit tests. The three reels he sent the same minute are a separate thread and are not judged here.

## Result
Our setup is strong at finding bugs before a merge and weak at seeing the real game after a push. The three picks all close that gap. Most other finds we already have or do not need.

| Pick | The gap it fixes | Where |
|---|---|---|
| Read live's script errors from the cloud | The join freeze (issue 4514) was on live while ads ran, and was found only when someone opened Creator Hub by hand. No tool of ours reads script errors | Issue 4540 |
| Fail a pull request that makes joining freeze | Same bug: the cloud's stand-in hides it, and no committed check runs that code with a real clock (PR 4518 says so) | Issue 4542 |
| Compare ad pictures and campaigns from the cloud | Reading the ad tests needs Derek's PC and browser. The key we have already reads ad views | Issue 4541 |

One step is Derek's: apply for **Headless Studio** (below).

## Headless Studio: apply now, try when let in
Roblox opened early access on 2026-12-18. Studio runs on the PC with no window, on less memory, one copy per place, driven by the same MCP tools we use. Gain for us: Studio checks would not take over Derek's screen, and several could run at once.

- Needs: the survey in the announcement, sent from his Roblox account; creators are let in in daily waves. Then a Studio build from a preview channel.
- Limits today: Windows and Mac only, so it does not free us from the PC. No device emulator, always 1920 x 1080, so phone looks stay in the normal Studio. Plugins do not load, which matters little: our Studio checks open a file built by Rojo. No multiplayer test service. Tools may change between builds.
- When he is in: one trial on a scratch place, never the dev or live place, comparing one check we already do by hand.

## Our tests, tested
160 small bugs were planted one at a time in 160 different rule modules (`src/shared/*Rules.luau`: a flipped comparison, a plus for a minus, a true for a false), and that module's own spec was run. **125 were caught, 35 were not (78 percent).** About two thirds of the misses only move a limit by its last step (`>` for `>=`), which often changes nothing a player could see. About a dozen are real lines with no test in that spec, mostly drawing and layout sums.

So the rule tests are good and a standing tool for this is not worth its minutes. Limits of this test: one bug for each module, only the module's own spec (another spec or the UI gate may catch some of the misses), and no server service. A list of "add these tests" was not filed for that reason.

This fits the test gaps report of the same day (`docs/playtests/2026-12-25-test-gaps.md`): rules are well tested, bugs live where parts meet.

## Every idea and its verdict

| Idea | Verdict | Why |
|---|---|---|
| Error report through Open Cloud ([guide](https://create.roblox.com/docs/cloud/guides/error-reporting)) | **Take** | Issue 4540. Not proven for our game: the guide names no size limit, and the metrics page does not list the count it starts from. The issue tries that first |
| Sponsored ads numbers by campaign and picture ([metrics](https://create.roblox.com/docs/cloud/guides/analytics/metrics)) | **Take** | Issue 4541 |
| Join freeze check | **Take** | Issue 4542. Our own gap, no outside tool |
| [Headless Studio](https://devforum.roblox.com/t/early-access-program-headless-roblox-studio-mcp/5038555) | **Take, Derek applies** | Above |
| [Ad goal "Only longer plays"](https://devforum.roblox.com/t/beta-new-ad-goal-for-longer-play-sessions-playtest-with-real-players/5035700) (beta, 2026-12-17) | **Later** | Roblox's early test: longer sessions, but dearer plays, and it reaches mostly players of 18 and over. Worth one campaign after the running tests end, never changed in the middle of them. Budget is Derek's |
| [Alerts to a webhook](https://create.roblox.com/docs/production/analytics/alerts) (crashes, memory, frame rate) | **Later** | Opens with Roblox's performance numbers, which our health read already reports as not given yet. No alert on script errors exists |
| [Real multi-player tests by script](https://create.roblox.com/docs/reference/engine/classes/StudioTestService) (`StudioTestService`, up to 8 players) | **Later** | Real copies of the game together, where our cloud check fakes them. Needs normal Studio on the PC, so use it the next time a bug needs two real screens |
| [Team Test servers from the cloud](https://devforum.roblox.com/t/beta-game-server-apis-for-team-test-and-team-create/5035788) (beta, 2026-12-17) | **Later** | A real server that stays up while scripts run on it. Our boot check already starts a real server, and Roblox has not said whether a player can be added. With players it would beat everything we have |
| [Server logs](https://devforum.roblox.com/t/launching-individual-game-server-logs/4703360) and crash dumps through Open Cloud | **Skip for now** | The error report covers server and client. Look again if a server crash ever shows |
| [rbxtest](https://devforum.roblox.com/t/rbxtest-run-roblox-luau-tests-from-the-terminal-without-studio/5040977), a test runner outside Studio | **Skip** | Version 0.1.1. Our own runner does this with more than 4,800 tests |
| Standing planted-bug testing | **Skip** | Tried above |
| Experiments and player segments | **Skip** | Derek's rule: no split tests |
| A second AI reviewer, or Claude's own code review on each pull request | **Skip** | Builder and reviewer are already separate threads. [One article](https://stackoverflow.blog/2026/11/13/your-coding-agent-shouldn-t-grade-its-own-homework) says a reviewer who runs the app finds 3 to 5 times more, but its numbers come from a firm that sells such a tool. The useful half, check the running game, is what the picks above add |
| Threads started by GitHub events | **Skip** | Would start Review-QA by itself, but each run costs usage and one message does it now |
| Installing our tools ahead in the cloud environment | **Skip** | The push check fetches four small programs once per thread. Issue 4504 covers the case where GitHub refuses |
| New Studio tool permissions, plugin building, terrain, model exporter, flag editor | **Skip** | Nothing of ours needs them |
| Repeated models drawn as one (SLIM) | **Have it** | Comes with every publish |
| Bundle check that stops working on 2027-01-15 (`PlayerOwnsBundleAsync`) | **Not hit** | Our code never calls it |

## Not read
The Claude Code change list was read back to version 2.1.347 only. A pull request on GitHub about unattended two-player Studio tests could not be opened (the fetch service's limit), so how well that works in practice is not known. Pages were read through summaries, and some stored copies were days or weeks old.
