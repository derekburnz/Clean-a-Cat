---
name: dry-own
description: Blow dry finished itself after a wait (issue 4284, switch dryOwn): cause, other steps checked
---
- Derek 2026-12-24 9:49 AM ET: "blow drying does it for you if you wait too long this shouldnt happen (was a rare bug cant repeat)".
- Cause (from the code, not seen in Studio): not a glitch. dryHold and drySlow had a built-in help: 6 s with no press (3 s without drySlow) and the dryer dried him alone. Looks rare because the finger tip comes at 2 s.
- dryOwn (off by default): DryStepRules.blowing never helps, so only a press fills the bar. everyTip's finger is the help for a stuck player.
- Other steps, read in ScrubController: perfume, claws, bow never finish themselves. The photo snaps itself only with photoTap off. Foam finishes itself only when nearly full after the player rubbed (washTrim); left alone.
