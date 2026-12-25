--!strict
-- JoinHold: keeps what the server sends a player who is still joining until their client listens (switch readyFirst,
-- issue 4535). Roblox keeps an event that arrives before anyone listens, but hands it to the first listener alone. A
-- device that started slower than its save loaded lost the first Builds, Pets and more for every listener after the
-- first: the Build window showed an empty spa until the next send.
--
-- NetService asks take() before each send. The first one for a player starts the wait; from then on every send is kept,
-- in order and copied as it was, until free(): the client's ClientReady, or MOST_SECONDS after the first one, so a
-- client that never says it still gets everything. Knows no Roblox service, so tests/specs/JoinHold.spec.luau covers it.
local JoinHold = {}
JoinHold.__index = JoinHold

JoinHold.FLAG = "readyFirst"
JoinHold.REMOTE = "ClientReady" -- () client -> server, once, when every controller has started
JoinHold.MOST_SECONDS = 60 -- longer than a slow phone takes to start

type Kept = { name: string, args: { n: number, [number]: any } }

export type JoinHold<K> = {
	free: (self: JoinHold<K>, key: K) -> (),
	take: (self: JoinHold<K>, key: K, on: boolean, name: string, ...any) -> boolean,
	forget: (self: JoinHold<K>, key: K) -> (),
	waiting: (self: JoinHold<K>, key: K) -> boolean,
}

-- A table as it is now, all the way down, as a remote would send it: the save goes on changing while it waits.
local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out: { [any]: any } = {}
	for key, item in value do
		out[key] = copy(item)
	end
	return out
end

-- `send(key, name, ...)` sends for real. `later(seconds, fn)` runs fn after a time (task.delay).
function JoinHold.new<K>(
	send: (key: K, name: string, ...any) -> (),
	later: (seconds: number, fn: () -> ()) -> ()
): JoinHold<K>
	local free: { [K]: boolean } = {}
	local kept: { [K]: { Kept } } = {}
	local self = {}

	-- The player listens: sends what waited, in order, and nothing waits from now on.
	function self.free(_self: any, key: K)
		if free[key] then
			return
		end
		free[key] = true
		local list = kept[key]
		kept[key] = nil
		for _, item in list or {} :: { Kept } do
			send(key, item.name, table.unpack(item.args, 1, item.args.n))
		end
	end

	-- True when the send was kept; false when the caller sends it now. `on`: the switch.
	function self.take(_self: any, key: K, on: boolean, name: string, ...: any): boolean
		if free[key] then
			return false
		end
		local list = kept[key]
		if list == nil then
			if not on then
				return false
			end
			local made: { Kept } = {}
			kept[key] = made
			list = made
			later(JoinHold.MOST_SECONDS, function()
				if kept[key] == made then
					self:free(key)
				end
			end)
		end
		local args = table.pack(...)
		for index = 1, args.n do
			args[index] = copy(args[index])
		end
		table.insert(list :: { Kept }, { name = name, args = args :: any })
		return true
	end

	-- The player left.
	function self.forget(_self: any, key: K)
		free[key] = nil
		kept[key] = nil
	end

	function self.waiting(_self: any, key: K): boolean
		return kept[key] ~= nil
	end

	return self :: any
end

return JoinHold
