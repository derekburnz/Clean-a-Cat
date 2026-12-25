--!strict
-- PriceReadRules: when a server reads a pass's or product's price from Roblox again (issue 4396). A server used to read
-- each price once, so one that was already running kept showing the old number after a price changed on Roblox (the
-- launch sale's end). PassService and PurchaseService look every minute and read the prices that are due.
-- Pure, so tests/specs/PriceReadRules.spec.luau covers it.
local PriceReadRules = {}

PriceReadRules.RETRY = 60 -- seconds between looks: a price Roblox did not give is asked for again at the next one
PriceReadRules.AGAIN = 600 -- seconds a price that was read counts as fresh

-- Whether a price is due for a read at `now` (os.clock()): never read, or read AGAIN seconds ago or more.
function PriceReadRules.due(readAt: number?, now: number): boolean
	return readAt == nil or now - readAt >= PriceReadRules.AGAIN
end

return table.freeze(PriceReadRules)
