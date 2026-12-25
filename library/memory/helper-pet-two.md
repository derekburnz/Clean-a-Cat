---
name: helper-pet-two
description: Second pet box on a helper's row in Helpers (issue 3928, helperPetTwo)
---
- Derek 2026-12-22: "show a 2nd box with pet beside the other box (only if they have the pass and 2 pets equipped per helper)". So never an empty second box, and one box when only one slot is filled.
- Rule HelperViewRules.secondPetOf, drawn by petBox in UI/HelpersWindow. Tap on box 2 opens Pets with slot <id>2 picked.
- Small phones (667 and 705 wide) had no room for the second box: once such a row is tight, every row puts Takes and Level up on two lines, so buttons line up.
- Gate draws pet pictures blank: portraits are to be seen on dev.
