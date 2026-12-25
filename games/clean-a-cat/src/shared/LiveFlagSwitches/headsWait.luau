--!strict
-- headsWait: (issue 4572, Derek 2026-12-25) other players' big heads over their spas (ownerHeads) stay hidden in the
-- tutorial and come in once the first cat is washed and the first goal shows; the player's own head always shows.
-- Needs firstCalm (the server's FirstCatWashed mark). Read by OwnerHeadController with OwnerHeadRules.waits; client
-- only, no save or remote change; off by default
return { default = "off" }
