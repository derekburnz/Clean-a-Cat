--!strict
-- claimClose: issue 4370: a Main Quest done in a menu closes that menu also when the next quest is in the same one,
-- because the done quest waits for a tap on Claim and the card with it only shows with the menus closed
-- (DoneCloseRules). Needs doneClose and questTapClaim. Client only. First session.
return { default = "off" }
