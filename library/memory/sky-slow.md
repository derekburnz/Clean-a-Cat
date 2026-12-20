---
name: sky-slow
description: Slower spa to town day and night change (issue 3605, switch skySlow)
---
- Derek 2026-12-19 7:55 PM ET: "the night to day switch too fast fix that".
- Cause: skyFade (issue 2583) eased the look in 3 s while the clock runs forward 9.5 h (day to night) or 14.5 h (night to day), so the sun raced across the sky.
- Fix: switch skySlow (off), shared/SkyFadeRules.luau SLOW_SECONDS = 10; fades even with skyFade off. Music crossfade (Audio MUSIC_FADE) kept at 3 s.
- If Derek still finds it fast: raise SLOW_SECONDS, or stop the clock running forward (snap ClockTime, fade only colours).
- Trap: stylua is not on PATH in a cloud thread; apply prepush's StyLua diff by hand. prepush --full takes over 10 min (UI gate); run it in the background.
