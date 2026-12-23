# "Build at the right abstraction" pitch for icm-architect (Instagram reel)

- Creator: lostandlucky, 148 seconds, talking to camera, the first 17 seconds over the GitHub page of `RinDig/icm-architect`
- URL: https://www.instagram.com/reel/DhTDA4SIeI4/
- Read: 2026-12-23 in Derek's Chrome, view only (caption as page text, 42 frames in three grids). Issue 4118.
- Trust: a creator pitching his own free repo (opinion, selling a follow). No number, test or before and after is shown.
- **Not read: the spoken words.** Only the opening line is burned in; the rest has no captions and the page carries no transcript. Hearing it would mean saving the reel's sound to the PC, which was not done without Derek's say. The verdicts below cover what could be read: the opening line, the post caption and the repo on screen.

## What it says, and a fair verdict on each
| Claim | Verdict |
|---|---|
| "If you've been ignoring me for the last two years, it's time you listen" | **Skip.** A hook, not a fact. It carries no weight either way. |
| People say you cannot plan ahead, and that what you build today is out of date in six months. That only means you are building at the wrong level. | **Half true.** Rules kept as plain files and folders do outlast a tool or a model: our library moved from Sonnet to Opus to a Fable and Opus mix with no rewrite. But it oversells. Plain files still go stale: our memory index said Studio was stopped days after that was lifted, the models rule changed twice in a week and the Instagram reading steps changed three times in December. The right level cuts rework. It does not remove upkeep. |
| The answer is his repo, icm-architect (a skill that turns a process into a folder layout an agent can work from with no memory) | **Have it.** Our library was built from this method on 2026-12-08 (issue 2084) and reviewed against it on 2026-12-22 ([review](../../../../../docs/reviews/2026-12-23-icm-architect.md), issue 4075). The repo is still at commit 8bc2f56 of 2026-10-23, checked again today. Nothing new to copy. |
| The page shows 14.8k stars and 1.2k forks | **Skip as proof.** Stars show reach. Our own measure is the read cost per area (`library/_tools/readcost.py`). |

## What to take
Nothing new. The useful part of this method is already in use, and the three follow-ups from our review merged on 2026-12-23 (issues 4077, 4078, 4079).

One reminder that holds: when a rule or method is written down, write it as a plain file that names no one tool where it can, so a tool change does not force a rewrite. We do this already (`library/_shared/tools.md` holds the tool names in one place).

## What not to take
- The idea that a good layout means nothing goes out of date. The tidy pass and the dated calls exist because things do.
- A second review of the repo. Check `git ls-remote https://github.com/RinDig/icm-architect HEAD` first; while it says 8bc2f56 there is nothing to read.
