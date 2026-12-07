--!strict
-- PetOutfit: puts a CatPass outfit on a pet (switch passWear, issues 1883 and 1979; PassWearRules). Cosmetic and on
-- the client only. Model-Agent's CleanACat_Outfit_<id> is one model with the Attachment OutfitSlot at its pivot and
-- the attribute Wear ("Head" or "Neck"). It goes into the pet's head joint (the child Model named ..._Head), so
-- Effects/PetGait's rig, which moves every part of a joint together, carries it as the head nods, and the pet's own
-- ScaleTo sizes it with the pet. A Head outfit takes out the pet's own head prop (the Model ..._Prop in the head joint).
--
--   PetOutfit.put(pet, id) -> Model?   the outfit now on `pet`, or nil when the outfit or the pet's head is missing.
--                                      Call it on a pet as it was cloned: before it is scaled, moved or posed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))

local PetOutfit = {}

PetOutfit.NAME = "Outfit" -- the outfit's name inside the pet

local function jointOf(pet: Model, key: string): Model?
	for _, child in pet:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, -(#key + 1)) == "_" .. key then
			return child :: Model
		end
	end
	return nil
end

local function mainPart(model: Model): BasePart?
	local primary = model.PrimaryPart
	if primary then
		return primary
	end
	local found = model:FindFirstChildWhichIsA("BasePart")
	return if found then found :: BasePart else nil
end

local function slotIn(pet: Model, name: string): Attachment?
	local found = pet:FindFirstChild(name, true)
	return if found and found:IsA("Attachment") then found :: Attachment else nil
end

function PetOutfit.put(pet: Model, id: string): Model?
	local name = PassWearRules.asset(PassWearRules.OUTFIT, id)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets and name then assets:FindFirstChild(name) else nil
	local headJoint = jointOf(pet, "Head")
	local head = if headJoint then mainPart(headJoint) else nil
	local body = mainPart(pet)
	if not (asset and asset:IsA("Model")) or headJoint == nil or head == nil or body == nil then
		return nil
	end
	local outfit = (asset :: Model):Clone() :: Model
	outfit.Name = PetOutfit.NAME
	for _, piece in outfit:GetDescendants() do
		if piece:IsA("LuaSourceContainer") then
			piece:Destroy()
		elseif piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	local wear = outfit:GetAttribute("Wear")
	local neckWear = wear == PassWearRules.WEAR_NECK
	if not neckWear then
		-- (Model-Agent, 2026-12-07) a Head outfit takes the place of the pet's own head prop, which is tall and
		-- wide: a hat on top of it would float or poke through. The prop on the back (..._Prop2) stays.
		local prop = jointOf(headJoint, "Prop")
		if prop then
			prop:Destroy()
		end
	end
	local pivot = pet:GetPivot()
	-- the pet's own slot where Model-Agent gave it one, else the place measured from its parts
	local own = slotIn(pet, if neckWear then PassWearRules.NECK_SLOT else PassWearRules.HEAD_SLOT)
	local at: CFrame = if own
		then own.WorldCFrame
		else pivot * CFrame.new(
			PassWearRules.place(
				if neckWear then PassWearRules.WEAR_NECK else PassWearRules.WEAR_HEAD,
				pivot:PointToObjectSpace(head.Position),
				head.Size,
				pivot:PointToObjectSpace(body.Position),
				body.Size,
				pivot:PointToObjectSpace(headJoint:GetPivot().Position)
			)
		)
	-- the outfit's OutfitSlot meets that place (it is the model's pivot; read it in case a pivot ever drifts)
	local slot = outfit:FindFirstChild("OutfitSlot", true)
	if slot and slot:IsA("Attachment") then
		local attachment = slot :: Attachment
		outfit:PivotTo(at * attachment.WorldCFrame:ToObjectSpace(outfit:GetPivot()))
	else
		outfit:PivotTo(at)
	end
	outfit.Parent = headJoint
	return outfit
end

return table.freeze(PetOutfit)
