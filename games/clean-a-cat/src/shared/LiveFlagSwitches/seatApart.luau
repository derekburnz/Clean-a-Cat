--!strict
-- seatApart: (issue 4636, Derek 2026-12-25) owners waiting on the seats never sit in each other: a place is free only
-- when nobody is within a body of it, an owner keeps their seat until they have set off with their cat, the owners
-- move to the new seats when the seats are upgraded or a helper is hired, and with every seat held a newcomer stands
-- in a second row until one is free (WaitAreaRules, Spa/OwnerPickup, HelperReturnRules). Needs waitLeft; server and
-- client; off by default
return { default = "off" }
