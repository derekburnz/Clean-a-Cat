--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
local WashLookRules = require(Shared:WaitForChild("WashLookRules"))

local function look(): WashLookRules.Look
	local mud: { number } = {}
	for index = 1, 20 do
		mud[index] = if index % 3 == 0 then 1 elseif index % 3 == 1 then 0 else 0.45
	end
	return {
		mud = mud,
		tangles = 0b101101,
		claws = 0b10000001,
		wet = 0.6,
		swept = 7,
		sparkled = 255,
		brush = 0b0110,
		brushed = 0b1001,
		water = WashLookRules.WATER.claws,
		shaking = true,
	}
end

local function foam(count: number, all: boolean): WashLookRules.Foam
	local list: { WashLookRules.Clump } = {}
	for index = 1, count do
		list[index] = {
			id = index * 7,
			group = 1 + index % #WashLookRules.GROUPS,
			at = Vector3.new(index / 40 - 3, 1.234, -index / 90),
			size = 0.2 + index / 400,
		}
	end
	return { all = all, list = list }
end

return function()
	describe("WashLookRules (issue 4755)", function()
		it("is behind a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WashLookRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, WashLookRules.FLAG) ~= nil).to.equal(true)
		end)

		it("reads back the look it packed, in about 30 bytes", function()
			local sent = look()
			local packed = WashLookRules.packLook(sent)
			expect(buffer.len(packed) <= 32).to.equal(true)
			local got = WashLookRules.readLook(packed) :: WashLookRules.Look
			expect(got ~= nil).to.equal(true)
			expect(#got.mud).to.equal(20)
			for index, value in sent.mud do
				expect(math.abs(got.mud[index] - value) < 0.003).to.equal(true)
			end
			expect(math.abs(got.wet - sent.wet) < 0.003).to.equal(true)
			for _, key in { "tangles", "claws", "swept", "sparkled", "brush", "brushed", "water" } do
				expect((got :: any)[key]).to.equal((sent :: any)[key])
			end
			expect(got.shaking).to.equal(true)
			sent.shaking, sent.water = false, WashLookRules.WATER.full
			sent.mud = {}
			local bare = WashLookRules.readLook(WashLookRules.packLook(sent)) :: WashLookRules.Look
			expect(#bare.mud).to.equal(0)
			expect(bare.shaking).to.equal(false)
			expect(bare.water).to.equal(0)
			expect(bare.claws).to.equal(sent.claws)
		end)

		it("reads back a full coat of foam, 10 bytes a clump", function()
			local sent = foam(260, true)
			local packed = WashLookRules.packFoam(sent)
			expect(buffer.len(packed)).to.equal(2601)
			local got = WashLookRules.readFoam(packed) :: WashLookRules.Foam
			expect(got.all).to.equal(true)
			expect(#got.list).to.equal(260)
			for index, clump in sent.list do
				local back = got.list[index]
				expect(back.id).to.equal(clump.id)
				expect(back.group).to.equal(clump.group)
				expect((back.at - clump.at).Magnitude < 0.01).to.equal(true)
				expect(math.abs(back.size - clump.size) < 0.01).to.equal(true)
			end
			local none = WashLookRules.readFoam(WashLookRules.packFoam(foam(0, true)))
			expect(none ~= nil and none.all and #none.list == 0).to.equal(true)
		end)

		it("refuses a look or a foam that no real device sends", function()
			local good, coat =
				WashLookRules.packLook(look()), WashLookRules.packFoam(foam(3, false))
			local function changed(from: buffer, at: number, value: number): buffer
				local copy = buffer.fromstring(buffer.tostring(from))
				buffer.writeu8(copy, at, value)
				return copy
			end
			for _, raw in
				{
					1,
					"look",
					false,
					{},
					buffer.create(0),
					buffer.create(9),
					buffer.fromstring(buffer.tostring(good) .. "x"),
					changed(good, 0, 19),
					changed(good, 0, 255),
					changed(good, 29, 3),
					changed(good, 29, 8),
				} :: { any }
			do
				expect(WashLookRules.readLook(raw)).to.equal(nil)
			end
			local far = buffer.fromstring(buffer.tostring(coat))
			buffer.writei16(far, 5, 32767)
			for _, raw in
				{
					1,
					"foam",
					false,
					{},
					buffer.create(0),
					buffer.create(10),
					buffer.create(1 + 10 * (WashLookRules.MOST_FOAM + 1)),
					changed(coat, 0, 2),
					changed(coat, 3, 0),
					changed(coat, 3, 6),
					far,
				} :: { any }
			do
				expect(WashLookRules.readFoam(raw)).to.equal(nil)
			end
		end)

		it("never sends more or further than the server takes", function()
			local long = look()
			for index = 1, 60 do
				long.mud[index] = 0 / 1
			end
			long.tangles, long.claws = 2 ^ 20 + 1, 2 ^ 17
			expect(WashLookRules.readLook(WashLookRules.packLook(long)) ~= nil).to.equal(true)
			local much = foam(WashLookRules.MOST_FOAM + 50, true)
			much.list[1].at = Vector3.new(900, -900, 0)
			much.list[1].size = 40
			much.list[1].id = 70000
			local got = WashLookRules.readFoam(WashLookRules.packFoam(much)) :: WashLookRules.Foam
			expect(got ~= nil).to.equal(true)
			expect(#got.list).to.equal(WashLookRules.MOST_FOAM)
		end)

		it("shows a rubbed patch as small as the washer's own", function()
			local state = ScrubRules.newState(5)
			local need = 4
			for _ = 1, 3 do
				ScrubRules.rub(state, 2, 1, need)
				local see, size = WashLookRules.worn(ScrubRules.wear(state, 2, need))
				expect(math.abs(see - ScrubRules.wear(state, 2, need)) < 1e-6).to.equal(true)
				expect(math.abs(size - ScrubRules.wearSize(state, 2, need)) < 1e-6).to.equal(true)
			end
			local see, size = WashLookRules.worn(0)
			expect(see).to.equal(0)
			expect(size).to.equal(1)
			expect((WashLookRules.worn(1))).to.equal(1)
		end)

		it("keeps the owner's foam up to date, and heals it", function()
			local known: { [number]: WashLookRules.Clump? } = {}
			local at = Vector3.zero
			WashLookRules.merge(known, {
				all = true,
				list = {
					{ id = 1, group = 1, at = at, size = 0.3 },
					{ id = 2, group = 2, at = at, size = 0.3 },
				},
			})
			WashLookRules.merge(known, {
				all = false,
				list = {
					{ id = 1, group = 1, at = at, size = 0 },
					{ id = 2, group = 2, at = at, size = 0.5 },
					{ id = 3, group = 1, at = at, size = 0.4 },
				},
			})
			expect(known[1]).to.equal(nil)
			expect((known[2] :: WashLookRules.Clump).size).to.equal(0.5)
			expect(known[3] ~= nil).to.equal(true)
			WashLookRules.merge(
				known,
				{ all = true, list = { { id = 3, group = 1, at = at, size = 0.4 } } }
			)
			expect(known[2]).to.equal(nil)
			expect(known[3] ~= nil).to.equal(true)
		end)

		it("tells each piece's group by its name", function()
			local base = "CleanACat_Cat_LilacCloud_Dirty_Sit_"
			for index, group in WashLookRules.GROUPS do
				expect(WashLookRules.group(base .. group)).to.equal(index)
			end
			expect(WashLookRules.group(base .. "Lather03")).to.equal(1)
			expect(WashLookRules.group(base .. "Mud07")).to.equal(1)
		end)

		it("picks the same block whatever order they come in", function()
			local boxes = {
				{ volume = 1, away = 3 },
				{ volume = 2, away = 4 },
				{ volume = 2, away = 2 },
				{ volume = 0.5, away = 1 },
			}
			expect(WashLookRules.anchor(boxes)).to.equal(3)
			local turned = { boxes[3], boxes[1], boxes[4], boxes[2] }
			expect(WashLookRules.anchor(turned)).to.equal(1)
			expect(WashLookRules.anchor({})).to.equal(nil)
		end)

		it("knows the same parts to brush as the brush step", function()
			for _, name in BrushPartsRules.PARTS do
				expect(table.find(WashLookRules.PARTS, name) ~= nil).to.equal(true)
			end
			expect(#WashLookRules.PARTS).to.equal(#BrushPartsRules.PARTS)
		end)
	end)
end
