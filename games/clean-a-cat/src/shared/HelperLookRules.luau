--!strict
-- HelperLookRules: how a hired helper looks (issue 1747, Derek 2026-12-04: "for helpers have presets and let people
-- choose what they want their helpers to look like/customize"), behind the switch helperLooks, off by default.
--
-- A look is one of Model-Agent's staff models (Assets.CleanACat_NPC_Staff_<Look>, PR 2036): any look can stand in for
-- any hired helper. A smock is one of four colours; every staff model carries a `Smock` attribute (Color3), and the
-- parts of that colour are recoloured. Both are saved on the hired worker (SaveSchema Worker.look and .smock); nil
-- is the helper's own look and the mint smock, so old saves change nothing. The server keeps only names on these
-- lists, and only for a hired helper (SetHelperLook). Picked from pictures, never words. Pure, so
-- tests/specs/HelperLookRules.spec.luau covers it.
local HelperLookRules = {}

HelperLookRules.FLAG = "helperLooks"
HelperLookRules.REMOTE = "SetHelperLook"
HelperLookRules.WINDOW = "HelperLook"
HelperLookRules.PREFIX = "CleanACat_NPC_Staff_"
HelperLookRules.LOOK_ATTRIBUTE = "HelperLook_" -- Player attribute per hired worker id: the look shown now
HelperLookRules.SMOCK_ATTRIBUTE = "HelperSmock_" -- Player attribute per hired worker id: the smock colour shown now
HelperLookRules.SMOCK_ATTRIBUTE_ON_MODEL = "Smock" -- the staff model's own smock colour (Color3), Model-Agent's

-- The looks in the order the card shows them: the three helpers' own first, then Model-Agent's six more.
HelperLookRules.LOOKS =
	table.freeze({ "Jo", "Sam", "Lou", "Ash", "Robin", "Noor", "Wren", "Max", "Remy" })

-- The smock colours, in the card's order; the first is every model's own. No lilac or gold: those mean a special
-- customer (#479). The colours are the style guide's (Model-Agent's spa_staff.SMOCKS).
HelperLookRules.SMOCKS = table.freeze({ "Mint", "Sky", "Butter", "Sage" })
HelperLookRules.DEFAULT_SMOCK = "Mint"
local SMOCK_HEX: { [string]: string } = {
	Mint = "A8E6CF", -- spa_mint
	Sky = "8FD3FE", -- spa_sky
	Butter = "F6DFA0", -- pastel_butter
	Sage = "A4C08F", -- fur_fern
}

local CLOSE = 0.03 -- per channel: an exported colour may be rounded

-- A look name from the client, or nil when it is not on the list.
function HelperLookRules.cleanLook(raw: unknown): string?
	return if type(raw) == "string" and table.find(HelperLookRules.LOOKS, raw) then raw else nil
end

-- A smock name from the client, or nil when it is not on the list.
function HelperLookRules.cleanSmock(raw: unknown): string?
	return if type(raw) == "string" and SMOCK_HEX[raw] ~= nil then raw else nil
end

-- The look worker `id` shows: their saved look with the switch on, else their own.
function HelperLookRules.lookOf(worker: any, id: string, on: boolean): string
	local saved = if on and worker then HelperLookRules.cleanLook(worker.look) else nil
	return saved or id
end

-- The smock colour name worker shows: their saved one with the switch on, else the default.
function HelperLookRules.smockOf(worker: any, on: boolean): string
	local saved = if on and worker then HelperLookRules.cleanSmock(worker.smock) else nil
	return saved or HelperLookRules.DEFAULT_SMOCK
end

-- What is saved for a pick: nil for the helper's own look and for the default smock, so a save only holds a change.
function HelperLookRules.toSave(id: string, look: string, smock: string): (string?, string?)
	return if look == id then nil else look,
		if smock == HelperLookRules.DEFAULT_SMOCK then nil else smock
end

function HelperLookRules.assetOf(look: string): string
	return HelperLookRules.PREFIX .. look
end

function HelperLookRules.color(smock: string): Color3
	return Color3.fromHex(SMOCK_HEX[smock] or SMOCK_HEX[HelperLookRules.DEFAULT_SMOCK])
end

-- True when two colours are the same within an export's rounding.
function HelperLookRules.same(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) <= CLOSE
		and math.abs(a.G - b.G) <= CLOSE
		and math.abs(a.B - b.B) <= CLOSE
end

-- The Icons name of a smock colour's picture (a helper in that smock), drawn on the colour's dot.
function HelperLookRules.smockPicture(smock: string): string
	return `StaffSmock{smock}`
end

-- The Icons name of a look's picture (the Helpers window's own: StaffJo, StaffSam, StaffLou, ...).
function HelperLookRules.picture(look: string): string
	return `Staff{look}`
end

-- (issue 2329, Derek 2026-12-08: "it should change the look of the icon / image also") Every picture of a hired
-- helper (the Helpers row, the Pets row, the look card's faces) follows the look and smock the server sent back.
-- How one is drawn, from what this device has:
--   "portrait"  the look's picture (picture(look)): with the default smock, which the pictures show, or when the
--               look's model is not in Assets; then the round behind it takes the smock colour (disc)
--   "model"     the look's model in that smock in a ViewportFrame, so the apron colour shows on the helper
--   "none"      no picture and no model: the plain helper picture
export type Face = "portrait" | "model" | "none"
function HelperLookRules.face(
	smock: string,
	hasPicture: boolean,
	hasModel: boolean,
	modelAlways: boolean?
): Face
	local face: Face = if hasModel
			and (modelAlways == true or smock ~= HelperLookRules.DEFAULT_SMOCK or not hasPicture)
		then "model"
		elseif hasPicture then "portrait"
		else "none"
	return face
end

-- The colour the round behind a portrait takes: the smock's when it is not the default and no model shows it, else
-- nil (the window's own fill).
-- True when draw() should fetch a model for this smock: the default smock too with helperModelFaces (issue 3366).
function HelperLookRules.wantsModel(
	smock: string,
	hasPicture: boolean,
	modelAlways: boolean
): boolean
	return modelAlways or smock ~= HelperLookRules.DEFAULT_SMOCK or not hasPicture
end

function HelperLookRules.disc(smock: string, face: Face): Color3?
	if face ~= "model" and smock ~= HelperLookRules.DEFAULT_SMOCK then
		return HelperLookRules.color(smock)
	end
	return nil
end

-- The look and smock helper `id` shows, from what the server sent (`looks`: id to { look, smock }, empty with the
-- switch off): its saved ones, else its own look and the default smock.
export type Shown = { look: string, smock: string }
function HelperLookRules.shownOf(looks: { [string]: Shown }?, id: string): Shown
	local got = if looks then looks[id] else nil
	return {
		look = if got then HelperLookRules.cleanLook(got.look) or id else id,
		smock = if got
			then HelperLookRules.cleanSmock(got.smock) or HelperLookRules.DEFAULT_SMOCK
			else HelperLookRules.DEFAULT_SMOCK,
	}
end

return table.freeze(HelperLookRules)
