--!strict
-- indexLegend (issue 3284, Derek 2026-12-16): in the tabbed Index's one list (needs indexTabs and indexOneList) the
-- detail box on the right becomes a small legend of the rarity sections, a tap on one jumps the list to it, and a
-- card tap opens a popout with that cat's details (chance always shown), closed by its X, a tap outside it or B on
-- a gamepad (UI/IndexTabs, IndexLegendRules). Client only, nothing saved.
return { default = "off" }
