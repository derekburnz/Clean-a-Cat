--!strict
-- stuckOffCat: the idle hint's card (stuckPointer) keeps off the cat waiting at the counter, as stuckClear keeps it off
-- the HUD's buttons, Take among them (issue 5183). Without it the card stands over that cat on a phone. Needs
-- stuckClear. Read by UI/StuckPointer. Client only.
return { default = "off" }
