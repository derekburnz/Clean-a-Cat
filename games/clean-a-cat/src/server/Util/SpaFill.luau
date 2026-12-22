--!strict
-- SpaFill (switch wallFill, issue 3665): finds the wall piece that closes the old VIP doorway in a plot, so the wall
-- paint (SpaPlain) and a worn look's inside dress (SpaInside) treat it as part of the back wall. StationService draws
-- it as SolidWallRules.FILL in the plot's Stations folder, a new copy each time the folder is drawn again.
-- Since issue 3962 the doorway is wall in the plot models and StationService draws no such piece, so `of` always
-- answers nil; this file goes with issue 3970.
-- Server only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SolidWallRules = require(Shared:WaitForChild("SolidWallRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local SpaFill = {}

export type Fill = {
	model: Model,
	body: BasePart, -- the wall itself, as thick as the plot's walls
	faces: { BasePart }, -- the rest but its picture: wainscot, cap rail, baseboard and grooves, its hotel side
}

-- The fill in `plot` while the switch is on, or nil.
function SpaFill.of(plot: Model): Fill?
	if not LiveFlags.isOn(SolidWallRules.FILL_FLAG) then
		return nil
	end
	local stations = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	local model = if stations then stations:FindFirstChild(SolidWallRules.FILL) else nil
	if model == nil or not model:IsA("Model") then
		return nil
	end
	local body: BasePart? = nil
	local most = -1
	local parts: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local part = child :: BasePart
			table.insert(parts, part)
			local size = part.Size
			if size.X * size.Y * size.Z > most then
				most = size.X * size.Y * size.Z
				body = part
			end
		end
		-- its picture is a child Model (`<name>_Decor`): it keeps its colours
	end
	if body == nil then
		return nil
	end
	local faces: { BasePart } = {}
	for _, part in parts do
		if part ~= body then
			table.insert(faces, part)
		end
	end
	return { model = model :: Model, body = body :: BasePart, faces = faces }
end

return SpaFill
