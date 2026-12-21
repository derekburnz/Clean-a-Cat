--!strict
-- CounterLook (switch counterLooks, issue 3769): paints the whole counter of a plot in a worn counter look's colours
-- (CounterLookRules) and gives every piece its own colour back when the look comes off. PassWearService calls dress
-- each time the plot's theme is drawn (a new build or a place brought back is painted then) and undress when the theme
-- goes. The look's own model (the gingerbread fronts) stands in the theme as before.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local CounterLookRules = require(Shared:WaitForChild("CounterLookRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local CounterLook = {}

-- per theme model: the counter parts it painted, with their own colours
local painted: { [Model]: { [BasePart]: Color3 } } = {}

local function paintIn(root: Instance, look: CounterLookRules.Look, list: { [BasePart]: Color3 })
	local parts: { Instance } = root:GetDescendants()
	if root:IsA("BasePart") then
		table.insert(parts, root)
	end
	for _, item in parts do
		if not item:IsA("BasePart") then
			continue
		end
		local part = item :: BasePart
		if part.Transparency >= 1 or CounterLookRules.skipped(part.Name) then
			continue
		end
		local skip = false
		local up = part.Parent
		while up and up ~= root.Parent do
			if CounterLookRules.skipped(up.Name) then
				skip = true
				break
			end
			up = up.Parent
		end
		if skip then
			continue
		end
		local own = list[part] or part.Color
		local color = CounterLookRules.colorFor(look, own, part.Material)
		if color then
			list[part] = own
			part.Color = color
		end
	end
end

-- Gives `theme`'s painted counter pieces their own colours back.
function CounterLook.undress(theme: Model)
	local list = painted[theme]
	painted[theme] = nil
	if list then
		for part, color in list do
			part.Color = color
		end
	end
end

-- Paints `plot`'s counter for the worn look `item` (standing as `theme`), or gives it its colours back for a look that
-- is not a counter look or with the switch off.
function CounterLook.dress(plot: Model, theme: Model, item: string?)
	local look = if LiveFlags.isOn(CounterLookRules.FLAG) then CounterLookRules.look(item) else nil
	if look == nil then
		CounterLook.undress(theme)
		return
	end
	local list: { [BasePart]: Color3 } = painted[theme] or {}
	painted[theme] = list
	for _, child in plot:GetChildren() do
		if CounterLookRules.isCounter(child.Name, SpaLayout.COUNTER_WALL_ASSET) then
			paintIn(child, look :: CounterLookRules.Look, list)
		elseif child:IsA("Folder") and child.Name == CatalogueRules.FOLDER then
			for _, build in child:GetChildren() do
				if CounterLookRules.isCounter(build.Name, SpaLayout.COUNTER_WALL_ASSET) then
					paintIn(build, look :: CounterLookRules.Look, list)
				end
			end
		end
	end
	-- pieces gone from the game (a build taken down, the plot drawn again) are forgotten
	for part in list do
		if part.Parent == nil then
			list[part] = nil
		end
	end
end

return CounterLook
