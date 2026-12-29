--!strict
-- OwnPriceRules (switch ownPrice, issue 5146): each player sees the price Roblox will really ask of them. The server
-- reads one price for everyone, but Roblox charges less in many countries and gives Roblox Plus members money off, and
-- only a client's own GetProductInfoAsync says so. OwnPriceController reads those and writes them over the server's
-- price attributes on this client alone, so every screen shows them with no change of its own.
--
-- The server's price stays beside it (BASE .. attribute) while they differ. What is said about the launch sale (the
-- struck regular price and its percent) is worked out from that one, so a lower own price never makes a sale look
-- bigger. The server never sees any of this: it decides every purchase as before. Pure, so
-- tests/specs/OwnPriceRules.spec.luau covers it.
local OwnPriceRules = {}

OwnPriceRules.FLAG = "ownPrice"
OwnPriceRules.BASE = "StorePrice_"
OwnPriceRules.REST = 0.3 -- seconds between two reads, so a phone never sends them all in one go
OwnPriceRules.LOOK = 3 -- seconds between looks for a price that is due

-- The price in Roblox's answer, or nil when there is none to use.
function OwnPriceRules.read(info: unknown): number?
	local price: unknown = if type(info) == "table" then (info :: any).PriceInRobux else nil
	if type(price) ~= "number" or price ~= price or price <= 0 or price == math.huge then
		return nil
	end
	return math.floor(price)
end

-- What each price attribute shows: the own price where there is one, else the server's. The prices in `together` (the
-- passes and the pack made of them) are added up and compared on screen, so they change only once all of them are in.
function OwnPriceRules.shown(
	server: { [string]: number },
	own: { [string]: number },
	together: { [string]: boolean }
): { [string]: number }
	local whole = true
	for attribute in server do
		if together[attribute] and own[attribute] == nil then
			whole = false
		end
	end
	local out: { [string]: number } = {}
	for attribute, price in server do
		out[attribute] = if whole or not together[attribute] then own[attribute] or price else price
	end
	return out
end

-- The server's price for `attribute`; `get` reads an attribute.
function OwnPriceRules.store(get: (attribute: string) -> unknown, attribute: string): unknown
	local base = get(OwnPriceRules.BASE .. attribute)
	return if base ~= nil then base else get(attribute)
end

return table.freeze(OwnPriceRules)
