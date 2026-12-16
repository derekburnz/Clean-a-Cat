--!strict
-- HelperFace: a hired helper's picture in the look and smock colour the server sent back (issue 2329, switch
-- helperLooks; HelperLookRules.face). Every place that draws a helper's face draws it here: the Helpers row, the
-- Pets row and the look card's faces, so a change on the look card shows on all of them at once.
--
--   HelperFace.set(looks)          what the server says each helper shows (HelperLookController, from HelperLook_<id>
--                                  and HelperSmock_<id>); empty with the switch off. Never a guess: the pictures
--                                  change only when the server's values come back
--   HelperFace.setPreview(fn)      fn(look, smock) gives a local copy of a look's model in a smock (none in the gate)
--   HelperFace.shown(id)           the look and smock helper `id` shows
--   HelperFace.draw(look, smock, parent, faded)  draws one face into `parent`; returns the Face kind and the colour
--                                  the round behind it should take (nil: its own)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperLookRules = require(Shared:WaitForChild("HelperLookRules"))

local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local HelperFace = {}

local looks: { [string]: HelperLookRules.Shown } = {}
local preview: ((look: string, smock: string) -> Model?)? = nil
local listeners: { () -> () } = {}

function HelperFace.set(newLooks: { [string]: HelperLookRules.Shown })
	looks = newLooks
	for _, fn in listeners do
		task.spawn(fn)
	end
end

-- fn() after the looks change, so an open window redraws its faces.
function HelperFace.onChange(fn: () -> ())
	table.insert(listeners, fn)
end

function HelperFace.setPreview(fn: (look: string, smock: string) -> Model?)
	preview = fn
end

function HelperFace.shown(id: string): HelperLookRules.Shown
	return HelperLookRules.shownOf(looks, id)
end

-- The look's model in `smock` in a ViewportFrame filling `parent`: head and shoulders, seen from the front.
local function drawModel(model: Model, parent: GuiObject): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(200, 200, 200)
	view.LightColor = Color3.new(1, 1, 1)
	view.Parent = parent
	Kit.corner(view, UDim.new(0.5, 0)) -- stays inside the round picture
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	model:PivotTo(CFrame.new())
	model.Parent = view
	local box, size = model:GetBoundingBox()
	local focus = box.Position + Vector3.new(0, size.Y * 0.3, 0)
	local front = model:GetPivot().LookVector
	camera.CFrame = CFrame.lookAt(focus + front * (size.Y * 1.6), focus)
	return view
end

function HelperFace.draw(
	look: string,
	smock: string,
	parent: GuiObject,
	faded: boolean?
): (HelperLookRules.Face, Color3?)
	for _, child in parent:GetChildren() do
		if child.Name == "View" or child.Name == "Icon" then
			child:Destroy()
		end
	end
	local picture = HelperLookRules.picture(look)
	local hasPicture = Icons.IMAGES[picture] ~= nil
	-- only a hired helper (never faded) shows a smock other than the default, so a faded face never needs a model
	local model: Model? = nil
	local always = LiveFlags.isOn("helperModelFaces") -- issue 3366: every smock shows the model, Mint too
	if not faded and HelperLookRules.wantsModel(smock, hasPicture, always) and preview then
		model = preview(look, smock)
	end
	local face: HelperLookRules.Face = HelperLookRules.face(smock, hasPicture, model ~= nil, always)
	local disc = HelperLookRules.disc(smock, face)
	local drawn: string = face
	if drawn == "model" and model then
		drawModel(model, parent)
	elseif drawn == "portrait" then
		Icons.draw(picture, parent, faded)
	else
		Icons.draw("Helper", parent, faded)
	end
	return face, disc
end

return HelperFace
