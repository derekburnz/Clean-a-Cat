--!strict
-- SceneSkips: the scene_skip event (switch sceneSkip, issue 1398; Growth's plan). Each scene the player can skip
-- reports one skip with the seconds watched, so the scenes most players skip can be shortened or cut (Cat Cafe saw
-- 66 to 79% skip camera scenes). The client fires `skipped` where its Skip is pressed; SplitController sends it
-- to the server (ReportSkip), and SplitService checks it (clean) and logs it. Add a scene: name it in SCENES and
-- fire `skipped` from its Skip.

local Signal = require(script.Parent:WaitForChild("Signal"))

local SceneSkips = {}

SceneSkips.FLAG = "sceneSkip"
SceneSkips.EVENT = "scene_skip"
SceneSkips.SCENES = table.freeze({
	"crate_roll", -- the pet roll before a crate opens (UI/PetRoll; the first one cannot be skipped)
})
SceneSkips.MAX_SECONDS = 600
SceneSkips.MAX_STEP = 50

-- (client) (scene, seconds watched, step index in the scene, 0 when it has none)
SceneSkips.skipped = Signal.new() :: Signal.Signal<string, number, number>

-- A report as the server logs it: a known scene, whole seconds in [0, MAX_SECONDS] and a whole step in
-- [0, MAX_STEP]; nil for anything else.
function SceneSkips.clean(
	scene: unknown,
	seconds: unknown,
	step: unknown
): (string?, number, number)
	if type(scene) ~= "string" or not table.find(SceneSkips.SCENES, scene) then
		return nil, 0, 0
	end
	if
		type(seconds) ~= "number"
		or seconds ~= seconds
		or type(step) ~= "number"
		or step ~= step
	then
		return nil, 0, 0
	end
	return scene,
		math.clamp(math.floor(seconds), 0, SceneSkips.MAX_SECONDS),
		math.clamp(math.floor(step), 0, SceneSkips.MAX_STEP)
end

return SceneSkips
