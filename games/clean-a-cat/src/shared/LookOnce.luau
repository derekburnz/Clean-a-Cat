--!strict
-- LookOnce (switch lookOnce, issue 4514): which pieces of the UI a listener has already looked at. Roblox fires
-- DescendantAdded for a frame and then for every piece inside it, so a listener that also walks through what is inside
-- each one looks at a piece once for every frame round it. The whole HUD arriving at a join (about 5,700 pieces) was
-- 46,000 looks in one go, and slow devices stood still for over 15 seconds.
--
--   LookOnce.FLAG          the switch key; its readers ask LiveFlags
--   LookOnce.new()         a list of its own for one listener
--   list.fresh(piece)      true the first time a piece is asked about since the last again(), false after that
--   list.again()           forgets every piece: the next ask about each one is true
--
-- The list never keeps a piece alive.
local LookOnce = {}

LookOnce.FLAG = "lookOnce"

export type List = {
	fresh: (piece: any) -> boolean,
	again: () -> (),
}

function LookOnce.new(): List
	local seen: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	return {
		fresh = function(piece: any): boolean
			if seen[piece] then
				return false
			end
			seen[piece] = true
			return true
		end,
		again = function()
			table.clear(seen)
		end,
	}
end

return LookOnce
