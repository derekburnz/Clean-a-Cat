--!strict
-- fuseAllClear (issue 4196, Derek 2026-12-23: "make the fuse all menu better"): the Pets window's Fuse all confirm is
-- clear at a glance. One card per pet, not one per star step (nine one star pets read "x9 > x1 at three stars" on one
-- card), with the pet's name over a drawn green arrow and the pet that comes out on a gold round; every card one size,
-- as big as shows them all with no scroll, in rows from the top; the title, cards and buttons together in the middle
-- of the room; Back small and the green button saying how many pets it fuses (UI/FuseAllPanel,
-- shared/FuseAllViewRules). Client only; needs petsWindow and fuseAll. Off: the confirm of issue 3519, one card per
-- star step and two same size buttons.
return { default = "off" }
