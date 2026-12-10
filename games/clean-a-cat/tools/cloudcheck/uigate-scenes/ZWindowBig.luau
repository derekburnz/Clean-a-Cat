--!nocheck
-- ZWindowBig (issue 2711, switch windowBig): Derek on his phone, 2026-12-09: "the menu's feel like you can't see
-- enough on mobile without scrolling". With windowBig on, the menus take the room's whole width on a touch screen (a
-- fifth more on a PC) and a list with rows out of sight grows into the free height. Opened here with the window
-- switches dev has on, at every gated size; the gate's offscreen and cardfit checks fail a card past the screen.
-- Named with a Z so it runs last: its switches stay on into later scenes.
local h = ...

local function on()
	h.hud(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"windowFit",
			"coinBand",
			"windowClear",
			"windowRoom",
			"windowCentre",
		}
	do
		h.flag(name, true)
	end
	h.flag("windowBig", true)
	h.UI.setCoins(5773)
end

local scenes = {}
for _, name in
	{
		"Build",
		"Pets",
		"Shop",
		"Quests",
		"Crate",
		"Helpers",
		"Hotel",
		"Settings",
		"Supplies",
		"CatPass",
		"Checkin",
	}
do
	table.insert(scenes, {
		"WindowBig" .. name,
		function()
			on()
			h.UI.open(name)
		end,
	})
end

return {
	scenes = scenes,
	close = function()
		h.flag("windowBig", false)
	end,
}
