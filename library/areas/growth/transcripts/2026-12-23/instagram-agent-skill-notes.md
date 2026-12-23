# The Instagram agent skill (a GitHub repo of 13 Claude skills)

- Author: Jake Schincariol. Repo: https://github.com/Jakeschincariol/instagram-agent-skill (MIT)
- Read: 2026-12-23, the whole repo at commit d03c56b (README, all 13 skill pages, the hook list, the profile score sheet, the voice template; the five Python scripts skimmed). Issue 4104.
- Trust: one creator's advice for people who sell a service on Instagram (DEV opinion). He tested his own hook scorer and printed the weak result, which is a good sign. The numbers he gives for Instagram (125 characters, safe area pixels) are his, not official. The five tag cap is in the press (December 2025).

## Do not install it
The README says to paste the link into Claude and "install this skill". We did not. It is built for a person who talks to camera and sells to adults: keyword comments, direct message funnels, pitches. Much of that is wrong for a kids' game. What fits is now in `../../playbooks/instagram-posts.md`, written as hand checks.

## The 13 skills against us
| Skill | What it does | Us |
|---|---|---|
| ig-reel | Three hooks from 26 shapes, a scorer, the script, on-screen words, a timed beat sheet | **Taken:** playbook sections 1 to 4 (10 of the 26 shapes fit us) |
| ig-viral | Ranks other accounts' reels by views over that account's own middle | Have it (`similar-content-study.md`). Taken: stay within 10 times our size, read the unnamed hooks by hand |
| ig-caption | Caption with the 125 character window, five tags, one ask, search words | **Taken:** playbook section 5, under Derek's caption rule |
| ig-audit | Reads our own posts: times our usual, hold at 3 s, sends per reach | **Taken:** playbook section 6 |
| ig-profile | Scores the profile out of 100 (name field, bio, pinned three, link, covers) | Taken as a short list for Derek, section 7 |
| ig-plan | A week of posts by type, plus 20 minutes a day commenting on others | Half: our plan is `social-video.md`. The commenting round is skipped |
| ig-carousel | Swipe posts, 1080 x 1350, 6 to 10 slides | Kept for later, section 8 |
| ig-repurpose | One long video into four to six posts | Kept for later, section 8 |
| ig-reply | Sorts comments under our posts, answers a common question with a reel | The reel answer is kept (section 8); replies are Derek's |
| ig-story | Daily stories, stickers, a message funnel | Skipped: followers only, and the funnel is not for kids |
| ig-comment | Comments on other accounts | Skipped |
| ig-dm | Keyword delivery and follow-up messages | Skipped: never for a young audience |
| ig-human | Strips AI sounding words and hidden characters, scores the text | Have it: skill `unslop` |

## What his own test found
On 74 real hooks from YouTube Shorts, the scorer told bad hooks from real ones well (9 of 10 bad ones under the middle), and could not tell a creator's hits from the same creator's misses (barely better than a coin). Only "is it concrete" separated them. So a hook check kills weak hooks; the results pick winners. This matches our own study, where the first frame and the hook words mattered more than length.

## Facts worth keeping
- Instagram allows five tags per post since December 2025, down from thirty.
- The feed shows about 125 characters of a caption before "... more".
- A link in a caption cannot be tapped.
- The skills never post: each ends with text for a person to paste. Driving the site to post, comment or message breaks Instagram's terms. Same as our rule that Derek approves every post.

## The scripts
`hookscore.py`, `beats.py`, `caption.py`, `humanize.py`, `detect.py`, `swipe.py`: plain Python, no network, no installs. Not copied. If the hand checks in the playbook prove slow, a `tools` issue can copy the first three with the license.
