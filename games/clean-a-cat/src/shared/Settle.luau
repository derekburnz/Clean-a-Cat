--!strict
-- Settle (switch settleLoop, issue 4519): for a listener that moves or sizes the very piece it listens to. Its own
-- change calls it again while it still runs, and Roblox cut that off only some 80 calls deep ("Maximum event
-- re-entrancy depth exceeded"), leaving the piece wherever it was. Wrapped, a call that comes in while the listener
-- runs is remembered and run after it, so it still ends where nothing moves any more, and a piece that flips between
-- two places stops after ROUNDS.
--
-- It counts on Roblox calling listeners at once (SignalBehavior Immediate, today's default): deferred, the second call
-- comes after the first has ended and ROUNDS no longer holds it.
--
--   Settle.FLAG             the switch key; `isOn` below asks LiveFlags
--   Settle.ROUNDS           how often one change may run the listener
--   Settle.wrap(fn, isOn)   the listener to connect in fn's place; off, it is fn itself
local Settle = {}

Settle.FLAG = "settleLoop"
Settle.ROUNDS = 8

function Settle.wrap(fn: () -> (), isOn: () -> boolean): () -> ()
	local running = false
	local again = false
	return function()
		if running then
			again = true
			return
		end
		if not isOn() then
			fn()
			return
		end
		running = true
		for _ = 1, Settle.ROUNDS do
			again = false
			local ok, err = pcall(fn :: () -> any)
			if not ok then
				running = false
				error(err, 0)
			end
			if not again then
				break
			end
		end
		running = false
	end
end

return Settle
