--!strict
-- BowFit: puts one of Model-Agent's bows (ReplicatedStorage.Assets.CleanACat_Bow_<Name>) on a cat's head, on
-- the client only. The bow's BowSlot attachment (in its biggest part) meets the head's BowSlot attachment, the
-- bow is scaled like the cat (its Scale attribute times `scale`, times its BowScale attribute when it has one),
-- and it never catches a ray.
-- Used by the tub (ScrubController) and the display window (WindowController).
--
-- Switch bowAtRest (issue 1605, the QA sweep of 2026-12-03: "once placed, the bow floats beside the head"; cause
-- found by Model-Agent). The head's BowSlot was read on the cat as it stood, in whatever idle pose it was in (head
-- turned, cat lifted or tilted), and the bow was then put in the head Model. Effects/CatMotion sees a new part in a
-- joint, puts the cat's own parts back as built and builds its rig again, so the bow kept that moment's pose as its
-- place for good: beside the head by however far the head had turned. With the switch on the cat is put back as
-- built first (CatMotion.atRest, which needs the switch catRest), so the bow is measured and kept on the slot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local BowFit = {}

BowFit.REST_FLAG = "bowAtRest"

local NAME = "WornBow"

-- The asset name for a bow id from SpaRules.BOWS: "BowPink" -> "CleanACat_Bow_Pink".
function BowFit.assetName(bowId: string): string
	return "CleanACat_Bow_" .. (string.match(bowId, "^Bow(.+)$") or bowId)
end

local function findSlot(root: Instance): Attachment?
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("Attachment") and descendant.Name == "BowSlot" then
			return descendant :: Attachment
		end
	end
	return nil
end

-- The cat's ..._Head Model, which CatMotion turns by its pivot.
local function headModel(cat: Model): Model?
	for _, descendant in cat:GetDescendants() do
		if descendant:IsA("Model") and string.match(descendant.Name, "_Head$") then
			return descendant :: Model
		end
	end
	return nil
end

-- Takes off the bow the cat wears, if any (it sits in the head Model).
local FAN_NAME = "_Fan"

function BowFit.remove(cat: Model)
	local old = cat:FindFirstChild(NAME, true)
	while old do
		old:Destroy()
		old = cat:FindFirstChild(NAME, true)
	end
end

-- (bowAtRest) Runs `fn` with `cat` as built, so a bow measured, copied or put on inside it sits on the head's slot
-- and not on a pose. With the switch off it only runs fn. Spa/BowGuide wraps its outline's whole swap in it.
function BowFit.atRest(cat: Model, fn: () -> ())
	if not LiveFlags.isOn(BowFit.REST_FLAG) then
		fn()
		return
	end
	-- required here: Effects loads after Spa on some paths, and only this call needs it
	local CatMotion =
		require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CatMotion"))
	CatMotion.atRest(cat, fn)
end

local function fit(cat: Model, bowId: string, scale: number): Model?
	BowFit.remove(cat)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(BowFit.assetName(bowId)) else nil
	local head = headModel(cat)
	local target = if head then findSlot(head) else nil
	if not asset or not asset:IsA("Model") or not head or not target then
		return nil
	end
	local bow = (asset :: Model):Clone() :: Model
	local rawScale = cat:GetAttribute("Scale")
	-- a cat with a head piece carries a smaller bow (its BowScale attribute, Model-Agent, issue 845)
	local rawBowScale = cat:GetAttribute("BowScale")
	local bowScale = if type(rawBowScale) == "number" and rawBowScale > 0 then rawBowScale else 1
	bow:ScaleTo((if type(rawScale) == "number" then rawScale else 1) * scale * bowScale)
	local slot = findSlot(bow)
	local holder = if slot then slot.Parent else nil
	if not slot or not holder or not holder:IsA("BasePart") then
		bow:Destroy()
		return nil
	end
	-- Where the slot's part must be so the two slots meet, then the whole bow moved by the same amount.
	local part = holder :: BasePart
	local partGoal = (target :: Attachment).WorldCFrame * slot.CFrame:Inverse()
	bow:PivotTo(partGoal * part.CFrame:ToObjectSpace(bow:GetPivot()))
	for _, descendant in bow:GetDescendants() do
		if descendant:IsA("BasePart") then
			local p = descendant :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	-- A cat with a head piece of its own (Rosette's crown, Stardust's star: the model's HeadPiece attribute) wears the
	-- bow without its tall fan (the Golden bow's child Model whose name ends in _Fan, CleanACat_Bow_<Colour>Golden_Fan),
	-- so the two never push through each other.
	if cat:GetAttribute("HeadPiece") then
		for _, descendant in bow:GetDescendants() do
			if string.sub(descendant.Name, -#FAN_NAME) == FAN_NAME then
				descendant:Destroy()
			end
		end
	end
	bow.Name = NAME
	bow:SetAttribute("BowId", bowId)
	-- In the head Model, so the bow turns with the head when CatMotion moves it.
	bow.Parent = head
	return bow
end

-- Puts bow `bowId` on `cat` (replacing one it wears). Returns the bow model, or nil when the bow asset or a
-- BowSlot is missing.
function BowFit.wear(cat: Model, bowId: string, scale: number): Model?
	local bow: Model? = nil
	BowFit.atRest(cat, function()
		bow = fit(cat, bowId, scale)
	end)
	return bow
end

return BowFit
