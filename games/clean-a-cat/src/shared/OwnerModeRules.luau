--!strict
-- OwnerModeRules: owner mode and owner spectate (switches ownerMode and ownerSpectate, issues 3385 and 3386).
-- Two tools for the game's owner only, found on the server (OwnerModeService); nothing here trusts the client and no
-- user id is listed, since this repo is public. Pure, so tests/specs/OwnerModeRules.spec.luau covers it.
--   Owner mode ON: every pass but Lou counts for the session (never saved) and Finish now costs nothing.
--   Owner mode OFF: the owner plays as a normal player: no passes, no owner test grants, no free Finish now.
--   Spectate: the camera follows a chosen player while the owner's avatar is hidden from everyone.
local OwnerModeRules = {}

OwnerModeRules.MODE_FLAG = "ownerMode"
OwnerModeRules.SPECTATE_FLAG = "ownerSpectate"
OwnerModeRules.OWNER_ATTRIBUTE = "OwnerAccount" -- Player attribute, true for the owner only: shows the rows (labels only)
OwnerModeRules.MODE_ATTRIBUTE = "OwnerModeOn" -- Player attribute on the owner: true while owner mode is on
OwnerModeRules.MODE_REMOTE = "RequestOwnerMode"
OwnerModeRules.SPECTATE_REMOTE = "RequestSpectate"
OwnerModeRules.NO_PASS = "Lou" -- hired into the save when his pass counts, so owner mode never grants him
OwnerModeRules.OFF_ID = "off" -- the Spectate dropdown's Off option

-- The words the Owner mode dropdown shows.
OwnerModeRules.MODE_OPTIONS = table.freeze({
	{ id = "on", text = "On" },
	{ id = "off", text = "Off" },
})

-- A mode sent by the client: "on" or "off", anything else is nil.
function OwnerModeRules.parseMode(raw: unknown): boolean?
	if raw == "on" then
		return true
	elseif raw == "off" then
		return false
	end
	return nil
end

-- A user id sent by the client: a whole number above 0, else nil. nil also means "stop spectating".
function OwnerModeRules.parseTarget(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 1 or raw > 2 ^ 52 or raw % 1 ~= 0 then
		return nil
	end
	return raw
end

-- Whether owner mode grants `key` while it is on.
function OwnerModeRules.grants(key: string): boolean
	return key ~= OwnerModeRules.NO_PASS
end

-- The saved value: owner mode is on unless the owner turned it off.
function OwnerModeRules.stored(raw: unknown): boolean
	return not (type(raw) == "table" and (raw :: any).on == false)
end

-- The id of the next (step 1) or previous (step -1) of `ids` after `current`, wrapping; nil with no ids.
function OwnerModeRules.step(ids: { number }, current: number?, step: number): number?
	local count = #ids
	if count == 0 then
		return nil
	end
	local at = if current then table.find(ids, current) else nil
	if at == nil then
		return if step >= 0 then ids[1] else ids[count]
	end
	return ids[(at - 1 + step) % count + 1]
end

return table.freeze(OwnerModeRules)
