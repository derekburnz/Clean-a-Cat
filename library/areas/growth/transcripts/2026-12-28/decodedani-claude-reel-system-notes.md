# The Claude Reel System (a guide page for making and posting reels with Claude)

- Author: decode.dani (Instagram). A public Claude page, not a reel: https://claude.ai/artifact/YaBebNCtfBjhS4vbcN6Nkr
- Read: 2026-12-28, issue 5007. The whole page with its five long prompts. None of the prompts was run and nothing was installed.
- Also read, through web fetch summaries of stored copies: Meta's Business Discovery and content publishing pages.
- Trust: medium. A careful guide with no paid course behind it on the page, but no results are shown for it. It is written for one person starting an account from nothing, and we already have most of it.

## Verdict per claim
| Claim | Verdict | Us |
|---|---|---|
| One folder with one rules page runs research, script, video and posting | Have it | The growth guide, `../../videos/` and its engine |
| A "breakout" is a reel at 5 times its account's middle views, from the last 14 days; pick accounts near your own size | Have it | `../../playbooks/similar-content-study.md` step 4 uses 3 times and 180 days, which gives more to count. Size: `../../playbooks/instagram-posts.md` section 6 |
| Meta's official lookup reads other accounts' reels with view counts, free | **Take, as a note** | Our study could only count YouTube. Meta's page confirms `view_count`. It needs a Meta app and token that only Derek can make, so it is written down, not set up |
| yt-dlp lists a channel's Shorts and downloads reels | Skip | We read Shorts pages signed out in the browser pane, with nothing to install |
| Measure a reel: length, picture changes in the first 10 seconds, words a minute; mark each finding measured or guess | **Take** | We measured cuts and sound, not talking pace, and nothing made us mark a guess. Now in `../../playbooks/video-edit-checks.md` section 8 |
| Three hooks, a script of 90 to 120 words, no copied lines, no number without a source | Have it | `instagram-posts.md` sections 1, 3 and 11. At our pace that length is 33 to 44 seconds, a little over our 25 to 40 |
| Every no is written in a list, so it never happens twice | **Take** | Derek's notes on videos sat in several places. Now one table in `../../videos/README.md` |
| Winning hooks are saved after every five posts | Half true | Keeping them is right and the video log names each hook shape. Five posts is too few to call a winner: ours says under about 30 is a hint |
| Look at one still first, then 5 stills of the finished video; change only the scene that was asked about | Have it | `video-edit-checks.md` sections 1 and 2 look at more stills than this |
| HyperFrames draws the video from code | Have it, as a trial row | `library/_shared/tools.md`. Our own page engine already does this. New detail: it has a `check` and a `snapshot` command |
| Kokoro as the free voice; paid voices from HeyGen, Google or ElevenLabs | Have it, skip the rest | We use Kokoro in the voice Derek picked. Paid voices cost money, and he said no ElevenLabs (2026-11-24) |
| A home made poster sends reels through Meta's official API | Skip | Buffer does this. A second poster would mean one more key to keep safe |
| A failed post is never sent again before checking, or it goes out twice | **Take** | Our Buffer page had no step for a failed post. Now it has one |
| Read numbers after 2 days | Have it | `../../playbooks/buffer-posting.md`, Results: a few days after |
| Keys stay in one local file, never in chat | Have it | `CLAUDE.md` rule 13 |

## Not checked
- The prices and free credits on the page, and whether its prompts work as written.
- Business Discovery itself: no call was made, since we have no token and this cloud network refuses `graph.facebook.com`.
- Meta's publishing page also describes trial reels through the API (`trial_params`). Whether Buffer offers them was not looked at.
