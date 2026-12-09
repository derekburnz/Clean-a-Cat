--!strict
-- MoreSounds: the wash and cat moments that had no sound yet (issue 2515, switch sfxPass). Each reuses a file already
-- uploaded under the group, pitched or softened, so nothing new needs an upload. Client only; listens only.
--
--   BathStart      the Bubble Bath step starts: a soft swell of bubbles (bathSwell, the foamSwell file, lower)
--   PawClipped     one front paw's claws are all clipped: a tiny two-note step (pawDone, the stepChime file, higher
--                  and quieter); ShakeOff still plays the full step chime when the whole step is done
--   PerfumeSpritz  while the player spritzes perfume: a light mist hiss (perfumeMist, the rinse loop pitched up and
--                  quiet), stopping MIST_HOLD seconds after the last puff
--   CatToWindow    a stray hops onto a window cushion: a friendly meow at the cat
--   CatReturned    a customer's cat goes home: a meow at the cat (the meow's own 4 s gap keeps it from stacking)
--
--   MoreSounds.start(Audio, Moments, isOn)   binds once; isOn() reads sfxPass
local MoreSounds = {}

MoreSounds.FLAG = "sfxPass"
MoreSounds.MIST_HOLD = 0.5 -- seconds; PerfumeSpritz comes about every 0.4 s while the finger holds

local started = false

local function at(instance: any): Instance?
	return if typeof(instance) == "Instance" then instance else nil
end

function MoreSounds.start(Audio: any, Moments: any, isOn: () -> boolean)
	if started or type(Moments) ~= "table" then
		return
	end
	started = true
	local mist: any = nil
	local mistAt = 0

	local function on(name: string, handler: (...any) -> ())
		local signal = Moments[name]
		if type(signal) == "table" and type(signal.Connect) == "function" then
			signal:Connect(function(...)
				if isOn() then
					handler(...)
				end
			end)
		end
	end

	on("BathStart", function(cat: any)
		Audio.play("bathSwell", { at = at(cat) })
	end)
	on("PawClipped", function(cat: any)
		Audio.play("pawDone", { at = at(cat) })
	end)
	on("PerfumeSpritz", function(cat: any)
		if mist == nil then
			mist = Audio.loop("perfumeMist", at(cat))
		end
		local now = os.clock()
		mistAt = now
		task.delay(MoreSounds.MIST_HOLD, function()
			if mistAt == now and mist then
				mist.stop()
				mist = nil
			end
		end)
	end)
	on("CatToWindow", function(cat: any)
		Audio.play("meow", { at = at(cat) })
	end)
	on("CatReturned", function(cat: any)
		Audio.play("meow", { at = at(cat) })
	end)
end

return MoreSounds
