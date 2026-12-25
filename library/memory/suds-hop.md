---
name: suds-hop
description: Tutorial kitten vanished on the way into the tub (issue 4130, sudsHop): cause, fix, limits
---
- Derek 2026-12-23 5:46 PM ET: "the tutorial where you take scrubbs to the bathtub it kinda just blanks then he appears in the bathtub instead of the normal animation it shows when you do it with a customer cat later". He says Scrubs; the code and tips call the tutorial kitten Suds. Issue 4130, switch sudsHop.
- Cause (from the code, not seen in Studio): the wash room (WashScreenController, washStage) hides every figure while it is up. A customer's carried cat is a Workspace model named CleanACat_CarriedCat with CanQuery off, exempt by that name (stageForeign, looseChild). The opening's kitten kept its asset name (CleanACat_Cat_Suds_Dirty_Loaf, a figure by WashScreenRules.FIGURE_PREFIXES) in the folder CleanACat_OpeningScene, so he was hidden the moment the room appeared, mid hop. With placeAfterHop the server's tub kitten only comes after the landing, so the tub stood empty in between.
- Fix (switch on): OpeningController.showHop from setDown renames the kitten (WashScreenRules.heldName, CARRIED), sets CanQuery off and parents him to Workspace; clearScene destroys him. Spec in WashScreenRules.spec.
- Limits: no check runs the real WashScreenController, so the proof is Derek's look on dev with a fresh save (Settings, Reset save). If he still sees a gap, look next at the time between the landing and the server's kitten (placeAfterHop asks only after the hop; customers ask a little before, walkSteady).
- General trap: anything new that must show while the wash room is up needs the carried name, a CleanACat_Fx name of the wash's own, or the WashOwn mark (washToolSeen); a model named CleanACat_Cat_* or CleanACat_NPC_* is hidden everywhere.
