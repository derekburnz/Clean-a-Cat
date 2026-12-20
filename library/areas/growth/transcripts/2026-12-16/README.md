# Video notes (2026-12-16, issue #3469)

Short notes in our own words. Read in Derek's PC Chrome, view only.

| File | Video |
|---|---|
| oksitaine-preroll-ads-reel-notes.md | Roblox pre-roll ads explained: the one fix to make (oksitaine, Instagram reel) |

## What this means for Clean a Cat
- Roblox plays a skippable video ad on mobile while a game loads. The server sees the join during the ad, so anything we start on join (the first-session opening, playtime counters, session timers) runs before the player sees the game. Fix: wait for `Player.Presence` to be `Connected`. Roblox's deadline: February 15, 2027.
- We get 70% of that ad money with no setup; first numbers mid January.

## Ideas filed as issues
- #3470 Hold the opening and join timers until the pre-roll ad ends, switch adHold (gameplay).
