--!nocheck
-- Example: a UI gate scene file to copy (issue 2246). One file per window or feature, named after it; uigate.mjs
-- loads every file here in name order after uigate-scenes.luau. `h` holds that file's helpers: h.UI (inside a scene),
-- h.flag(name, on), h.hud(on), h.UIShim, h.indexEntries(), h.recap(full), h.allButtons(priced) and the rest listed
-- in Scenes.helpers. Give each scene a name no other scene has. Add `close` only to put back state that
-- Scenes.close in uigate-scenes.luau does not (a new setter of yours, a player attribute). Switches need no close:
-- uigate.mjs puts every switch back as it was after a file's last scene (issue 2855); the scenes inside one file
-- share them, in order. A close runs after every scene of the gate, not only this file's, so keep it
-- short: a wait in it (h.UIShim.advance) costs its time over 1,200 times a size (issue 4337).
local h = ...

return {
	scenes = {
		{
			"ExampleFileSettings",
			function()
				h.hud(true)
				h.flag("settingsCard", true)
				h.UI.open("Settings")
			end,
		},
	},
	-- close = function()
	-- 	h.UI.setSomething(nil)
	-- end,
}
