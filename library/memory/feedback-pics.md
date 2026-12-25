---
name: feedback-pics
description: Pictures on the Send feedback choices (issue 3889, switch feedbackPics)
---
- From the 2026-12-22 bug run (finding 12): the four choices were words only. Switch feedbackPics (off, client only, needs feedback): picture at the left of the words in UI/FeedbackCard, four in one row on a phone. Picks are the thread's: Heart (love), Stuck worried cat with a sweat drop (hard), Bug ladybug from the side (bug), Idea light bulb (idea).
- New pictures by hud_icons.py, gate PR 3902, group upload run 51088832925: Stuck 109487196574251, Bug 78923496344895, Idea 98420296585104. PR 3951 merged 2026-12-22. Still to do: see them load on dev (rule 18).
- Fast path that worked: push the art commit first, ask Review-QA for the image gate and upload from the branch, build the code meanwhile, then one PR carries the ids (about 13 minutes).
- Image gate shapes: a ladybug from above is a round body with a knob on top, so it is drawn from the side; a question mark counts as words, so "hard" is a worried cat.
- Gate trap: 18 sizes at once with `--sizes` and no `--jobs` runs out of memory in the cloud; use `--jobs 4`.
- Before and after pictures: shared folder work/3889-feedback-pictures/.
