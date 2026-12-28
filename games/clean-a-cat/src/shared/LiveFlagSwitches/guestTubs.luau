--!strict
-- guestTubs: a visitor sees the wash tub in another player's spa, in that spa's own look (issue 4913). Until now each
-- device drew only its own player's tub, so everyone else's spa had an empty mat. Read by GuestTubController.
return { default = "off" }
