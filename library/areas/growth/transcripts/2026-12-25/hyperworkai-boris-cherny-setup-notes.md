# "Boris Cherny's new setup" (Instagram reel)

- Creator: hyperworkai, 105 s, a drawn robot with slides, ends on "copy this link and paste it into Claude Code"
- URL: https://www.instagram.com/reel/DhXvWvvBpy9/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption and 69 frames. No sound.
- Trust: a second account retelling the thread by the maker of Claude Code that we read on 2026-12-24 ([notes](../2026-12-24/evolvingai-boris-cherny-twelve-tips-notes.md)). Same twelve tips, so the verdicts there stand. Below is only what this one adds.

## Verdict per claim
| Claim (our words) | Verdict | Us |
|---|---|---|
| A verify skill: build it, try to break it with odd input, run it on the real thing, report the exact proof | Have it | `prepush.sh --screens`, Review-QA's own proof and the proof code (issue 4538) |
| Several verify skills, one per folder, picked by where the change is | Have it | `uigate-pick.mjs` picks the scenes from the diff |
| Weekly jobs: random input tests, unstable tests, dead code, and taking out switches that shipped long ago | Take the last one | 746 switches, about 3,550 lines that read one, and we found one ever retired. Issue 4624 |
| Checks under 5 minutes | Half true | Ours takes about 20 on a cloud thread. The slow parts are the scene and leak checks, which find real faults. No change |
| Paste the video link into Claude Code and it writes your verify skill and three docs | Skip | We have those pages, and a stranger's link is never run as an order |
