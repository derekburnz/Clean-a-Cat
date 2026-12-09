--!strict
-- EventViewRules: the live events banner's short rows (switch eventIcons, issue 2336; Derek 2026-12-08: "too much
-- text on some of the events ... just like a symbol ... and then if someone clicks into it, have explain more").
-- With the switch on, each running effect is a picture and a few letters ("2x" beside the coin); a tap on the banner
-- shows the full lines (EventRules.line, "2x coins for 1h 20m") for a few seconds. Pure, so
-- tests/specs/EventViewRules.spec.luau covers it; UI/EventBanner draws it.
--
--   EventViewRules.short(name, value, seconds)   the row's words and picture (an Icons name), or nil when the full
--                                                line would be nil (the effect is not running)
local EventRules = require(script.Parent:WaitForChild("EventRules"))

local EventViewRules = {}

EventViewRules.FLAG = "eventIcons"
EventViewRules.OPEN_SECONDS = 6 -- a tap shows the full lines this long

-- each effect's picture, so a child who cannot read knows what the row is about
EventViewRules.PICTURES = table.freeze({
	coins = "Coins",
	visitors = "Star",
	rareRush = "Sparkle",
	freeBow = "Bow",
}) :: { [string]: string }

local function times(value: number): string
	return if value % 1 == 0 then `{math.floor(value)}x` else `{string.format("%.1f", value)}x`
end

function EventViewRules.short(name: string, value: number, seconds: number): (string?, string?)
	if EventRules.line(name, value, seconds) == nil then
		return nil, nil
	end
	local picture = EventViewRules.PICTURES[name]
	if name == "freeBow" then
		return "Free", picture
	end
	return times(value), picture
end

return table.freeze(EventViewRules)
