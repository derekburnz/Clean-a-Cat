--!strict
-- ShortLookRules: the look of a buy button the player cannot afford yet (switch shortRed, issue 3372; Derek
-- 2026-12-16: "the red when not being able to afford something looks more like a pink then red its not obvious").
-- Issue 825 made those buttons grey, but each window's grey had a little lilac in it, so the warm theme
-- (WarmThemeRules.fill) read it as purple and drew it raspberry pink. With the switch on they are one clear red,
-- a colour the warm theme leaves alone. Pure, so tests/specs/ShortLookRules.spec.luau covers it.
--
--   ShortLookRules.face(isOn, top, bottom)   the face's two colours: the red while the switch is on, else its own
--   ShortLookRules.EVERY_FLAG                (issue 4017) the windows the first pass missed: Spa decor and Supplies
local ShortLookRules = {}

ShortLookRules.FLAG = "shortRed"
-- (issue 4017, Derek 2026-12-22 on the green wallpaper prices: "i dont have enough money swhould show red") The coin
-- wallpapers in Spa decor and the Supplies packs wear the red too.
ShortLookRules.EVERY_FLAG = "shortEvery"

-- The window X's red, a little deeper at the foot: clearly red beside the gold and green buy buttons and on the
-- white and soft pink windows.
ShortLookRules.TOP = Color3.fromHex("FF5A4D")
ShortLookRules.BOTTOM = Color3.fromHex("D92B2B")

function ShortLookRules.face(
	isOn: (flag: string) -> boolean,
	top: Color3,
	bottom: Color3
): (Color3, Color3)
	if isOn(ShortLookRules.FLAG) then
		return ShortLookRules.TOP, ShortLookRules.BOTTOM
	end
	return top, bottom
end

return ShortLookRules
