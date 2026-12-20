# First Minute Maxxing: why players leave your Roblox game in 60 seconds

- Creator: Masty (YouTube), published 2026-11-15, 38 min, about 20k views
- URL: https://www.youtube.com/watch?v=w7mWQootV8k
- Read: 2026-12-20, signed out, from the transcript panel
- Trust: opinion from a working Roblox designer. The metric names match what we already have from Roblox (`playbooks/home-recommendations.md`). His own numbers are unverified. He sells help on Discord (no sponsor).
- Note: his game "Clean your ASMR" is a cleaning game in our niche (universe 10662865817, 17 players when checked 2026-12-20). A bigger peer, "Deep Clean ASMR" (10775447387), had about 2,850.

## What it says
1. **Bounce rate is the exam of the first 3 minutes.** Since June 15, 2026 Roblox splits the old signal into play through rate (do they tap) and first play bounce rate (do they stay), counted in two windows, 0 to 60 s and 61 to 180 s, only for first sessions that came from Home. Lower is better and a high one cuts Home exposure. Found under Analytics, Acquisition, Home recommendations.
2. **Read when they leave before fixing.** A sharp drop in the first 60 s is almost always speed (load, memory, lag on cheap phones). A drop a few minutes in is onboarding. A good first session with a bad day 1 is the core loop. One game tripled players by cutting unused assets, with no new feature.
3. **The first minute, second by second:** spawn in the world facing the first goal; do the verb from the title by second 10; a reward by second 30; then a next goal that looks close; then a small gift before any ask. A progress bar after the tutorial should start at 25 to 30%, not zero.
4. **Make the first time louder.** His cleaning game makes the very first swipe wipe off far more dirt than normal, so the loop clicks at once.
5. **Day 1 killers:** an intro you cannot skip, a shop in the first 30 s, walls of text, a long walk to the fun, lag on join, asks at the door (like, group). The second pop up on join is where people leave. Daily rewards after the tutorial, one ask max.
6. **Kids do not read.** Build it so the world teaches (a corridor teaches direction better than a sentence). Turn the text off and watch a newcomer play; if they cannot say what to do, the tutorial fails.
7. **One mechanic at a time,** the rest on a trigger later (teach X when the player first needs it). Do not explain things half an hour away.
8. **Say why, not only how.** Finish the line "the player does this because...". Show the goal in the world within the first minute, but keep some things a mystery.
9. **Cutscenes split devs.** If used: short, skippable, sets the reason, ends with the player acting. A/B test it.
10. **Arrows** go to a reachable goal, never to a paid boost, and vanish when done. Hints never only by sound (many play muted). Free the camera from the first second.
11. **Phone and console:** in his game 76% finished the tutorial overall but about 30% on console; a device filter on the funnel found the bug.
12. **The "Jimmy test":** play as a hurried 7 year old on a phone with the sound off and write down every "now what?" second; let a child play while you stay quiet; watch today's YouTube uploads of your game by kids.

## What it means for Clean a Cat
- Already done: no loading screen, the kitten wash by second 12, Suds' first recap by 0:38, menu buttons one by one, one ask at a time, cards only to guide the next action with an arrow trail, no starter pack button until after the tutorial (`docs/design/clean-a-cat/gdd.md`). Our funnels carry a device field (`playbooks/funnels.md`).
- New and worth trying: a louder first scrub on Suds; a first goal bar that starts part filled; checking the onboarding funnel by device, console apart, once real players come.
- Worth a check before launch: a first minute pass on a cheap Android phone, sound off, fresh save; every hint has a picture or motion, never only a sound.
- His speed rule backs ours: a first minute drop means check load and memory first.
- The playbook `home-recommendations.md` gets these as short lines.
