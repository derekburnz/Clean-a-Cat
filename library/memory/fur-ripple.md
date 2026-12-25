---
name: fur-ripple
description: Gentle fur ripple where the blow dryer blows (issue 4176, furRipple, PR 4193): pick, numbers, how to tune
---
- Derek 2026-12-23 8:58 PM ET, from his phone in a bug run: "make the blow dry show very gentle ripple in fur when blowing". The coordinator's brief: very gentle is the key, never jittery, cheap on phones, and the after-brush fur puffs stay hidden (his 2026-11-24 call).
- The thread's pick (not Derek's words): colours only. The cats are plain boxes, so a slow wave of light and shade runs outward over the coat pieces near the dryer's air line. No piece moves or changes size (no z-fight, no gaps, the wash camera's box stays still), no particles, no new instances.
- Off switch furRipple, client only. Effects/FurRipple has the rules and follows the dryer's Air attachment on Moments.DryStart and DryStop; Effects/BrushShine draws it (it is the only writer of coat colours). ScrubController and HandDryer are not touched.
- Numbers in FurRipple: LIFT 0.09 toward warm white, DIP 0.05 darker, one wave every 1.2 s (SECONDS), REACH 1.1 half cat sizes, fade in 0.35 s and out 0.4 s, 30 writes a second on phones. Reduced Motion shows none.
- If Derek finds it too faint or too strong: change LIFT and DIP only. Too fast or slow: SECONDS.
- Not seen in Studio or on dev when written; no capture. If colours alone do not read as a ripple to him, the next step would be a tiny size swell of the pieces, which needs a check that the wash camera and overlays do not read the cat's box each frame.
