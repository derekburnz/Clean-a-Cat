--!strict
-- PackPreviewRules (issue 3899, switch packPreview; Derek 2026-12-22: "2 much blank space in packs maybe show a
-- preview of some images below of what it looks like since we only have 2 packs for now"): the pictures under each
-- looks pack's card in the Shop's Packs tab, and how tall they stand. Every picture is the pack's own pieces drawn
-- from the game's models (assets/clean-a-cat/blender/pack_previews.py): a pet wearing them, then the spa in the
-- pack's look, or for a pack with no spa look the same pet from behind. Pure, so
-- tests/specs/PackPreviewRules.spec.luau covers it; UI/PackPreview draws it.
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))

local PackPreviewRules = {}

PackPreviewRules.FLAG = "packPreview"
PackPreviewRules.LEAST = 60 -- design px: shorter pictures than this say nothing, so none are drawn
PackPreviewRules.TALLEST = 1.15 -- a picture's height, at most this many times its width (they are wide, cut to the tile)
PackPreviewRules.PEEK = 40 -- design px of the next row of packs left in sight under the first row's pictures
PackPreviewRules.WORDS = 90 -- design px: a picture under this tall has no words over its foot, they hid the pet

export type Pic = { icon: string, label: string } -- an Icons name and the few words on it

-- The pictures of pack `key`, left to right; empty for anything that is not a pack.
function PackPreviewRules.picsOf(key: string): { Pic }
	local pack = LooksPackRules.packOf(key)
	if pack == nil then
		return {}
	end
	return {
		{ icon = `PreviewPet_{key}`, label = "On your pets" },
		if #pack.themes > 0
			then { icon = `PreviewSpa_{key}`, label = "In your spa" }
			else { icon = `PreviewBack_{key}`, label = "From behind" },
	}
end

-- How tall the pictures under a row of packs stand, design px: the room the page leaves (`page` high) under what it
-- holds above them (`used`, the row's cards and gaps), less a peek at the next row when there is one, and never
-- taller than a picture `tileW` wide should be. 0 when that is too little to show anything.
function PackPreviewRules.height(page: number, used: number, tileW: number, rows: number): number
	local room = page - used - (if rows > 1 then PackPreviewRules.PEEK else 0)
	local high = math.floor(math.min(room, tileW * PackPreviewRules.TALLEST) + 0.001)
	return if high >= PackPreviewRules.LEAST then high else 0
end

return table.freeze(PackPreviewRules)
