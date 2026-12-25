--!strict
-- groupAsk: (issue 4507, Derek 2026-12-25: "not as many people joining group") from the end of the tutorial, or the
-- first goal claimed, a small group tile has the Starter Pack's spot on screen until the player joins or taps its X
-- (saved): the free pet crate and 2x wash coins for 15 minutes, once a save, paid by the server only after it sees the
-- player in the group. When Roblox is slow to show a join the server looks again for 95 s and at the next join. The
-- recap's Lucky Hour row reads "2x coins". Read by GroupAskRules.
return { default = "off" }
