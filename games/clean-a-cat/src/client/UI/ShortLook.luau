--!strict
-- ShortLook: the face of a buy button the player cannot afford yet (switch shortRed, issue 3372, ShortLookRules).
--
--   ShortLook.face(top, bottom)   the window's own "can't afford" colours, or the clear red while the switch is on
--   ShortLook.every()             (shortEvery, issue 4017) Spa decor and Supplies show the red too
--   ShortLook.words(label, red)   (shortEvery) white words with an ink edge on the red, plain ink on any other face
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShortLookRules = require(Shared:WaitForChild("ShortLookRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local ShortLook = {}

function ShortLook.face(top: Color3, bottom: Color3): (Color3, Color3)
	return ShortLookRules.face(LiveFlags.isOn, top, bottom)
end

function ShortLook.every(): boolean
	return LiveFlags.isOn(ShortLookRules.EVERY_FLAG)
end

-- Ink words on the red read at under 2 to 1; white ones with an ink edge read as on every other button.
function ShortLook.words(label: TextLabel, red: boolean)
	label.TextColor3 = if red then Kit.WHITE else Kit.INK
	-- An edge of its own, switched off again and kept (issue 4109): a destroyed edge left its letter hole plugs
	-- behind, in the same ink as the words, and the price was a dark blob. TextInk takes the plugs away when an
	-- outline is switched off.
	local edge = label:FindFirstChild("RedEdge")
	if edge and edge:IsA("UIStroke") then
		if edge.Enabled ~= red then
			edge.Enabled = red
		end
	elseif red then
		Kit.stroke(label, 2).Name = "RedEdge"
	end
end

return ShortLook
