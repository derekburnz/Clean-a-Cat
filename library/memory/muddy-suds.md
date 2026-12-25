---
name: muddy-suds
description: Three brown circles on Suds's before picture in the tutorial result card (issue 4131)
---
- Derek 2026-12-23 5:47 PM ET, with a picture: "fix how the left screen looks with the 3 random sploches in tutorial".
- Cause: Suds was the one washable cat with no `Suds_Dirty<n>` portraits, so `UI/RecapBeforeAfter.mudCoat` (the stand-in: brown film plus three round frames) drew over his clean picture.
- Fix (thread's pick): real muddy Suds pictures from his model, levels 1 to 4, same script as every cat (`ui_renders.py --only portrait_suds_dirty`, about 2 minutes, then `ui_compose.py`; the `_ink` finals are the files in `ui/icons/portraits/`). PR 4143 holds the pictures (merged), gate PR 4148, upload run 51463013455 (the task thread dispatches upload-asset itself once the gate PR merges), PR 4157 wires the four ids in `PortraitIds.luau` and closes the issue. No preload added for them (a first session preload change would need its own switch).
- The stand-in coat was left as it is; it now draws only for a cat with no muddy pictures or when a picture fails to load. Midas in PortraitIds is the starter pet, not a washable cat.
- Check sheet: shared folder work/4131-muddy-suds/.
