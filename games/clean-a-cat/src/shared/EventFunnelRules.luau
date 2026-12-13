--!strict
-- EventFunnelRules (switch eventFunnel, issue 2987): the Winter Bells funnel event_v1, once per save. It answers what
-- share of the players who joined during the event earned bells, opened the event booth and bought with bells.
-- EventFunnelService sends it. A step done fills in every step before it, as onboarding_v3 does, so a player who opens
-- the booth before earning a bell still reads as one path. Pure, so the specs check it.
local EventFunnelRules = {}

EventFunnelRules.FLAG = "eventFunnel"
EventFunnelRules.FUNNEL = "event_v1"
EventFunnelRules.BOOTH_WINDOW = "EventBooth" -- LeaveRules.WINDOWS name of the event booth window
EventFunnelRules.STEPS = table.freeze({
	"event_seen", -- 1 the save loaded while the event runs
	"first_bells", -- 2 the first bells earned
	"booth_opened", -- 3 the event booth window opened
	"first_bell_buy", -- 4 the first thing bought with bells (booth item, Snow Crate or snow globe roll)
	"third_bell_buy", -- 5 the third
}) :: { string }

-- The nth bells buy that is a step of its own.
local BUY_STEPS: { [number]: string } = { [1] = "first_bell_buy", [3] = "third_bell_buy" }
EventFunnelRules.MAX_BUYS = 3

-- The save's funnel key of step `step` (Telemetry.funnelStep marks the same key).
function EventFunnelRules.key(step: number): string
	return `{EventFunnelRules.FUNNEL}:{step}`
end

-- The save's funnel key that remembers the nth bells buy.
function EventFunnelRules.buyKey(n: number): string
	return `{EventFunnelRules.FUNNEL}:buy{n}`
end

-- The steps to send, in order, for reaching `name`: it and every step before it not yet in `logged`. Empty for a
-- name that is no step or a step already logged.
function EventFunnelRules.due(logged: { [string]: boolean }, name: string): { number }
	local target = table.find(EventFunnelRules.STEPS, name)
	if target == nil or logged[EventFunnelRules.key(target)] then
		return {}
	end
	local due = {}
	for step = 1, target do
		if not logged[EventFunnelRules.key(step)] then
			table.insert(due, step)
		end
	end
	return due
end

-- Counts one more bells buy in `logged` (up to MAX_BUYS) and returns the step it reaches, if any.
function EventFunnelRules.countBuy(logged: { [string]: boolean }): string?
	for n = 1, EventFunnelRules.MAX_BUYS do
		local key = EventFunnelRules.buyKey(n)
		if not logged[key] then
			logged[key] = true
			return BUY_STEPS[n]
		end
	end
	return nil
end

return EventFunnelRules
