--!strict
-- returnWho: (issue 5300) the custom event return_who, kept in our own counts (needs eventTally): the end of a new
-- player's first day and their return on the next one, both with how long they played, daily gift claimed or not and
-- helper hired or not. shared/ReturnWhoRules.luau, server/Services/ReturnWhoService.luau. Analytics only: fixed words, no
-- name or id. Off: nothing is read or sent.
return { default = "off" }
