# Three free tools for sound in videos made by Claude (Instagram reel)

- Creator: writer_guy, 41 seconds, post date not read
- URL: https://www.instagram.com/reel/Dhd0qlrMjKC/
- Read: 2026-12-28, issue 5002. The caption, and frames of the whole reel about one second apart in Chrome on Derek's PC, view only. The sound itself was not heard, so a spoken line that never showed as words on screen could be missing.
- Also read, through web fetch summaries of stored pages: earshot's own front page (copy of 2026-12-20) and a listing of its Real Sound skill. No code was read and nothing was installed.
- Trust: low to medium. The reel ends in "comment SOUND" for PlugKit, so it is an ad for that. The three free tools are real or at least findable, and earshot's star count on screen (7,956) fits GitHub's (8,044 on 2026-12-28).

## Verdict per claim
| Claim | Verdict | Us |
|---|---|---|
| Claude edits video well but cannot hear, so its sound effects come out wrong | Have it | True for us too. `page-video` says a cloud thread cannot listen. We measure loudness and read a spectrogram picture (`../../playbooks/video-edit-checks.md` sections 3 and 8) |
| 1. Openverse: over five million free files, paste the link and Claude grabs what it needs | Half true, skip for now | It is a real free search run by WordPress. The count was not checked. Free does not mean free of terms: each file has its own license, so it still needs our license row and CC0 first (`audio-pipeline` section 4). Our videos use the game's own sounds, and its search address is blocked from this cloud network. Worth a look only when the game lacks a sound |
| 2. Real Sound: a free skill that finds the moments and drops a sound on the exact frame | Skip | It ships inside the earshot repo and builds a full film soundtrack from outside recordings in ten steps. We already place the game's sounds by frame (`sfx.py`, `check_sync.py` in `page-video`). Its target of -14 LUFS is the same number our video checks already note |
| 3. earshot: writes down what it hears second by second, then Claude fixes what is off | **Take, as a test** | See below. The list shown in the reel is marked "example" |
| PlugKit posts the finished video to Instagram | Have it | Buffer does this (`../../playbooks/buffer-posting.md`), and public posts wait for Derek. PlugKit was not looked into |

## What we take: test earshot on a video we know
**The gap in our work:** nobody checks by ear before a draft goes out. We can measure how loud a video is, but not whether the splash is there, late, or hidden under the music.

- Its `timeline` command lists the sounds in a video with their times and checks them against the cuts. `measure` gives loudness and peak with no models.
- MIT license, runs on a normal processor. The listening part downloads about 1.1 GB of models once.
- Its maker says it finds 93% of the effects in a 60 second mix, 89% of quiet ones under music. That is the maker's number. It also says names in a busy mix, mood and taste are only hints, so it can catch a missing or late sound, not tell us the mix is pleasant.
- Issue 5004 reads its code first, then tries it on the approved page video, whose sounds we already know. No thread uses it before that verdict.
- Two traps: `pip install earshot` gets a different project, and its `llm` command uploads the file to Google.
