--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Effects = Client:WaitForChild("Effects")
	local FoamWrap = require(Effects:WaitForChild("FoamWrap")) :: any
	local FoamCoat = require(Effects:WaitForChild("FoamCoat")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	-- A block of the cat by its middle and size, turned `yaw` degrees about the cat's up.
	local function box(
		kind: string,
		px: number,
		py: number,
		pz: number,
		sx: number,
		sy: number,
		sz: number,
		yaw: number?
	): any
		local a = math.rad(yaw or 0)
		local c, s = math.cos(a), math.sin(a)
		return {
			at = Vector3.new(px, py, pz),
			x = Vector3.new(c, 0, -s),
			y = Vector3.new(0, 1, 0),
			z = Vector3.new(s, 0, c),
			half = Vector3.new(sx / 2, sy / 2, sz / 2),
			kind = kind,
		}
	end

	-- The tub cat as the game reads it (CleanACat_Cat_Muffin_Dirty_Sit: chest, haunches, hind paws, stripes, head,
	-- muzzle, tail, front legs), in studs before the cat's scale. He faces -Z.
	local WIDTH = 0.9594
	local function carriers(): { any }
		return {
			box("body", 0.000, 0.703, -0.057, 0.665, 0.684, 0.522),
			box("body", 0.000, 0.218, 0.123, 0.741, 0.437, 0.608),
			box("body", -0.272, 0.062, -0.095, 0.183, 0.104, 0.380),
			box("body", 0.270, 0.062, -0.086, 0.179, 0.104, 0.361),
			box("body", 0.000, 0.722, -0.328, 0.323, 0.475, 0.057),
			box("body", 0.000, 0.475, -0.009, 0.703, 0.095, 0.466),
			box("body", 0.000, 0.713, -0.009, 0.703, 0.095, 0.466),
			box("body", 0.000, 0.950, -0.009, 0.703, 0.095, 0.466),
			box("body", 0.000, 0.218, 0.048, 0.779, 0.361, 0.114),
			box("body", 0.000, 0.218, 0.333, 0.779, 0.361, 0.114),
			box("head", 0.000, 1.235, -0.228, 0.874, 0.722, 0.703),
			box("head", 0.000, 1.047, -0.565, 0.359, 0.200, 0.067),
			box("tail", -0.667, 0.119, 0.141, 0.171, 0.201, 0.390, 155),
			box("tail", -0.346, 0.104, 0.470, 0.171, 0.171, 0.390, -70),
			box("tail", -0.620, 0.104, 0.409, 0.171, 0.171, 0.390, -135),
			box("leg", -0.162, 0.318, -0.285, 0.190, 0.541, 0.190),
			box("leg", -0.162, 0.052, -0.333, 0.228, 0.104, 0.266),
			box("leg", 0.162, 0.318, -0.285, 0.190, 0.541, 0.190),
			box("leg", 0.162, 0.052, -0.333, 0.228, 0.104, 0.266),
		}
	end
	local EARS = {
		box("ear", -0.246, 1.70, -0.171, 0.238, 0.26, 0.238),
		box("ear", 0.246, 1.70, -0.171, 0.238, 0.26, 0.238),
	}
	-- what must stay clear: both eyes and the nose and mouth, on the head's front
	local FACE = {
		box("eye", -0.21, 1.197, -0.586, 0.216, 0.28, 0.072),
		box("eye", 0.21, 1.197, -0.586, 0.216, 0.28, 0.072),
		box("mouth", 0, 1.047, -0.6, 0.359, 0.2, 0.07),
	}

	local function input(tier: string, max: number?, blocks: { any }?): any
		local list = carriers()
		return {
			carriers = list,
			blocks = blocks or {},
			ears = EARS,
			head = list[11],
			width = WIDTH,
			tier = tier,
			max = max or (if tier == "low" then 110 else 260),
		}
	end

	local function seeded(seed: number): () -> number
		local state = seed
		return function(): number
			state = (state * 1103515245 + 12345) % 2147483648
			return state / 2147483648
		end
	end

	-- a puff's or a lump's middle in the cat's space
	local function worldOf(carrier: any, at: any): any
		return carrier.at + carrier.x * at.X + carrier.y * at.Y + carrier.z * at.Z
	end

	local function balls(inp: any, puffs: { any }): { { at: any, r: number, kind: string } }
		local out = {}
		for _, puff in puffs do
			local carrier = inp.carriers[puff.on]
			table.insert(out, { at = worldOf(carrier, puff.at), r = puff.r, kind = puff.kind })
			if puff.lump then
				table.insert(
					out,
					{ at = worldOf(carrier, puff.lump.at), r = puff.lump.r, kind = puff.kind }
				)
			end
		end
		return out
	end

	local SEEDS = { 1, 7, 42, 1234, 99999 }

	describe("FoamWrap (foamWrap, issue 3336)", function()
		it("ships behind a switch that starts off", function()
			expect(FoamWrap.FLAG).to.equal("foamWrap")
			expect(FoamCoat.WRAP_FLAG).to.equal(FoamWrap.FLAG)
			expect(table.find(LiveFlags.KEYS, FoamWrap.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[FoamWrap.FLAG]).to.equal(true)
		end)

		it("gives phones fewer, bigger puffs and no lumps", function()
			expect(FoamWrap.PITCH.low > FoamWrap.PITCH.high).to.equal(true)
			for class = 1, 3 do
				expect(FoamWrap.SIZES.low[class][1] > FoamWrap.SIZES.high[class][1]).to.equal(true)
			end
			expect(FoamWrap.LUMP.low).to.equal(0)
		end)

		it("measures a point against a turned box", function()
			local turned = box("tail", 1, 0, 0, 2, 1, 1, 90)
			expect(FoamWrap.outside(turned, Vector3.new(1, 0, 0))).to.equal(0)
			-- its long side now lies along the cat's z
			expect(FoamWrap.outside(turned, Vector3.new(1, 0, 0.9))).to.equal(0)
			expect(FoamWrap.outside(turned, Vector3.new(1.9, 0, 0))).to.be.near(0.4, 1e-6)
			expect(FoamWrap.localOf(turned, Vector3.new(1, 0, -1)).X).to.be.near(1, 1e-6)
		end)

		it(
			"calls the face's space in front of the face and above the chin, nothing else",
			function()
				local head = carriers()[11]
				local guard = FoamWrap.guardOf(head, WIDTH)
				local front = head.at.Z - head.half.Z
				local chin = head.at.Y - head.half.Y
				-- on an eye, beside the head at the face's edge, and just over the chin in front
				expect(FoamWrap.inFace(guard, Vector3.new(0.2, 1.2, front), 0.1)).to.equal(true)
				expect(FoamWrap.inFace(guard, Vector3.new(0.5, 1.2, front + 0.1), 0.1)).to.equal(
					true
				)
				expect(FoamWrap.inFace(guard, Vector3.new(0, chin - 0.05, front - 0.1), 0.1)).to.equal(
					true
				)
				-- the head's side further back, its top at the back, its back, and the chest under the chin
				expect(FoamWrap.inFace(guard, Vector3.new(0.45, 1.2, front + 0.3), 0.1)).to.equal(
					false
				)
				expect(FoamWrap.inFace(guard, Vector3.new(0, 1.6, front + 0.4), 0.12)).to.equal(
					false
				)
				expect(FoamWrap.inFace(guard, Vector3.new(0, 1.2, head.at.Z + head.half.Z), 0.15)).to.equal(
					false
				)
				expect(FoamWrap.inFace(guard, Vector3.new(0, chin - 0.2, front), 0.1)).to.equal(
					false
				)
			end
		)

		it("lays nothing with no cat", function()
			local none = input("high")
			none.carriers = {}
			expect(#FoamWrap.plan(none, seeded(1))).to.equal(0)
			local flat = input("high")
			flat.width = 0
			expect(#FoamWrap.plan(flat, seeded(1))).to.equal(0)
		end)

		it("never puts a puff on the eyes, the nose or the mouth, on any wash", function()
			for _, tier in { "high", "low" } do
				for _, seed in SEEDS do
					local inp = input(tier)
					local guard = FoamWrap.guardOf(inp.head, WIDTH)
					for _, ball in balls(inp, FoamWrap.plan(inp, seeded(seed))) do
						expect(FoamWrap.inFace(guard, ball.at, ball.r)).to.equal(false)
						for _, feature in FACE do
							expect(FoamWrap.outside(feature, ball.at) >= ball.r).to.equal(true)
						end
					end
				end
			end
		end)

		it("keeps the ears out of the foam", function()
			for _, seed in SEEDS do
				local inp = input("high")
				for _, ball in balls(inp, FoamWrap.plan(inp, seeded(seed))) do
					for _, ear in EARS do
						expect(FoamWrap.outside(ear, ball.at) > 0).to.equal(true)
					end
				end
			end
		end)

		it("covers the body, the head, the legs and the tail on every wash", function()
			for _, tier in { "high", "low" } do
				for _, seed in SEEDS do
					local inp = input(tier)
					local count: { [string]: number } = {}
					for _, puff in FoamWrap.plan(inp, seeded(seed)) do
						count[puff.kind] = (count[puff.kind] or 0) + 1
					end
					expect((count.body or 0) >= 15).to.equal(true)
					expect((count.head or 0) >= 8).to.equal(true)
					expect((count.leg or 0) >= 2).to.equal(true)
					expect((count.tail or 0) >= 3).to.equal(true)
				end
			end
		end)

		it("covers the shoulders and the upper back, the old coat's bare spots", function()
			-- the chest block's sides and back above the old guard's line (0.71 up), both sides of the cat
			for _, tier in { "high", "low" } do
				for _, seed in SEEDS do
					local inp = input(tier)
					local left, right, back = 0, 0, 0
					for _, ball in balls(inp, FoamWrap.plan(inp, seeded(seed))) do
						local p = ball.at
						if p.Y > 0.72 and p.Y < 1.02 and p.Z > -0.35 and p.Z < 0.3 then
							if p.X < -0.25 then
								left += 1
							elseif p.X > 0.25 then
								right += 1
							end
							if p.Z > 0.12 then
								back += 1
							end
						end
					end
					expect(left >= 1).to.equal(true)
					expect(right >= 1).to.equal(true)
					expect(back >= 1).to.equal(true)
				end
			end
		end)

		it("covers the head's sides and back without a grid", function()
			for _, seed in SEEDS do
				local inp = input("high")
				local sides: { [number]: { any } } = { [-1] = {}, [1] = {} }
				local back = 0
				for _, ball in balls(inp, FoamWrap.plan(inp, seeded(seed))) do
					if ball.kind == "head" and ball.at.Y > 0.9 and ball.at.Y < 1.6 then
						if math.abs(ball.at.X) > 0.38 then
							table.insert(sides[if ball.at.X < 0 then -1 else 1], ball.at)
						elseif ball.at.Z > 0.05 then
							back += 1
						end
					end
				end
				expect(#sides[-1] >= 3).to.equal(true)
				expect(#sides[1] >= 3).to.equal(true)
				expect(back >= 3).to.equal(true)
				-- no two puffs on a side share a row or a column to the hundredth of a stud
				for _, list in sides do
					for i = 1, #list do
						for j = i + 1, #list do
							local dy = math.abs(list[i].Y - list[j].Y)
							local dz = math.abs(list[i].Z - list[j].Z)
							expect(dy > 0.01 or dz > 0.01).to.equal(true)
						end
					end
				end
			end
		end)

		it("mixes big, middle and small puffs", function()
			for _, tier in { "high", "low" } do
				local sizes = FoamWrap.SIZES[tier]
				local inp = input(tier)
				local seen = { 0, 0, 0 }
				for _, puff in FoamWrap.plan(inp, seeded(3)) do
					for class = 1, 3 do
						if
							puff.r >= sizes[class][1] * WIDTH - 1e-9
							and puff.r <= sizes[class][2] * WIDTH + 1e-9
						then
							seen[class] += 1
						end
					end
				end
				expect(seen[1] >= 4).to.equal(true)
				expect(seen[2] >= 8).to.equal(true)
				expect(seen[3] >= 8).to.equal(true)
			end
		end)

		it("keeps big mounds to the body", function()
			local inp = input("high")
			local big = FoamWrap.SIZES.high[1][1] * WIDTH
			for _, puff in FoamWrap.plan(inp, seeded(5)) do
				if puff.kind ~= "body" then
					expect(puff.r < big).to.equal(true)
				end
			end
		end)

		it(
			"stays inside the part budget on both tiers, with fewer parts than the old coat",
			function()
				for _, seed in SEEDS do
					for _, tier in { "high", "low" } do
						local inp = input(tier)
						local parts = #balls(inp, FoamWrap.plan(inp, seeded(seed)))
						local max = if tier == "low" then FoamCoat.MAX.low else FoamCoat.MAX.high
						expect(parts <= max).to.equal(true)
						-- the old coat laid about 215 parts on this cat on PC and 91 on phones
						expect(parts <= (if tier == "low" then 85 else 200)).to.equal(true)
					end
				end
			end
		)

		it("cuts for a small budget by size, never at random", function()
			local all = FoamWrap.plan(input("low"), seeded(11))
			local cut = FoamWrap.plan(input("low", 30), seeded(11))
			expect(#cut).to.equal(30)
			expect(#all > 30).to.equal(true)
			-- both lists come biggest first: the cut keeps exactly the 30 biggest
			for i = 1, 30 do
				expect(cut[i].r).to.be.near(all[i].r, 1e-9)
				expect(cut[i].on).to.equal(all[i].on)
			end
			expect(cut[30].r >= all[31].r).to.equal(true)
		end)

		it("lays no puff under a hat", function()
			-- a hat over the whole top of the head
			local hat = box("hat", 0, 1.75, -0.228, 0.8, 0.3, 0.66)
			for _, seed in SEEDS do
				local inp = input("high", nil, { hat })
				for _, ball in balls(inp, FoamWrap.plan(inp, seeded(seed))) do
					expect(FoamWrap.outside(hat, ball.at) > 0).to.equal(true)
				end
			end
		end)

		it("lays the same coat for the same rolls and another for other rolls", function()
			local a = FoamWrap.plan(input("high"), seeded(21))
			local b = FoamWrap.plan(input("high"), seeded(21))
			local c = FoamWrap.plan(input("high"), seeded(22))
			expect(#a).to.equal(#b)
			local same = true
			for i = 1, math.min(#a, #c) do
				expect(a[i].on).to.equal(b[i].on)
				expect(a[i].r).to.equal(b[i].r)
				if a[i].on ~= c[i].on or math.abs(a[i].at.X - c[i].at.X) > 1e-6 then
					same = false
				end
			end
			expect(same).to.equal(false)
		end)

		it("pauses often and lays the same coat when it does", function()
			local pauses = 0
			local paused = FoamWrap.plan(input("high"), seeded(8), function()
				pauses += 1
			end)
			local plain = FoamWrap.plan(input("high"), seeded(8))
			expect(pauses >= 20).to.equal(true)
			expect(#paused).to.equal(#plain)
			for i = 1, #plain do
				expect(paused[i].r).to.equal(plain[i].r)
			end
		end)

		it("gives every puff a place in the growing order, the body first", function()
			expect(FoamWrap.ORDER.body < FoamWrap.ORDER.head).to.equal(true)
			for _, puff in FoamWrap.plan(input("low"), seeded(2)) do
				expect(puff.order).to.equal(FoamWrap.ORDER[puff.kind])
			end
		end)
	end)
end
