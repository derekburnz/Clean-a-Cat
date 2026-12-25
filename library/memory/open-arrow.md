---
name: open-arrow
description: Opening edge arrow to the counter cat and tub (issue 3837, openArrow, PR 3844)
---
- From the first minute pass (PR 3836, findings 1, 2): counter cat and tub behind the camera on a small phone, nothing pointed there. ShowHow's finger drops a spot behind the camera (project() nil); there was no screen edge arrow anywhere before.
- Fix (switch openArrow, client only): OpenArrowController draws the Pointer picture at the screen edge toward the target while it is off screen. Targets: OpeningController.leadSpot (kitten to tub), CarryController.takePoint (carry "door"), tubPoint ("arms"). Carry ones only while the guide is on its list's first goal (OpenArrowRules.early). Behind camera: left or right edge; touch keeps the bottom third clear. No camera turn (wash-loop page: no camera turning by itself).
- Traps: casting script.Parent.Parent to Instance breaks luau-lsp require resolution; use require(script.Parent.Parent:WaitForChild("UI")...) chains. Vault check wants a library/_shared/code-map/<feature>.md line for a new switch.
- Not yet seen in Studio or on dev.
