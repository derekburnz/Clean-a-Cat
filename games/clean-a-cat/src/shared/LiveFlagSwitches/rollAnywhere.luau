--!strict
-- rollAnywhere: (issue 3774) Snow Globe rolls, shard buys and Snow Crate buys work from an open window wherever the
-- player stands, not only within reach of the Event Booth: a window opened at the booth stayed open after walking
-- away and its taps were dropped (Derek 2026-12-21). Bells only, each handler still checks the event, the bells and
-- its arguments, and the rate limits stay. Read by BellService.buyReach (EventGachaService, BellService).
return { default = "off" }
