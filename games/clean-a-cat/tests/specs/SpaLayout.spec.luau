--!strict
return function()
	local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)

	describe("SpaLayout builder (humanBuilder, issue 891)", function()
		it(
			"ships the human builder behind a switch that starts off, a little further from the board",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(table.find(LiveFlags.KEYS, SpaLayout.BUILDER_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.BUILDER_FLAG]).to.equal(true)
				expect(SpaLayout.BUILDER_ASSET).to.equal("CleanACat_NPC_Builder")
				expect(SpaLayout.BUILDER_OFFSET.Magnitude >= SpaLayout.KITTEN_OFFSET.Magnitude).to.equal(
					true
				)
			end
		)
	end)

	describe("SpaLayout spaTidy (issue 1756)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.TIDY_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.TIDY_FLAG]).to.equal(true)
		end)

		it("moves only the three helper stands, and only with the switch on", function()
			expect(SpaLayout.tidyShift("SpotWorkerJo", true)).to.equal(Vector3.new(1.5, 0, 0))
			expect(SpaLayout.tidyShift("SpotWorkerSam", true)).to.equal(Vector3.new(0.7, 0, 0))
			expect(SpaLayout.tidyShift("SpotWorkerLou", true)).to.equal(Vector3.new(1.7, 0, 0))
			expect(SpaLayout.tidyShift("SpotWorkerJo", false)).to.equal(Vector3.zero)
			expect(SpaLayout.tidyShift("SpotTub", true)).to.equal(Vector3.zero)
			expect(SpaLayout.tidyShift("SpotStation2", true)).to.equal(Vector3.zero)
		end)

		it(
			"keeps the moved stands 5 studs apart, clear of the hotel door and inside the walls, on both plots",
			function()
				for _, big in { false, true } do
					local function x(name: string): number
						local spot = SpaLayout.plotSpotFor(name, big) :: SpaLayout.Spot
						return spot.position.X + SpaLayout.tidyShift(name, true).X
					end
					local door = (SpaLayout.plotSpotFor("SpotGardenSide", big) :: SpaLayout.Spot).position.X
					local jo, lou, sam = x("SpotWorkerJo"), x("SpotWorkerLou"), x("SpotWorkerSam")
					expect(sam - lou >= 5).to.equal(true)
					expect(lou - jo >= 5).to.equal(true)
					-- further from the door than before, each on its own side
					expect(lou - door >= 8).to.equal(true)
					expect(door - jo >= 6).to.equal(true)
					-- Jo out of the corner: closer to the middle than before
					local was = (SpaLayout.plotSpotFor("SpotWorkerJo", big) :: SpaLayout.Spot).position.X
					expect(jo > was).to.equal(true)
				end
			end
		)

		it("leaves the extra tubs undrawn with the switch on, and nothing else", function()
			for _, id in { "SecondTub", "ThirdTub", "FourthTub" } do
				expect(SpaLayout.tidyHides(id, true)).to.equal(true)
				expect(SpaLayout.tidyHides(id, false)).to.equal(false)
			end
			for _, id in { "BrushTable", "Dryer", "BubbleBath", "Pawdicure", "VipRoom", "Garden" } do
				expect(SpaLayout.tidyHides(id, true)).to.equal(false)
			end
		end)
	end)

	describe("SpaLayout.place", function()
		it("keeps the tub where the placeholder room had it", function()
			local room = SpaLayout.place("SpotTub", false)
			local plot = SpaLayout.place("SpotTub", true)
			expect(room).to.equal(Vector3.new(0, 0, -12))
			expect(plot).to.equal(Vector3.new(0, 0.5, -12))
		end)

		it("moves plot spots by the pivot and keeps their facing", function()
			local position, yaw = SpaLayout.place("SpotSpawn", true)
			expect(position).to.equal(
				SpaLayout.PIVOT_POSITION + SpaLayout.PLOT_SPOTS.SpotSpawn.position
			)
			expect(yaw).to.equal(math.pi)
		end)

		it(
			"uses the plot's spot for one the room never had, and nil for an unknown name",
			function()
				expect(SpaLayout.place("SpotVipDoor", false)).to.equal(
					SpaLayout.PIVOT_POSITION + SpaLayout.PLOT_SPOTS.SpotVipDoor.position
				)
				expect(SpaLayout.place("SpotNowhere", true)).to.equal(nil)
			end
		)

		it("has the spots the game reads in both layouts", function()
			for _, name in { "SpotTub", "SpotSpawn", "SpotBuilder", "SpotBoard", "Tools" } do
				expect(SpaLayout.PLOT_SPOTS[name]).to.be.ok()
				expect(SpaLayout.ROOM_SPOTS[name]).to.be.ok()
			end
		end)
	end)

	describe("SpaLayout.slotPivot", function()
		it("keeps slot 1 where the single plot was and spreads the rest on both sides", function()
			local step = Vector3.new(SpaLayout.PLOT_SPACING, 0, 0)
			expect(SpaLayout.slotPivot(1)).to.equal(SpaLayout.PIVOT_POSITION)
			expect(SpaLayout.slotPivot(2)).to.equal(SpaLayout.PIVOT_POSITION + step)
			expect(SpaLayout.slotPivot(3)).to.equal(SpaLayout.PIVOT_POSITION - step)
			expect(SpaLayout.slotPivot(4)).to.equal(SpaLayout.PIVOT_POSITION + step * 2)
		end)

		it("gives every slot its own pivot", function()
			local seen: { [string]: boolean } = {}
			for slot = 1, SpaLayout.PLOT_COUNT do
				local key = tostring(SpaLayout.slotPivot(slot))
				expect(seen[key]).to.equal(nil)
				seen[key] = true
			end
		end)

		it("moves a plot spot with its slot", function()
			local one = SpaLayout.place("SpotTub", true, 1)
			local two = SpaLayout.place("SpotTub", true, 2)
			expect(two).to.equal((one :: Vector3) + Vector3.new(SpaLayout.PLOT_SPACING, 0, 0))
		end)
	end)

	describe("SpaLayout.PROPS", function()
		it("puts every prop on a plot spot, under its own name", function()
			local seen: { [string]: boolean } = {}
			for _, prop in SpaLayout.PROPS do
				expect(SpaLayout.PLOT_SPOTS[prop.spot]).to.be.ok()
				expect(seen[prop.name]).to.equal(nil)
				seen[prop.name] = true
				expect(string.sub(prop.asset, 1, 15)).to.equal("CleanACat_Prop_")
			end
			for index = 1, 4 do
				expect(seen[`Cushion{index}`]).to.equal(true)
			end
		end)
	end)

	describe("SpaLayout.lineName", function()
		it("names listed spots in a line", function()
			local name, past = SpaLayout.lineName("SpotQueue", 2, true)
			expect(name).to.equal("SpotQueue2")
			expect(past).to.equal(0)
		end)

		it("goes on past the last spot, one step at a time", function()
			local name, past, before = SpaLayout.lineName("SpotQueue", 5, true)
			expect(name).to.equal("SpotQueue3")
			expect(past).to.equal(2)
			expect(before).to.equal("SpotQueue2")
		end)

		it("has a spot for every window cushion in both layouts", function()
			for _, onPlot in { true, false } do
				local name, past = SpaLayout.lineName("SpotWindow", 4, onPlot)
				expect(name).to.equal("SpotWindow4")
				expect(past).to.equal(0)
			end
		end)
	end)

	describe("SpaLayout with the big spa (bigSpa)", function()
		it("is the small spa until PlotService says it placed the big one", function()
			expect(SpaLayout.big()).to.equal(false)
			expect(SpaLayout.spacing()).to.equal(SpaLayout.PLOT_SPACING)
			expect(SpaLayout.spacingFor(true)).to.equal(SpaLayout.BIG_PLOT_SPACING)
			-- (wideStreet, issue 887) much further apart, only on the big street
			expect(SpaLayout.wide()).to.equal(false)
			expect(SpaLayout.spacingFor(true, true)).to.equal(SpaLayout.WIDE_PLOT_SPACING)
			expect(SpaLayout.spacingFor(false, true)).to.equal(SpaLayout.PLOT_SPACING)
			expect(SpaLayout.WIDE_PLOT_SPACING >= SpaLayout.BIG_PLOT_SPACING * 1.4).to.equal(true)
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.WIDE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.WIDE_FLAG]).to.equal(true)
			expect(SpaLayout.plotSpot("SpotBoard")).to.equal(SpaLayout.PLOT_SPOTS.SpotBoard)
			expect(SpaLayout.plotSpot("SpotCounter1")).to.equal(nil)
		end)

		it("moves only the big plot's own spots and keeps the rest", function()
			expect(SpaLayout.plotSpotFor("SpotBoard", true)).to.equal(SpaLayout.BIG_SPOTS.SpotBoard)
			expect(SpaLayout.plotSpotFor("SpotSpawn", true)).to.equal(
				SpaLayout.PLOT_SPOTS.SpotSpawn
			)
			-- issue 1527: the big spa's first three tubs and the Tools board stand 3 studs further from the counter
			-- than the small spa's, each at the same X and turn
			for _, name in { "SpotTub", "SpotStation2", "SpotStation3" } do
				local big = SpaLayout.plotSpotFor(name, true) :: SpaLayout.Spot
				local small = SpaLayout.PLOT_SPOTS[name]
				expect(big).to.equal(SpaLayout.BIG_SPOTS[name])
				expect(big.position.X).to.equal(small.position.X)
				expect(big.position.Z).to.equal(small.position.Z + 3)
				expect(big.yaw).to.equal(small.yaw)
				expect(SpaLayout.plotSpotFor(name, false)).to.equal(small)
			end
			expect(SpaLayout.BIG_SPOTS.Tools.position.Z).to.equal(
				SpaLayout.BIG_SPOTS.SpotStation2.position.Z
			)
			expect(SpaLayout.plotSpotFor("SpotBench4", true)).to.equal(nil)
			expect(SpaLayout.plotSpotFor("SpotBench4", false)).to.be.ok()
			expect(SpaLayout.plotSpotFor("SpotCounter1", true)).to.be.ok()
		end)

		it("has six counter places 3.2 apart, each cat in front of its customer", function()
			for index = 1, 6 do
				local stand = SpaLayout.BIG_SPOTS[`SpotCounter{index}`]
				local cat = SpaLayout.BIG_SPOTS[`SpotCounterCat{index}`]
				expect(stand).to.be.ok()
				expect(cat).to.be.ok()
				expect(cat.position.X).to.equal(stand.position.X)
				expect(cat.position.Z > stand.position.Z).to.equal(true) -- inside, toward the room
				-- (counterCrate) the set-down carrier between them, its gate clear of the sitting cat
				local crate = SpaLayout.BIG_SPOTS[`SpotCounterCrate{index}`]
				expect(crate).to.be.ok()
				expect(crate.position.X).to.equal(stand.position.X)
				expect(crate.position.Z > stand.position.Z and crate.position.Z < cat.position.Z).to.equal(
					true
				)
				if index > 1 then
					local before = SpaLayout.BIG_SPOTS[`SpotCounter{index - 1}`]
					expect(math.abs(stand.position.X - before.position.X - 3.2) < 1e-6).to.equal(
						true
					)
				end
			end
		end)

		it(
			"keeps the Tools board's buy prompts out of reach of every counter place (issue 908)",
			function()
				local ToolRules = require(game:GetService("ReplicatedStorage").Shared.ToolRules)
				local tools = SpaLayout.plotSpotFor("Tools", true)
				expect(tools).to.be.ok()
				for index = 1, 6 do
					for _, name in { `SpotCounter{index}`, `SpotCounterCat{index}` } do
						local spot = SpaLayout.BIG_SPOTS[name]
						local d = (spot.position - (tools :: any).position) * Vector3.new(1, 0, 1)
						expect(d.Magnitude > ToolRules.PROMPT_REACH + 4).to.equal(true)
					end
				end
			end
		)

		it("keeps a window cushion for every resident and every prop's spot", function()
			for index = 1, 4 do
				expect(SpaLayout.plotSpotFor(`SpotWindow{index}`, true)).to.be.ok()
			end
			for _, prop in SpaLayout.PROPS do
				if not SpaLayout.BIG_SKIPS_PROPS[prop.name] then
					expect(SpaLayout.plotSpotFor(prop.spot, true)).to.be.ok()
				end
			end
		end)
	end)

	describe("SpaLayout.tubTurn (tubTapFar, issue 1877)", function()
		local function only(...: string): (string) -> boolean
			local on: { [string]: boolean } = {}
			for _, key in { ... } do
				on[key] = true
			end
			return function(key: string): boolean
				return on[key] == true
			end
		end

		it("is off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.TAP_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.TAP_FLAG]).to.equal(true)
		end)

		it("turns the tub half round for spawnView, and not at all with tubTapFar", function()
			expect(SpaLayout.tubTurn(only())).to.equal(0)
			expect(SpaLayout.tubTurn(only(SpaLayout.VIEW_FLAG))).to.equal(math.pi)
			expect(SpaLayout.tubTurn(only(SpaLayout.VIEW_FLAG, SpaLayout.TAP_FLAG))).to.equal(0)
			expect(SpaLayout.tubTurn(only(SpaLayout.TAP_FLAG))).to.equal(0)
		end)
	end)

	describe("SpaLayout.propAsset (coinJar, issue 1867)", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		local function on(_flag: string): boolean
			return true
		end
		local function off(_flag: string): boolean
			return false
		end
		local function has(_asset: string): boolean
			return true
		end
		local function hasNot(_asset: string): boolean
			return false
		end

		it("is behind its own switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.COIN_JAR_FLAG]).to.equal(true)
		end)

		it("places the jar of coins only with the switch on and the asset there", function()
			local old = "CleanACat_Prop_TipJar"
			expect(SpaLayout.propAsset("TipJar", old, on, has)).to.equal(SpaLayout.COIN_JAR_ASSET)
			expect(SpaLayout.propAsset("TipJar", old, off, has)).to.equal(old)
			expect(SpaLayout.propAsset("TipJar", old, on, hasNot)).to.equal(old)
		end)

		it("leaves every other prop alone", function()
			for _, entry in SpaLayout.PROPS do
				if entry.name ~= "TipJar" then
					expect(SpaLayout.propAsset(entry.name, entry.asset, on, has)).to.equal(
						entry.asset
					)
				end
			end
		end)
	end)

	describe("SpaLayout spaInside (issue 1890)", function()
		local function inside(name: string): SpaLayout.Spot
			return SpaLayout.plotSpotFor(name, true, true) :: SpaLayout.Spot
		end

		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-4
		end

		it("is behind its own switch, off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.INSIDE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.INSIDE_FLAG]).to.equal(true)
		end)

		it("takes the room's own spots, then the big plot's, then the small plot's", function()
			expect(inside("SpotCounter1")).to.equal(SpaLayout.INSIDE_SPOTS.SpotCounter1)
			-- the window seats are where the big plot has them, and the opening is where every plot has it
			expect(SpaLayout.plotSpotFor("SpotStray", true, false)).to.equal(
				SpaLayout.BIG_SPOTS.SpotStray
			)
			expect(inside("SpotOpening")).to.equal(SpaLayout.PLOT_SPOTS.SpotOpening)
			expect(SpaLayout.plotSpotFor("SpotCounter1", false, false)).to.equal(nil)
		end)

		it("stands the whole spa 16 studs back, which leaves the lobby", function()
			for _, name in { "SpotTub", "SpotSpawn", "SpotStation2", "SpotStation3" } do
				local big = SpaLayout.plotSpotFor(name, true) :: SpaLayout.Spot
				expect(inside(name).position.X).to.equal(big.position.X)
				expect(near(inside(name).position.Z, big.position.Z + 16)).to.equal(true)
			end
			for place = 1, 6 do
				local big = SpaLayout.plotSpotFor(`SpotCounter{place}`, true) :: SpaLayout.Spot
				expect(near(inside(`SpotCounter{place}`).position.Z, big.position.Z + 16)).to.equal(
					true
				)
			end
		end)

		it("puts the counter, the seats and the standing places inside the front wall", function()
			local wall = inside(SpaLayout.DOOR_SPOT).position.Z
			local tub = inside("SpotTub").position.Z
			for _, name in
				{
					"SpotCounter1",
					"SpotCounter6",
					"SpotPickup",
					"SpotTipJar",
					"SpotWaitSeats",
					"SpotLobbyWait1",
					"SpotLobbyWait3",
					"SpotRug",
				}
			do
				local z = inside(name).position.Z
				expect(z > wall).to.equal(true) -- inside the door
				expect(z < tub).to.equal(true) -- in front of the wash floor
			end
		end)

		it("seats the counter's cats on the top, in front of their owners", function()
			for place = 1, 6 do
				local stands = inside(`SpotCounter{place}`)
				local cat = inside(`SpotCounterCat{place}`)
				expect(cat.position.X).to.equal(stands.position.X)
				expect(cat.position.Z > stands.position.Z).to.equal(true)
				expect(cat.position.Y > stands.position.Y + 2).to.equal(true)
			end
		end)

		it("keeps the pickup end at the counter, past place 1", function()
			local pickup = inside("SpotPickup")
			local first = inside("SpotCounter1")
			expect(pickup.position.Z).to.equal(first.position.Z)
			expect(pickup.position.X < first.position.X).to.equal(true)
			expect(inside("SpotPickupCat").position.Z).to.equal(
				inside("SpotCounterCat1").position.Z
			)
		end)

		it("faces the door into the room, so a walk in and out goes through it", function()
			local door = inside(SpaLayout.DOOR_SPOT)
			expect(door.yaw).to.equal(math.pi)
			-- the door is in the front wall, under its sign
			expect(door.position.X).to.equal(inside("SpotDoorSign").position.X)
			expect(door.position.Z).to.equal(inside("SpotDoorSign").position.Z)
		end)
	end)

	describe("SpaLayout townRing (issue 2047)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.RING_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.RING_FLAG]).to.equal(true)
		end)

		it("keeps slot 1 where the street has it, facing the same way", function()
			local pivot, yaw = SpaLayout.slotPose(1, true)
			expect((pivot - SpaLayout.PIVOT_POSITION).Magnitude < 1e-6).to.equal(true)
			expect(yaw).to.equal(0)
		end)

		it("puts every plot on the ring, its street side facing the fountain", function()
			for slot = 1, SpaLayout.PLOT_COUNT do
				local pivot, yaw = SpaLayout.slotPose(slot, true)
				local out = pivot - SpaLayout.RING_CENTRE
				expect(math.abs(out.Magnitude - SpaLayout.RING_RADIUS) < 1e-6).to.equal(true)
				expect(math.abs(out.Y) < 1e-6).to.equal(true)
				-- the plot's -Z, turned, points at the centre
				local front = SpaLayout.turn(Vector3.new(0, 0, -1), yaw)
				expect((front + out.Unit).Magnitude < 1e-6).to.equal(true)
			end
		end)

		it("goes clockwise seen from above: slot 2 to the west, slot 4 north", function()
			expect(SpaLayout.slotPose(2, true).X < SpaLayout.RING_CENTRE.X).to.equal(true)
			expect(SpaLayout.slotPose(4, true).Z < SpaLayout.RING_CENTRE.Z).to.equal(true)
			expect(SpaLayout.slotPose(6, true).X > SpaLayout.RING_CENTRE.X).to.equal(true)
		end)

		it("leaves the street's plots unturned with the ring off", function()
			for slot = 1, SpaLayout.PLOT_COUNT do
				local pivot, yaw = SpaLayout.slotPose(slot, false)
				expect(pivot).to.equal(SpaLayout.slotPivot(slot))
				expect(yaw).to.equal(0)
			end
		end)

		it("turns a plot spot a quarter round the way CFrame.Angles does", function()
			local v = SpaLayout.turn(Vector3.new(1, 2, 0), math.pi / 2)
			expect((v - Vector3.new(0, 2, -1)).Magnitude < 1e-6).to.equal(true)
		end)
	end)

	describe("SpaLayout townWinter (issue 2232)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.WINTER_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.WINTER_FLAG]).to.equal(true)
			expect(SpaLayout.WINTER_ASSET).to.equal("CleanACat_Area_TownWinter")
		end)

		it(
			"dresses only the placed ring, only inside its dates and while both switches are on",
			function()
				local function all(_key: string): boolean
					return true
				end
				local function noWinter(key: string): boolean
					return key ~= SpaLayout.WINTER_FLAG
				end
				local function noRing(key: string): boolean
					return key ~= SpaLayout.RING_FLAG
				end
				local inside = SpaLayout.WINTER_START + 3600
				expect(SpaLayout.winterOn(true, all, inside)).to.equal(true)
				expect(SpaLayout.winterOn(false, all, inside)).to.equal(false) -- the street
				expect(SpaLayout.winterOn(true, noWinter, inside)).to.equal(false)
				expect(SpaLayout.winterOn(true, noRing, inside)).to.equal(false)
			end
		)

		it("keeps its own dates: on from Dec 8, off at Jan 4 00:00 UTC (issue 2331)", function()
			local function all(_key: string): boolean
				return true
			end
			local start, finish = SpaLayout.WINTER_START, SpaLayout.WINTER_FINISH
			expect(start).to.equal(1796688000) -- Tue 2026-12-08 00:00 UTC
			expect(finish).to.equal(1799020800) -- Mon 2027-01-04 00:00 UTC
			expect(SpaLayout.winterOn(true, all, start - 1)).to.equal(false)
			expect(SpaLayout.winterOn(true, all, start)).to.equal(true)
			expect(SpaLayout.winterOn(true, all, finish - 1)).to.equal(true)
			expect(SpaLayout.winterOn(true, all, finish)).to.equal(false) -- the window end takes the look away
			expect(SpaLayout.winterDates(finish + 86400)).to.equal(false)
		end)

		it(
			"stands before Winter Bells starts and ends with it, without christmasEvent (issue 2331)",
			function()
				local ChristmasRules =
					require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
				local function noEvent(key: string): boolean
					return key ~= ChristmasRules.FLAG
				end
				local beforeBells = ChristmasRules.START - 1 -- Sat 2026-12-12 14:59:59 UTC
				expect(ChristmasRules.running(true, beforeBells)).to.equal(false) -- Bells, shop and advent still wait
				expect(SpaLayout.winterOn(true, noEvent, beforeBells)).to.equal(true)
				expect(SpaLayout.WINTER_START < ChristmasRules.START).to.equal(true)
				expect(SpaLayout.WINTER_FINISH).to.equal(ChristmasRules.FINISH)
			end
		)
	end)
end
