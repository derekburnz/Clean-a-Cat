--!strict
-- giveUpClear: a Give up never leaves a stuck customer (issue 4170; Derek 2026-12-23: "if someone gives up the waiting
-- customer stays which fills up all waiting spots causing issues"). The owner leaves the waiting area at once; the cat
-- goes back to the counter when a place is free, else its owner goes home with it and the next cat is handed out
-- (Shared.GiveUpClearRules; SpaService.onGiveUp, Spa/OwnerPickup, CarryController). Needs giveUp.
return { default = "off" }
