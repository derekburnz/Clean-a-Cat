--!strict
-- WashToolRules: the wash step's tool at the pointer (switch washTool, issue 2106, off by default). Derek's note,
-- 2026-12-08: during a wash each step's tool model follows the mouse or the finger instead of the plain cursor. With
-- the switch on the tool shows wherever the pointer is during a hand step, on the cat (Spa/ToolOnCat lays it on the
-- fur, as switch toolOnCat did) and beside him (it floats at the pointer at his depth, tilted toward him); with a mouse
-- the plain cursor hides while the tool stands in for it, and comes back the moment the tool goes (the wash ends, the
-- player steps out, a tool waits on the table, the mouse is over a button). Pure: no instances, so it has a spec.
--
--   WashToolRules.FLAG
--   WashToolRules.stepTool(stage, step, owns, isOn, has) -> string?  the tool model a wash step shows (nil: none);
--       `step` is LaterStepRules.toolStep's answer ("rinse" while rinsing), owns(id) whether an upgrade is owned and
--       on, isOn(flag) a switch, has(name) whether ReplicatedStorage.Assets holds that model
--   WashToolRules.follows(kind, pressed, isOn) -> boolean  the tool follows a pointer of `kind` ("mouse", "touch"
--       or "pad"): a mouse always with the switch, a finger only while it is down, a gamepad never (its point is the
--       middle of the screen, on the cat, where toolOnCat already shows it)
--   WashToolRules.hidesCursor(kind, showing, isOn) -> boolean  the plain mouse cursor hides
--   WashToolRules.depth(origin, direction, centre, look) -> Vector3?  where the pointer's ray crosses the flat sheet
--       through the cat's middle that faces the camera (nil when it never does)
--   WashToolRules.tilt(at, centre, look) -> Vector3  the "up" the floating tool is laid on: half back at the camera,
--       half away from the cat, so its working face leans toward him and the player still sees its top
--   WashToolRules.dryer(owns, isOn, has) -> string  the blow dryer beside the cat (Spa/HandDryer), by its level
local ClawSnipRules = require(script.Parent:WaitForChild("ClawSnipRules"))
local DryStepRules = require(script.Parent:WaitForChild("DryStepRules"))
local LaterStepRules = require(script.Parent:WaitForChild("LaterStepRules"))
local ShampooOnRules = require(script.Parent:WaitForChild("ShampooOnRules"))
local ToolRules = require(script.Parent:WaitForChild("ToolRules"))

local WashToolRules = {}

WashToolRules.FLAG = "washTool"

local SOAP_FLAG = "foamStep"
local SPLIT_FLAG = "foamSplit"
WashToolRules.SOAP_BAR = "CleanACat_Tool_SoapBar"
WashToolRules.PERFUME = "CleanACat_Tool_Perfume"
WashToolRules.SHOWER = "CleanACat_Tool_Shower"
WashToolRules.LEAN = 0.5 -- of the tilt that points away from the cat; the rest faces the camera

-- (switch toolLevels, issue 2927) each hand tool's model by level, from the style guide's tool levels table (issue
-- 2916). Level 1 is the step's usual model (nil: keep it); a level whose model is not in Assets yet falls back a level.
WashToolRules.LEVEL_MODELS = table.freeze({
	Sponge = table.freeze({
		[2] = "CleanACat_Tool_SpongeBubble",
		[3] = "CleanACat_Tool_SpongeSparkle",
	}),
	Brush = table.freeze({ [2] = "CleanACat_Tool_BrushFluffy", [3] = "CleanACat_Tool_BrushGolden" }),
	Shower = table.freeze({
		[2] = "CleanACat_Tool_ShowerRain",
		[3] = "CleanACat_Tool_ShowerGolden",
	}),
	Clipper = table.freeze({
		[2] = "CleanACat_Tool_ClipperLoop",
		[3] = "CleanACat_Tool_ClipperGolden",
	}),
	Dryer = table.freeze({ -- (switch dryerLevels, issue 4729)
		[2] = "CleanACat_Tool_DryerTurbo",
		[3] = "CleanACat_Tool_DryerGolden",
	}),
}) :: { [string]: { [number]: string } }

-- The `kind` tool's model at the player's level (owns, isOn), or `usual` at level 1, with the switch off, or when no
-- level's model is in the game (`has`).
local function levelled(
	kind: string,
	usual: string,
	owns: (string) -> boolean,
	isOn: (string) -> boolean,
	has: (string) -> boolean
): string
	if not isOn(ToolRules.LEVELS_FLAG) then
		return usual
	end
	local models = WashToolRules.LEVEL_MODELS[kind]
	for level = ToolRules.level(kind, owns, isOn), 2, -1 do
		local name: string? = models[level]
		if name ~= nil and has(name) then
			return name
		end
	end
	return usual
end

function WashToolRules.stepTool(
	stage: string?,
	step: string?,
	owns: (string) -> boolean,
	isOn: (string) -> boolean,
	has: (string) -> boolean,
	shampoo: boolean? -- (shampooOn, issue 5159) Bubble Shampoo is on: its tub, not the soap bar
): string?
	if step == "claws" then
		-- (issue 1732) the small friendly trimmer, once it is in the game
		return levelled("Clipper", ClawSnipRules.clipper(has), owns, isOn, has)
	elseif step == "rinse" then
		return levelled("Shower", WashToolRules.SHOWER, owns, isOn, has) -- (washMeter) spray the foam off
	elseif step == LaterStepRules.PERFUME then
		-- (rareSteps, issue 1928) the perfume bottle; before the model is in the game the step shows no tool
		return if has(WashToolRules.PERFUME) then WashToolRules.PERFUME else nil
	elseif step == "smell" and shampoo and has(ShampooOnRules.TOOL) then
		return ShampooOnRules.TOOL
	elseif step == "smell" then
		-- (foamStep, issue 888; foamSplit, issue 2074) Foam up with the soap bar, once it is in the game
		if (isOn(SOAP_FLAG) or isOn(SPLIT_FLAG)) and has(WashToolRules.SOAP_BAR) then
			return WashToolRules.SOAP_BAR
		end
		return "CleanACat_Tool_SpongeBubble" -- the Bubble Bath ("Swirl the suds")
	elseif stage == "dirty" then
		local usual = if owns("BubbleSoap")
			then "CleanACat_Tool_SpongeBubble"
			else "CleanACat_Tool_Sponge"
		return levelled("Sponge", usual, owns, isOn, has)
	elseif stage == "clean" then
		local usual = if owns("ProBrush")
			then "CleanACat_Tool_BrushFluffy"
			else "CleanACat_Tool_Brush"
		return levelled("Brush", usual, owns, isOn, has)
	end
	return nil
end

function WashToolRules.dryer(
	owns: (string) -> boolean,
	isOn: (string) -> boolean,
	has: (string) -> boolean
): string
	return levelled("Dryer", DryStepRules.TOOL, owns, isOn, has)
end

function WashToolRules.follows(kind: string, pressed: boolean, isOn: (string) -> boolean): boolean
	if not isOn(WashToolRules.FLAG) then
		return false
	end
	if kind == "mouse" then
		return true
	elseif kind == "touch" then
		return pressed
	end
	return false
end

function WashToolRules.hidesCursor(
	kind: string,
	showing: boolean,
	isOn: (string) -> boolean
): boolean
	return showing and kind == "mouse" and isOn(WashToolRules.FLAG)
end

function WashToolRules.depth(
	origin: Vector3,
	direction: Vector3,
	centre: Vector3,
	look: Vector3
): Vector3?
	if direction.Magnitude < 1e-6 or look.Magnitude < 1e-6 then
		return nil
	end
	local dir = direction.Unit
	local facing = look.Unit
	local along = dir:Dot(facing)
	if along < 1e-3 then
		return nil
	end
	local reach = (centre - origin):Dot(facing) / along
	if reach <= 0 then
		return nil
	end
	return origin + dir * reach
end

function WashToolRules.tilt(at: Vector3, centre: Vector3, look: Vector3): Vector3
	local back = if look.Magnitude > 1e-6 then -look.Unit else Vector3.yAxis
	local away = at - centre
	away -= back * away:Dot(back) -- across the screen only
	if away.Magnitude < 1e-3 then
		return back
	end
	local up = back * (1 - WashToolRules.LEAN) + away.Unit * WashToolRules.LEAN
	return up.Unit
end

return table.freeze(WashToolRules)
