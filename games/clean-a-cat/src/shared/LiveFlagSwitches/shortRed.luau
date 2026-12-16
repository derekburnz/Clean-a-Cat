--!strict
-- shortRed (issue 3372, Derek 2026-12-16: "the red when not being able to afford something looks more like a pink
-- then red its not obvious"): a buy button the player cannot afford yet is one clear red in the Build window, the
-- Helpers window and its tub tab, the Town Stall, the Event Booth and the Snow Globe. Off, they keep the lilac grey
-- of issue 825, which the warm theme turns raspberry pink. Read by UI/ShortLook (ShortLookRules). Client only.
-- Needs nothing.
return { default = "off" }
