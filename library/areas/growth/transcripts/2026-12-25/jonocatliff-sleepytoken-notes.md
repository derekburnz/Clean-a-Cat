# "Unused AI tokens, finished projects" (Instagram reel)

- Creator: jono_catliff, 40 s, talking to camera with drawn screens, ends on "comment SLEEP"
- URL: https://www.instagram.com/reel/DhWcK9gNVO0/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption and 28 frames. The tool's own README was read through the fetch tool: https://github.com/erkamyaman/sleepytoken (MIT). Issue 4556.
- Derek: "ignore 1 but find steps 2/3 they would help the setup" (2026-12-25 1:00 PM ET)
- Trust: the tool is real. The screens in the reel are drawn, not a real night.

## Verdict per claim
| Claim (our words) | Verdict | Us |
|---|---|---|
| Step 1: before bed it picks unfinished ideas from your notes and chats | Skip, on his word | Our night work is the open issues |
| Step 2: agents build all night | Have it | The goodnight routine, `library/coordinator/CONTEXT.md` section 8 |
| README: a limit stops an agent, so it saves every 15 minutes and writes where it stopped, and another goes on from there | Take | We lacked it: a thread's files sat unpushed until its PR. Now `rules.md` section 2 step 3, and the report names what was cut off |
| Step 3: you wake up to a report of exactly what was built | Take, made stricter | We had one short post written from memory. `tools/night-report.py` reads GitHub: merged and where, waiting and on what, cut off, not proven |
| README: it never says how a build is checked | Gap in theirs | Ours: every merge passed the checks and Review-QA, and the report repeats each "Not proven" line |
| Unused usage is wasted money | Half true | More threads only help when issues are waiting; the coordinator already keeps the queue moving |

## Not taken
Installing it: it runs on the PC with its own agents, reads all chats and notes, and works outside our issues, claims and review.

## Checked
Night of 2026-12-24, 10 PM ET to 1:17 PM: 80 merged and 122 new issues, the same numbers GitHub's own search gives. Two issues showed as cut off; one had a thread at work that had written nothing on GitHub for 4 hours, so the row says to look at the thread list first.
