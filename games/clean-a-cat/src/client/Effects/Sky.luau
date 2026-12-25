--!strict
-- Sky: the draft sky and light for the opening and the street (Derek 2026-11-24 3:34 PM ET: "draft the
-- world/background and sky to help set the atmosphere"). A warm, soft early afternoon in the Bubble Pastel style:
-- a pastel pink haze on the horizon fading to lavender, big soft clouds, gentle bloom and a slight warm tint.
-- Model-Agent drafts the world and background around it.
--
-- Client only, like every Effect: Lighting changes made here are this player's own and never replicate. Behind the
-- switch `skyDraft` (off by default, on in the dev experience): Sky.watch applies it while the switch is on and puts
-- every value it changed back when it goes off, so the switch is an instant rollback.
--
-- API
--   Sky.LOOK                      every value it sets, in one table, so a change of mind is a one-line edit
--   Sky.NIGHT                     the night look for the town circle (issue 2174, switch townSky): deep blue and purple,
--                                 stars and a moon; the same shape as LOOK
--   Sky.SOFT                      the softer day look (issue 2540, switch softLight): less sun, more even ambient, softer
--                                 shadows, less contrast and bloom, no sun rays; the same shape as LOOK
--   Sky.setSoft(on)               uses SOFT for the day look (on) or LOOK (off); EffectsController calls it as the
--                                 softLight switch turns
--   Sky.apply(look)               sets the look ("day", the default, "soft" or "night"; safe to call twice; a change of look
--                                 puts the first back before it sets the second)
--   Sky.FADE_SECONDS              how long a change of look takes with skyFade on (issue 2583)
--   Sky.setFade(on)               with on, a change between looks (day, soft, night) eases every light, haze, colour and
--                                 bloom value over FADE_SECONDS instead of snapping; the clock runs forward, so the
--                                 sun sets on the way out to town and rises on the way back in
--   Sky.SLOW_FADE_SECONDS         how long a change of look takes with skySlow on (issue 3605), skyFade on or off
--   Sky.setSlow(on)               with on, a change between looks fades over SLOW_FADE_SECONDS (EffectsController)
--   Sky.setStill(on)              with on (switch starsStill, issue 4581), a fade hides the stars and moon while the
--                                 clock runs and brings them out once it stands still (EffectsController)
--   Sky.clockTarget(from, to)     pure: the ClockTime to ease to, 0 to 24: forward from day to midnight and on to day,
--                                 back the short way when a fade is turned round halfway
--   Sky.revert()                  puts back what apply changed and removes what it added
--   Sky.setNight(on)              asks for the night look (on) or not; TownSky calls it as the player steps out of or
--                                 into a spa, and the day look (if skyDraft is on) comes back by itself
--   Sky.watch(flagAttribute)      applies or reverts as ReplicatedStorage's attribute turns true or not
--   Sky.DUSK                      the dusk look (issue 2793, switch cameraLook): a low warm sun, peach and rose haze,
--                                 long soft shadows; only camera mode's Time of day lock uses it
--   Sky.setLock(name)             camera mode's Time of day lock (issue 2793): "day", "dusk" or "night" wins over the
--                                 spa's day and the town's night until setLock(nil), so video cuts match
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SkyFadeRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SkyFadeRules")) :: any

local Sky = {}

-- Tuned down 2026-11-24 after Sync-Agent's phone check (studio-reports/opening-sky-2026-11-24.md): the first draft
-- washed the street out (pavement L 0.52 to 0.97, road against pavement 5.4:1 to 3.0:1, the spa's sign panel lost
-- in the wall), so less brightness, exposure and bloom, and the haze pushed out to the horizon. The second check had
-- road against pavement at 4.3:1 on the a06 view, so a touch less exposure and more contrast for 4.5:1.

local PREFIX = "CleanACat_Sky_"

-- Derek 2026-12-09: "the light change from day to night and sky is really aggressive when stepping outside spa bounds
-- into town make it more gentle transition". Three seconds, eased in and out, the same as the music's crossfade.
Sky.FADE_SECONDS = 3
-- Derek 2026-12-19: "the night to day switch too fast fix that" (issue 3605, switch skySlow). The clock runs 9.5 to
-- 14.5 hours in one fade, so 3 s made the sun race across the sky; with skySlow on a change takes
-- SkyFadeRules.SLOW_SECONDS.
Sky.SLOW_FADE_SECONDS = SkyFadeRules.SLOW_SECONDS

Sky.LOOK = table.freeze({
	lighting = table.freeze({
		ClockTime = 14.5,
		GeographicLatitude = 35,
		Brightness = 2,
		Ambient = Color3.fromRGB(110, 105, 125),
		OutdoorAmbient = Color3.fromRGB(138, 130, 150),
		ColorShift_Top = Color3.fromRGB(255, 236, 214),
		EnvironmentDiffuseScale = 0.45,
		EnvironmentSpecularScale = 0.35,
		ShadowSoftness = 0.35,
		ExposureCompensation = -0.3,
	} :: { [string]: any }),
	atmosphere = table.freeze({
		Density = 0.22,
		Offset = 0.6, -- pushed out, so the haze sits on the horizon and not on the street
		Color = Color3.fromRGB(255, 214, 226), -- pastel pink haze
		Decay = Color3.fromRGB(186, 170, 220), -- fading to lavender
		Glare = 0.12,
		Haze = 0.8,
	} :: { [string]: any }),
	sky = table.freeze({
		SunAngularSize = 16,
		MoonAngularSize = 9,
		StarCount = 1000,
		CelestialBodiesShown = true,
	} :: { [string]: any }),
	clouds = table.freeze({
		Cover = 0.6,
		Density = 0.55,
		Color = Color3.fromRGB(255, 247, 250),
	} :: { [string]: any }),
	colorCorrection = table.freeze({
		Saturation = 0.1,
		Contrast = 0.15,
		Brightness = 0,
		TintColor = Color3.fromRGB(255, 250, 244),
	} :: { [string]: any }),
	bloom = table.freeze({ Intensity = 0.15, Size = 24, Threshold = 2.4 } :: { [string]: any }),
	sunRays = table.freeze({ Intensity = 0.05, Spread = 0.6 } :: { [string]: any }),
})

-- The night look (issue 2174, Derek 2026-12-08: "custom sky with snow falling that you can see only when outside"):
-- deep blue and purple, many stars, a big soft moon and a little bloom so lamps glow. Kept bright enough that the
-- street and the spas stay readable on a phone: ambient never below about 70 of 255.
Sky.NIGHT = table.freeze({
	lighting = table.freeze({
		ClockTime = 0,
		GeographicLatitude = 35,
		Brightness = 1.2,
		Ambient = Color3.fromRGB(78, 76, 128),
		OutdoorAmbient = Color3.fromRGB(96, 92, 150),
		ColorShift_Top = Color3.fromRGB(150, 160, 255),
		EnvironmentDiffuseScale = 0.5,
		EnvironmentSpecularScale = 0.35,
		ShadowSoftness = 0.5,
		ExposureCompensation = 0.1,
	} :: { [string]: any }),
	atmosphere = table.freeze({
		Density = 0.25,
		Offset = 0.5,
		Color = Color3.fromRGB(70, 60, 130), -- indigo haze
		Decay = Color3.fromRGB(40, 30, 90), -- fading to deep purple
		Glare = 0,
		Haze = 1.2,
	} :: { [string]: any }),
	sky = table.freeze({
		SunAngularSize = 0,
		MoonAngularSize = 20,
		StarCount = 3000,
		CelestialBodiesShown = true,
	} :: { [string]: any }),
	clouds = table.freeze({
		Cover = 0.35,
		Density = 0.4,
		Color = Color3.fromRGB(120, 110, 170),
	} :: { [string]: any }),
	colorCorrection = table.freeze({
		Saturation = 0.1,
		Contrast = 0.1,
		Brightness = 0,
		TintColor = Color3.fromRGB(235, 232, 255),
	} :: { [string]: any }),
	bloom = table.freeze({ Intensity = 0.35, Size = 24, Threshold = 1.6 } :: { [string]: any }),
	sunRays = table.freeze({ Intensity = 0, Spread = 0.6 } :: { [string]: any }),
})

-- The soft day look (Derek 2026-12-09: "the light is a little too aggressive in the game now. Lighting doesn't have
-- to be like that ambient"). The sun drops from 2 to 1.3 and the ambient rises, so light comes evenly from all round
-- instead of one hard side; shadows soften, specular shine and sun glare drop, contrast and bloom come down so neon
-- trims and white walls stop glowing, and there are no sun rays. Exposure stays a touch under zero so the raised
-- ambient does not wash the cream walls out.
Sky.SOFT = table.freeze({
	lighting = table.freeze({
		ClockTime = 14.5,
		GeographicLatitude = 35,
		Brightness = 1.3,
		Ambient = Color3.fromRGB(132, 127, 142),
		OutdoorAmbient = Color3.fromRGB(150, 144, 160),
		ColorShift_Top = Color3.fromRGB(255, 242, 228),
		EnvironmentDiffuseScale = 0.6,
		EnvironmentSpecularScale = 0.2,
		ShadowSoftness = 0.7,
		ExposureCompensation = -0.35,
	} :: { [string]: any }),
	atmosphere = table.freeze({
		Density = 0.2,
		Offset = 0.6,
		Color = Color3.fromRGB(255, 220, 230),
		Decay = Color3.fromRGB(190, 176, 222),
		Glare = 0.04,
		Haze = 0.7,
	} :: { [string]: any }),
	sky = Sky.LOOK.sky,
	clouds = Sky.LOOK.clouds,
	colorCorrection = table.freeze({
		Saturation = 0.05,
		Contrast = 0.04,
		Brightness = 0,
		TintColor = Color3.fromRGB(255, 251, 246),
	} :: { [string]: any }),
	bloom = table.freeze({ Intensity = 0.06, Size = 20, Threshold = 2.9 } :: { [string]: any }),
	sunRays = table.freeze({ Intensity = 0, Spread = 0.6 } :: { [string]: any }),
})

-- The dusk look (issue 2793, switch cameraLook: camera mode's Time of day, for video footage): a low warm sun, a peach
-- and rose haze on the horizon, longer softer shadows and a little more bloom. Between the day and night looks, and
-- kept as bright as the night look's floor so the street reads on a phone.
Sky.DUSK = table.freeze({
	lighting = table.freeze({
		ClockTime = 17.6,
		GeographicLatitude = 35,
		Brightness = 1.6,
		Ambient = Color3.fromRGB(118, 100, 118),
		OutdoorAmbient = Color3.fromRGB(140, 116, 130),
		ColorShift_Top = Color3.fromRGB(255, 196, 150),
		EnvironmentDiffuseScale = 0.5,
		EnvironmentSpecularScale = 0.3,
		ShadowSoftness = 0.55,
		ExposureCompensation = -0.15,
	} :: { [string]: any }),
	atmosphere = table.freeze({
		Density = 0.26,
		Offset = 0.55,
		Color = Color3.fromRGB(255, 190, 170), -- peach haze
		Decay = Color3.fromRGB(200, 140, 170), -- fading to rose
		Glare = 0.2,
		Haze = 1,
	} :: { [string]: any }),
	sky = table.freeze({
		SunAngularSize = 20,
		MoonAngularSize = 9,
		StarCount = 300,
		CelestialBodiesShown = true,
	} :: { [string]: any }),
	clouds = table.freeze({
		Cover = 0.55,
		Density = 0.5,
		Color = Color3.fromRGB(255, 214, 200),
	} :: { [string]: any }),
	colorCorrection = table.freeze({
		Saturation = 0.12,
		Contrast = 0.1,
		Brightness = 0,
		TintColor = Color3.fromRGB(255, 238, 226),
	} :: { [string]: any }),
	bloom = table.freeze({ Intensity = 0.22, Size = 24, Threshold = 2.1 } :: { [string]: any }),
	sunRays = table.freeze({ Intensity = 0.04, Spread = 0.6 } :: { [string]: any }),
})

type Saved = { target: Instance, values: { [string]: any } }

local saved: { Saved } = {} -- properties apply changed on instances it did not make, to put back
local made: { Instance } = {} -- instances apply added
local applied = false
local appliedLook = "day"
local dayWanted = false -- the skyDraft switch
local nightWanted = false -- TownSky says the player is outside a spa with townSky on
local softWanted = false -- the softLight switch
local fadeWanted = false -- the skyFade switch
local slowWanted = false -- the skySlow switch (issue 3605)
local stillWanted = false -- the starsStill switch (issue 4581)
local lockWanted: string? = nil -- camera mode's Time of day lock (issue 2793): "day", "dusk" or "night"
local targets: { [string]: Instance } = {} -- the instance each group of a look was set on, while applied
local tweens: { Tween } = {} -- the fade running, if any
local starsTask: thread? = nil -- waits for the clock to stand still before the stars come out (starsStill)

local function stopFade()
	if starsTask then
		task.cancel(starsTask)
		starsTask = nil
	end
	for _, tween in tweens do
		tween:Cancel()
	end
	table.clear(tweens)
end

-- Never past 24: Roblox stops the clock at 0 there, so a fade aimed at 38.5 left the spa in the dark (issue 4648).
function Sky.clockTarget(from: number, to: number): number
	if to == 0 and from % 24 >= 12 then
		return 24
	end
	return to
end

local function set(target: Instance, values: { [string]: any }, remember: boolean)
	local before: { [string]: any } = {}
	for name, value in values do
		local ok, old = pcall(function(): any
			return (target :: any)[name]
		end)
		if ok then
			before[name] = old
			pcall(function()
				(target :: any)[name] = value
			end)
		end
	end
	if remember then
		table.insert(saved, { target = target, values = before })
	end
end

-- The one instance of `className` under `parent`: an existing one is changed (and put back on revert), else a new
-- one is made (and removed on revert).
local function useOrMake(parent: Instance, className: string, values: { [string]: any }): Instance
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		set(existing, values, true)
		return existing
	end
	local created = Instance.new(className)
	created.Name = PREFIX .. className
	set(created, values, false)
	created.Parent = parent
	table.insert(made, created)
	return created
end

-- Stars turn with the clock, and a fade runs it for hours, so they raced over the sky at any fade length. With
-- starsStill on they (and the moon) are gone while it runs, then come out once and stay put.
local function starsOut(sky: Instance, goal: { [string]: any }, seconds: number)
	starsTask = task.delay(seconds, function()
		starsTask = nil
		local target = sky :: any
		target.StarCount = goal.StarCount
		local moon = TweenService:Create(
			sky,
			TweenInfo.new(
				SkyFadeRules.MOON_SECONDS,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.Out
			),
			{ MoonAngularSize = goal.MoonAngularSize }
		)
		table.insert(tweens, moon)
		moon:Play()
	end)
end

-- Eases every number and colour of `look` from what shows now; anything else (a switch like CelestialBodiesShown)
-- is set at once. Only on the instances the first apply set, so revert still puts back the world's own values.
local function fadeTo(look: any)
	stopFade()
	local seconds = SkyFadeRules.seconds(fadeWanted, slowWanted, Sky.FADE_SECONDS)
		or Sky.FADE_SECONDS
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for group: string, values: { [string]: any } in look do
		local found: Instance? = targets[group]
		if found == nil or found.Parent == nil then
			continue
		end
		local target = found :: Instance
		local goal: { [string]: any } = {}
		for name, value in values do
			local kind = typeof(value)
			if kind == "number" or kind == "Color3" then
				goal[name] = value
			else
				pcall(function()
					(target :: any)[name] = value
				end)
			end
		end
		if group == "sky" and stillWanted then
			local during, after = SkyFadeRules.splitSky(goal)
			for name, value in SkyFadeRules.HIDDEN do
				(target :: any)[name] = value
			end
			goal = during
			starsOut(target, after, seconds)
		end
		if group == "lighting" and type(goal.ClockTime) == "number" then
			Lighting.ClockTime = Lighting.ClockTime % 24 -- a fade that ended on 24 starts the next from 0
			goal.ClockTime = Sky.clockTarget(Lighting.ClockTime, goal.ClockTime)
		end
		local ok, tween = pcall(function(): Tween
			return TweenService:Create(target, info, goal)
		end)
		if ok then
			table.insert(tweens, tween)
			tween:Play()
		else
			set(target, goal, false)
		end
	end
end

function Sky.apply(lookName: string?)
	local name: string = if lookName == "night"
			or lookName == "soft"
			or lookName == "dusk"
		then lookName :: string
		else "day"
	local look = if name == "night"
		then Sky.NIGHT
		elseif name == "soft" then Sky.SOFT
		elseif name == "dusk" then Sky.DUSK
		else Sky.LOOK
	if applied then
		if appliedLook == name then
			return
		end
		if SkyFadeRules.seconds(fadeWanted, slowWanted, Sky.FADE_SECONDS) ~= nil then
			appliedLook = name
			fadeTo(look)
			return
		end
		Sky.revert()
	end
	applied = true
	appliedLook = name
	set(Lighting, look.lighting, true)
	targets.lighting = Lighting
	targets.atmosphere = useOrMake(Lighting, "Atmosphere", look.atmosphere)
	targets.sky = useOrMake(Lighting, "Sky", look.sky)
	targets.colorCorrection = useOrMake(Lighting, "ColorCorrectionEffect", look.colorCorrection)
	targets.bloom = useOrMake(Lighting, "BloomEffect", look.bloom)
	targets.sunRays = useOrMake(Lighting, "SunRaysEffect", look.sunRays)
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		targets.clouds = useOrMake(terrain, "Clouds", look.clouds)
	end
end

function Sky.revert()
	if not applied then
		return
	end
	applied = false
	stopFade()
	table.clear(targets)
	for i = #saved, 1, -1 do
		local entry = saved[i]
		set(entry.target, entry.values, false)
	end
	table.clear(saved)
	for _, instance in made do
		instance:Destroy()
	end
	table.clear(made)
end

-- Camera mode's lock wins; then night while asked for; else the day look while skyDraft is on; else nothing.
local function reconcile()
	local lock = lockWanted
	local night = if lock ~= nil then lock == "night" else nightWanted
	if lock == "dusk" then
		Sky.apply("dusk")
	elseif night then
		Sky.apply("night")
	elseif dayWanted or lock == "day" then
		Sky.apply(if softWanted then "soft" else "day")
	else
		Sky.revert()
	end
end

function Sky.setNight(on: boolean)
	if nightWanted == on then
		return
	end
	nightWanted = on
	reconcile()
end

function Sky.setSoft(on: boolean)
	if softWanted == on then
		return
	end
	softWanted = on
	reconcile()
end

function Sky.setLock(name: string?)
	local want = if name == "day" or name == "dusk" or name == "night" then name else nil
	if lockWanted == want then
		return
	end
	lockWanted = want
	reconcile()
end

function Sky.setFade(on: boolean)
	fadeWanted = on
end

function Sky.setSlow(on: boolean)
	slowWanted = on
end

function Sky.setStill(on: boolean)
	stillWanted = on
end

function Sky.watch(flagAttribute: string)
	local function check()
		dayWanted = ReplicatedStorage:GetAttribute(flagAttribute) == true
		reconcile()
	end
	ReplicatedStorage:GetAttributeChangedSignal(flagAttribute):Connect(check)
	check()
end

return Sky
