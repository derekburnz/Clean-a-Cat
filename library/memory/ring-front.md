---
name: ring-front
description: Town stand rings in front of each stand, picture in the middle (issue 3527, ringFront, PR 3533)
---
- Derek 2026-12-17 7:01 PM ET, picture of the Event Booth and advent rings: "make the symbols in the circles can move stations around and make them bigger if needed". Read as: the picture fully inside its ring, in the middle.
- Cause: with stationLayout the ring circles the stand (StandRing.around), so the picture lay in the strip between the body's front and the rim, on or past the rim; WalkUpRules.apart shrank rings after the picture was placed.
- Fix, switch ringFront (needs stationLayout): ring on the paving in front of the body, back rim FRONT_GAP 1 stud clear, FRONT_RADIUS 6, picture in the middle (TownPropRules.frontOffset, StandRing.ahead). The Pet Stall's reach 20 fits it to 5.75.
- Review-QA sent it back once: a front ring reaches toward the fountain, so the mailbox ring was 6 studs from a 20 stud spa walk's middle and would open the card on passers. Fix: FRONT_SPOTS moves the mailbox beside the Ideas Board (the only gap with no ring; board turned 7 deg) and spreads advent and Event Booth 8.5 deg each side of their gap. All rims 10.5+ from walk middles. Rule found: a gap between two walks holds only ONE front ring; a second ringed stand needs a gap with no ring (Board or Leaderboards).
- The Pet Stall must not move: TownStallService range checks the buy from the Spot_Stall attachment, not the model.
- Check tool: library/areas/gameplay/tools/topdown/town.py with "front": true. Pictures: shared folder work/3527-ring-front/.
