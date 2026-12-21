--!strict
-- PetOutfit: puts a CatPass outfit on a pet (switch passWear, issues 1883 and 1979; PassWearRules). Cosmetic and on
-- the client only. Model-Agent's CleanACat_Outfit_<id> is one model with the Attachment OutfitSlot at its pivot and
-- the attribute Wear ("Head" or "Neck"). It goes into the pet's head joint (the child Model named ..._Head), so
-- Effects/PetGait's rig, which moves every part of a joint together, carries it as the head nods, and the pet's own
-- ScaleTo sizes it with the pet. A Head outfit takes out the pet's own head prop (the Model ..._Prop in the head joint).
--
--   PetOutfit.put(pet, id, kind?) -> Model?   the outfit now on `pet`, or nil when the outfit or the pet's head is
--                                      missing. Call it on a pet as it was cloned: before it is scaled, moved or posed.
--                                      `kind` is a PassWearRules pet kind (outfit, face or back; outfit when nil).
-- (petAccessories, issue 2995) An accessory (Wear "Face", "Back" or "Chest") goes only on the pet's own slot
-- (PassWearRules.accessorySlot); a pet with no such slot wears none. Face and Back pieces are made at cat size and
-- sized by the pet's OutfitScale before they are placed. A Face or Chest piece goes into the head joint, so it nods
-- with the head; a Back piece goes into the pet itself, so it moves with the body, and it takes out the pet's own back
-- prop (..._Prop2) as a Head outfit takes out the head prop. Each kind has its own name in the pet (NAMES).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))

local PetOutfit = {}

PetOutfit.NAME = "Outfit" -- the outfit's name inside the pet
-- (wearSlots, issue 3768) `neck` is the outfit worn round the neck beside a hat: an outfit, named apart
PetOutfit.NAMES = table.freeze({
	outfit = "Outfit",
	face = "OutfitFace",
	back = "OutfitBack",
	neck = "OutfitNeck",
}) :: {
	[string]: string,
}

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

function PetOutfit.put(pet: Model, id: string, kind: string?): Model?
	local wearKind = kind or PassWearRules.OUTFIT
	-- (wearSlots) the neck slot holds outfits
	local name = PassWearRules.asset(
		if wearKind == PassWearRules.NECK then PassWearRules.OUTFIT else wearKind,
		id
	)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets and name then assets:FindFirstChild(name) else nil
	local headJoint = jointOf(pet, "Head")
	local head = if headJoint then mainPart(headJoint) else nil
	local body = mainPart(pet)
	if not (asset and asset:IsA("Model")) or headJoint == nil or head == nil or body == nil then
		return nil
	end
	local outfit = (asset :: Model):Clone() :: Model
	outfit.Name = PetOutfit.NAMES[wearKind] or PetOutfit.NAME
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
	-- (petAccessories) an accessory: its own slot on the pet or nothing
	local slotName, scaled = PassWearRules.accessorySlot(wear)
	if slotName then
		local own = slotIn(pet, slotName :: string)
		if own == nil then
			outfit:Destroy()
			return nil
		end
		if scaled then
			outfit:ScaleTo(PassWearRules.scaleOf(pet:GetAttribute(PassWearRules.SCALE_ATTRIBUTE)))
		end
		local back = wear == PassWearRules.WEAR_BACK
		if back then
			local prop = jointOf(pet, "Prop2")
			if prop then
				prop:Destroy()
			end
		end
		local slot = outfit:FindFirstChild("OutfitSlot", true)
		local at = (own :: Attachment).WorldCFrame
		if slot and slot:IsA("Attachment") then
			outfit:PivotTo(at * (slot :: Attachment).WorldCFrame:ToObjectSpace(outfit:GetPivot()))
		else
			outfit:PivotTo(at)
		end
		outfit.Parent = if back then pet else headJoint
		return outfit
	end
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
