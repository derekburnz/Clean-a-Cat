--!strict
-- WashWatchRules: what a watched player's device tells the owner about the wash on its screen (switch
-- ownerSpectateWash, issue 4754). Most of a wash lives only on the washer's own device, so while the owner spectates
-- a player the server tells that player's device (WATCHED_REMOTE), the device sends a Wash a few times a second
-- (REPORT_REMOTE), and the server checks it, builds it anew and hands it to the owner alone (WASH_REMOTE).
-- Pure, so tests/specs/WashWatchRules.spec.luau covers it.
--   pack(wash) -> { any }            the wash as the list that is sent: no field names, so it stays small
--   read(raw, tub?) -> Wash?         that list checked value by value, or nil when anything in it is not as it should
--                                    be; with `tub` every place must be within REACH of it
--   same(a, b) -> boolean            two packed washes that show the same picture
--   due(since, changed) -> boolean   does the device send now, `since` seconds after its last one
--   aim(direction) / toward(aim)     the pointer as a slope from the middle of the camera's view and back: the same
--                                    spot of the cat on every screen, whatever its shape and size
--   follow(dt, ease?) -> number      the share of the way to the newest wash the owner's screen eases in a frame
--   shows(piece, stage, plan) -> boolean   are the cat's mud, tangles or long claws still on at this step
-- What is on the cat (switch ownerSpectateDirt, issue 4755: `looks`, `foam`, `bow`) is WashLookRules'.
local Guard = require(script.Parent:WaitForChild("Guard"))
local WashLookRules = require(script.Parent:WaitForChild("WashLookRules"))

local WashWatchRules = {}

WashWatchRules.FLAG = "ownerSpectateWash"
WashWatchRules.WATCHED_REMOTE = "WashWatched"
WashWatchRules.REPORT_REMOTE = "ReportWash"
WashWatchRules.WASH_REMOTE = "SpectateWash"
WashWatchRules.EVERY = 0.1 -- seconds between two washes sent while the picture changes
WashWatchRules.STILL = 0.5 -- and while it does not
WashWatchRules.PER_SECOND = 12 -- the server's limit, a little over what is sent, and the most at once
WashWatchRules.BURST = 15
WashWatchRules.LOST = 1.5 -- seconds without a wash after which the owner's screen leaves it
WashWatchRules.REACH = 150 -- studs from the washer's own tub: the camera glides in from the spa, never further
WashWatchRules.MOST_AIM = 8 -- the furthest slope a pointer on a real screen can have, and more
WashWatchRules.MOST_PLAN = 160 -- letters
WashWatchRules.EASE = 16 -- a second: how fast the owner's screen catches up; a tenth of a second behind at most
WashWatchRules.AIM_EASE = 28 -- the hand's own: a scrub goes back and forth twice a second, and eased slower it looks short
WashWatchRules.JUMP = 8 -- studs: a camera that moved further than this between two washes was cut, not eased

-- The steps as the HUD names them (ScrubController.stage).
WashWatchRules.STAGES = table.freeze({
	"dirty",
	"clean",
	"bath",
	"claws",
	"fluffed",
	"perfume",
	"styled",
	"done",
})

export type Wash = {
	id: number, -- counts the device's cats, so a new one is told from the last
	cat: string, -- his model in ReplicatedStorage.Assets
	dirt: number, -- his dirt level, 0 for a cat with none
	at: Vector3, -- where he sits and the way he looks: he turns through the wash
	look: Vector3,
	scale: number, -- his size there: the tub and the stations seat him at their own
	spot: Vector3, -- the tub, or the later step's station he sits at, and the way it faces
	facing: Vector3,
	eye: Vector3, -- the camera's place and the way it looks
	view: Vector3,
	stage: string, -- the step, as the HUD names it
	plan: { string }, -- his later steps, as the HUD names them
	bar: string?, -- the bar's step and how full it is; nil while no bar shows
	fill: number,
	tool: string?, -- the step's tool model, while the player has it in the hand
	aim: Vector2?, -- where the pointer is (WashWatchRules.aim); nil while there is none
	down: boolean, -- and whether it is pressed
	beat: Vector3?, -- the perfume's next circle on him (Spa/PerfumeBeat), nil while none waits
	beatIn: number, -- and the seconds to its moment, below 0 after it
	left: boolean, -- the dryer or the perfume is held on the screen's left of the cat, not its right (ToolSideRules)
	-- (ownerSpectateDirt) nil, all of them, with that switch off
	looks: WashLookRules.Look?, -- the mud, tangles, claws, wet coat and water as they are now
	foam: WashLookRules.Foam?, -- the foam that came, grew or went since the last wash; nil when none did
	bow: string?, -- the bow on his head, or the one in the player's hand ("BowPinkGolden")
	bowAt: Vector3?, -- where the hand holds it; nil while it is on his head
}

local FIELDS = 24
local FOAM = 22 -- the foam's place in the list

function WashWatchRules.pack(wash: Wash): { any }
	return {
		wash.id,
		wash.cat,
		wash.dirt,
		wash.at,
		wash.look,
		wash.spot,
		wash.facing,
		wash.eye,
		wash.view,
		wash.stage,
		table.concat(wash.plan, ","),
		wash.bar or "",
		math.floor(math.clamp(wash.fill, 0, 1) * 1000 + 0.5) / 1000,
		wash.tool or "",
		wash.aim or false,
		wash.down,
		wash.beat or false,
		math.floor(wash.beatIn * 1000 + 0.5) / 1000,
		wash.scale,
		wash.left,
		if wash.looks then WashLookRules.packLook(wash.looks) else false,
		if wash.foam then WashLookRules.packFoam(wash.foam) else false,
		wash.bow or "",
		wash.bowAt or false,
	}
end

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function point(raw: unknown, tub: Vector3?): Vector3?
	if typeof(raw) ~= "Vector3" then
		return nil
	end
	local at = raw :: Vector3
	if not (finite(at.X) and finite(at.Y) and finite(at.Z)) then
		return nil
	end
	return if tub ~= nil and (at - tub).Magnitude > WashWatchRules.REACH then nil else at
end

-- A way to look: about one stud long, and never straight up or down, which no upright frame can be built from.
local function way(raw: unknown): Vector3?
	local at = point(raw)
	if at == nil or math.abs(at.Magnitude - 1) > 0.05 then
		return nil
	end
	return if Vector3.new(at.X, 0, at.Z).Magnitude < 1e-3 then nil else at.Unit
end

local function planOf(raw: unknown): { string }?
	if type(raw) ~= "string" or #raw > WashWatchRules.MOST_PLAN then
		return nil
	end
	local plan: { string } = {}
	local steps: { string } = if raw == "" then {} else string.split(raw, ",")
	for _, step in steps do
		local id = Guard.id(step)
		if id == nil then
			return nil
		end
		table.insert(plan, id)
	end
	return plan
end

function WashWatchRules.read(raw: unknown, tub: Vector3?): Wash?
	if type(raw) ~= "table" then
		return nil
	end
	local list = (raw :: any) :: { unknown }
	if #list ~= FIELDS then
		return nil
	end
	local id = Guard.int(list[1], 0, 1e6)
	local cat = Guard.id(list[2])
	local dirt = Guard.int(list[3], 0, 10)
	local at, look = point(list[4], tub), way(list[5])
	local spot, facing = point(list[6], tub), way(list[7])
	local eye, view = point(list[8], tub), way(list[9])
	local stage = Guard.oneOf(list[10], WashWatchRules.STAGES)
	local plan = planOf(list[11])
	local fill = Guard.number(list[13], 0, 1)
	local down = Guard.bool(list[16])
	local beat = if list[17] == false then nil else point(list[17], tub)
	local beatIn = Guard.number(list[18], -10, 10)
	local scale = Guard.number(list[19], 0.2, 5)
	local left = Guard.bool(list[20])
	if
		id == nil
		or cat == nil
		or string.match(cat, "^CleanACat_Cat_%w+_Dirty_Sit$") == nil
		or dirt == nil
		or at == nil
		or look == nil
		or spot == nil
		or facing == nil
		or eye == nil
		or view == nil
		or stage == nil
		or plan == nil
		or fill == nil
		or down == nil
		or beatIn == nil
		or scale == nil
		or left == nil
		or (beat == nil and list[17] ~= false)
	then
		return nil
	end
	local bar: string? = nil
	if list[12] ~= "" then
		bar = Guard.id(list[12])
		if bar == nil then
			return nil
		end
	end
	local tool: string? = nil
	if list[14] ~= "" then
		tool = Guard.id(list[14])
		if tool == nil or string.match(tool, "^CleanACat_Tool_%w+$") == nil then
			return nil
		end
	end
	local aim: Vector2? = nil
	if list[15] ~= false then
		if typeof(list[15]) ~= "Vector2" then
			return nil
		end
		aim = list[15] :: any
		local most = WashWatchRules.MOST_AIM
		local slope = aim :: Vector2
		if
			Guard.number(slope.X, -most, most) == nil
			or Guard.number(slope.Y, -most, most) == nil
		then
			return nil
		end
	end
	local looks = WashLookRules.readLook(list[21])
	local foam = WashLookRules.readFoam(list[FOAM])
	local bow: string? = nil
	if list[23] ~= "" then
		bow = Guard.id(list[23])
		if bow == nil or string.match(bow, "^Bow%w+$") == nil then
			return nil
		end
	end
	local bowAt = if list[24] == false then nil else point(list[24], tub)
	if
		(looks == nil and list[21] ~= false)
		or (foam == nil and list[FOAM] ~= false)
		or (bowAt == nil and list[24] ~= false)
	then
		return nil
	end
	return {
		id = id,
		cat = cat,
		dirt = dirt,
		at = at,
		look = look,
		spot = spot,
		facing = facing,
		eye = eye,
		view = view,
		stage = stage,
		plan = plan,
		bar = bar,
		fill = fill,
		tool = tool,
		aim = aim,
		down = down,
		beat = beat,
		beatIn = beatIn,
		scale = scale,
		left = left,
		looks = looks,
		foam = foam,
		bow = bow,
		bowAt = bowAt,
	}
end

function WashWatchRules.same(a: { any }?, b: { any }): boolean
	if a == nil or b[FOAM] ~= false then
		return false -- foam is only ever sent when it changed
	end
	for index = 1, FIELDS do
		if index == FOAM then
			continue
		end
		local x, y = a[index], b[index]
		if typeof(x) == "Vector3" and typeof(y) == "Vector3" then
			if (x - y).Magnitude > 0.002 then
				return false
			end
		elseif type(x) == "buffer" and type(y) == "buffer" then
			if buffer.tostring(x) ~= buffer.tostring(y) then
				return false
			end
		elseif x ~= y then
			return false
		end
	end
	return true
end

function WashWatchRules.due(since: number, changed: boolean): boolean
	-- a frame early rather than a frame late: at 60 frames a second a tenth of a second is never hit exactly
	return since >= (if changed then WashWatchRules.EVERY else WashWatchRules.STILL) - 0.005
end

-- `direction` is the pointer's ray in the camera's own space (-Z ahead).
function WashWatchRules.aim(direction: Vector3): Vector2?
	if direction.Z > -1e-3 then
		return nil
	end
	local most = WashWatchRules.MOST_AIM
	return Vector2.new(
		math.clamp(direction.X / -direction.Z, -most, most),
		math.clamp(direction.Y / -direction.Z, -most, most)
	)
end

function WashWatchRules.toward(aim: Vector2): Vector3
	return Vector3.new(aim.X, aim.Y, -1).Unit
end

function WashWatchRules.follow(dt: number, ease: number?): number
	return 1 - math.exp(-(ease or WashWatchRules.EASE) * math.max(dt, 0))
end

-- For a wash with no `looks` (ownerSpectateDirt off): the mud is on for the scrub, the tangles until he is brushed, and the
-- long claws until they are cut.
function WashWatchRules.shows(
	piece: string, -- "Mud", "Tangle" or "Claw"
	stage: string,
	plan: { string }
): boolean
	if piece == "Mud" then
		return stage == "dirty"
	elseif piece == "Claw" then
		return table.find(plan, "claws") ~= nil
			and (stage == "dirty" or stage == "bath" or stage == "claws")
	end
	return stage == "dirty" or stage == "clean" or stage == "bath" or stage == "claws"
end

return table.freeze(WashWatchRules)
