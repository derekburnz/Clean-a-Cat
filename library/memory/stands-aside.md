---
name: stands-aside
description: Advent board and feedback mailbox moved off the spa walks (issue 3307, standsAside): why, limits
---

- Derek 2026-12-16 9:04 and 9:06 AM ET: "advent calendar is a little too much in the walkway find somewhere else to move it"; "the feedback stand should move also its in the path walkway". Earlier (2026-12-09, issue 2567) he said the stations were too close together; that fix (stationLayout) put both 36 studs out on a spa's bearing, which is the middle of the walk to the fountain.
- Fix: switch standsAside (issue 3307), spots in TownPropRules.ASIDE. Placement is all code (TownMapService), no Studio step.
- Limits found: station props must stay on the paving (radius under 58 or so). The lawn is 0.4 lower, has a hedge row at radius 67 and winter lights over the paving edge (radius 59.5 up, 6.4 high; the advent board is 18 tall). Half a gap between a walk and a station is about 28 studs, so the 11 stud board cannot clear the whole 20 stud walk and the booth: it sits 9 studs from the walk's middle, 4 from the booth. If Derek still finds it in the way, the next step is a model change (move a hedge, or a smaller board), not another spot.
- Picture tool: library/areas/gameplay/tools/topdown/town.py (the square from above with props, walks, rings).
