--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BowRules = require(Shared:WaitForChild("BowRules"))
	local BowWornPlaces = require(Shared:WaitForChild("BowWornPlaces"))
	local BowWornRules = require(Shared:WaitForChild("BowWornRules"))
	local CatRules = require(Shared:WaitForChild("CatRules")) :: any
	local SpaRules = require(Shared:WaitForChild("SpaRules"))

	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PortraitIds =
		require(Client:WaitForChild("UI"):WaitForChild("PortraitIds")) :: { [string]: string }

	-- every bow a wash can tie: each colour in each tier's look
	local function everyBow(): { string }
		local ids = {}
		for _, colour in SpaRules.BOWS do
			for _, tier in BowRules.TIERS do
				table.insert(ids, BowRules.lookId(colour, tier))
			end
		end
		return ids
	end

	describe("BowWornRules.key", function()
		it("names the picture by the colour and the tier's look", function()
			expect(BowWornRules.key("Bean", "BowPink")).to.equal("Pink")
			expect(BowWornRules.key("Bean", "BowMintDouble")).to.equal("MintDouble")
			expect(BowWornRules.key("Bean", "BowSkyGolden")).to.equal("SkyGolden")
			expect(BowWornRules.image("MintDouble")).to.equal("BowWorn_MintDouble")
		end)
		it("leaves the Golden bow's fan off a cat with a head piece, as the model does", function()
			expect(BowWornRules.key("Rainbow", "BowSkyGolden")).to.equal("SkyGoldenNoFan")
			expect(BowWornRules.key("Rainbow", "BowSkyRoyal")).to.equal("SkyRoyal")
		end)
		it("draws no bow for the kitten, an unknown cat, an unknown bow or junk", function()
			expect(BowWornRules.key("Suds", "BowPink")).to.equal(nil)
			expect(BowWornRules.key("NoSuchCat", "BowPink")).to.equal(nil)
			expect(BowWornRules.key("Bean", "BowPurple")).to.equal(nil)
			expect(BowWornRules.key("Bean", "Pink")).to.equal(nil)
			expect(BowWornRules.key("Bean", nil)).to.equal(nil)
			expect(BowWornRules.key(nil, "BowPink")).to.equal(nil)
			expect(BowWornRules.key("Bean", 7)).to.equal(nil)
			expect(BowWornRules.key("Bean", "Bow" .. string.rep("a", 60))).to.equal(nil)
			expect(BowWornRules.place("Suds", "BowPink")).to.equal(nil)
		end)
		it("has a picture name in PortraitIds for every bow picture", function()
			for key in BowWornPlaces.BOWS do
				expect(type(PortraitIds[BowWornRules.image(key)])).to.equal("string")
			end
		end)
	end)

	describe("BowWornRules.place", function()
		it("has a place for every bow on every cat a customer brings", function()
			local cats = 0
			for cat in BowWornPlaces.CATS do
				cats += 1
				for _, bowId in everyBow() do
					expect(BowWornRules.place(cat, bowId) ~= nil).to.equal(true)
				end
			end
			expect(cats >= 100).to.equal(true)
			-- every cat of the game's rosters (as tests/specs/PortraitIds.spec.luau lists them)
			local missing: { string } = {}
			for _, roster in
				{
					CatRules.ROSTER,
					CatRules.MORE_ROSTER,
					CatRules.NEW_ROSTER,
					CatRules.VARIANT_ROSTER,
				}
			do
				for _, names in roster do
					for _, name in names do
						if BowWornPlaces.CATS[name] == nil then
							table.insert(missing, name)
						end
					end
				end
			end
			for _, list in { CatRules.SPECIAL_CATS, CatRules.VARIANT_SPECIALS } do
				for _, name in list do
					if BowWornPlaces.CATS[name] == nil then
						table.insert(missing, name)
					end
				end
			end
			expect(table.concat(missing, ", ")).to.equal("")
		end)
		it(
			"puts the bow on the head's top right, big enough to see and smaller than the cat",
			function()
				for cat, at in BowWornPlaces.CATS do
					for _, bowId in everyBow() do
						local place = BowWornRules.place(cat, bowId, 0.92) :: any
						expect(place.x > 0.5).to.equal(true)
						expect(place.y < 0.6).to.equal(true)
						expect(place.size >= 0.25 and place.size <= 0.85).to.equal(true)
						expect(place.turn).to.equal(at[4])
					end
				end
			end
		)
		it("keeps the drawn part of the bow inside the tile on every cat", function()
			for cat in BowWornPlaces.CATS do
				for _, bowId in everyBow() do
					local place = BowWornRules.place(cat, bowId, 0.92) :: any
					local bow = BowWornPlaces.BOWS[place.key]
					local angle = math.rad(place.turn)
					local cos, sin = math.cos(angle), math.sin(angle)
					for _, corner in
						{
							{ bow[4], bow[5] },
							{ bow[6], bow[5] },
							{ bow[4], bow[7] },
							{ bow[6], bow[7] },
						}
					do
						local dx = (corner[1] - 0.5) * place.size
						local dy = (corner[2] - 0.5) * place.size
						local x = place.x + dx * cos - dy * sin
						local y = place.y + dx * sin + dy * cos
						expect(x > -0.001 and x < 1.001).to.equal(true)
						expect(y > -0.001 and y < 1.001).to.equal(true)
					end
				end
			end
		end)
		it("meets the portrait's bow slot when nothing hangs past the tile", function()
			-- a small plain bow on a usual cat: only the tile's top can push it, so across it sits on the slot
			local at = BowWornPlaces.CATS.Bean
			local bow = BowWornPlaces.BOWS.Pink
			local place = BowWornRules.place("Bean", "BowPink", 1) :: any
			local slotX = place.x + (bow[1] - 0.5) * place.size
			expect(math.abs(slotX - at[1]) < 0.001).to.equal(true)
			expect(math.abs(place.size - bow[3] * at[3]) < 0.001).to.equal(true)
		end)
		it("scales with the picture's share of its tile", function()
			local whole = BowWornRules.place("Bean", "BowPink", 1) :: any
			local inset = BowWornRules.place("Bean", "BowPink", 0.5) :: any
			expect(math.abs(inset.size - whole.size / 2) < 0.001).to.equal(true)
		end)
	end)

	-- (bowRoom, issue 4492; Derek, 2026-12-25: "the bow looks weird in picture")
	describe("BowWornRules.fit", function()
		-- how much of the eye's box the bow's two loops cover: each half of the drawn box as an ellipse, turned with it
		local function overEye(cat: string, bow: any, face: any): number
			local eye = BowWornPlaces.EYES[cat]
			local box = BowWornPlaces.BOWS[bow.key]
			local angle = math.rad(-bow.turn)
			local cos, sin = math.cos(angle), math.sin(angle)
			local halfX, halfY = (box[6] - box[4]) / 4, (box[7] - box[5]) / 2
			local hit = 0
			for i = 1, 10 do
				for j = 1, 10 do
					local px = eye[1] + (eye[3] - eye[1]) * (i - 0.5) / 10
					local py = eye[2] + (eye[4] - eye[2]) * (j - 0.5) / 10
					local dx = (face.x + (px - 0.5) * face.size - bow.x) / bow.size
					local dy = (face.y + (py - 0.5) * face.size - bow.y) / bow.size
					local bx, by = 0.5 + dx * cos - dy * sin, 0.5 + dx * sin + dy * cos
					for side = 0, 1 do
						local ex = (bx - box[4] - halfX * (1 + 2 * side)) / halfX
						local ey = (by - (box[5] + box[7]) / 2) / halfY
						if ex * ex + ey * ey < 1 then
							hit += 1
							break
						end
					end
				end
			end
			return hit / 100
		end

		it("keeps the eye by the bow in sight on every cat with every bow", function()
			local covered: { string } = {}
			for cat in BowWornPlaces.CATS do
				for _, bowId in everyBow() do
					local fit = BowWornRules.fit(cat, bowId, 0.92) :: any
					if overEye(cat, fit.bow, fit.cat) > 0.1 then
						table.insert(covered, `{cat} {bowId}`)
					end
				end
			end
			expect(table.concat(covered, ", ")).to.equal("")
			-- his report: the old place covers half of Toadstool's eye with the Golden bow
			local old = BowWornRules.place("Toadstool", "BowPinkGolden", 0.92)
			expect(overEye("Toadstool", old, { x = 0.5, y = 0.5, size = 0.92 }) > 0.4).to.equal(
				true
			)
		end)
		it("keeps the cat and his bow inside the tile, never much smaller", function()
			for cat, at in BowWornPlaces.CATS do
				for _, bowId in everyBow() do
					local fit = BowWornRules.fit(cat, bowId, 0.92) :: any
					local bow, face = fit.bow, fit.cat
					expect(face.size <= 0.92 and face.size >= 0.7).to.equal(true)
					expect(math.abs(face.y + face.size / 2 - 0.96) < 0.001).to.equal(true) -- the same bottom edge
					local left = face.x - face.size / 2
					expect(left + at[6] * face.size > 0.029).to.equal(true)
					expect(left + at[8] * face.size < 0.971).to.equal(true)
					local box = BowWornPlaces.BOWS[bow.key]
					local cos, sin = math.cos(math.rad(bow.turn)), math.sin(math.rad(bow.turn))
					for _, px in { box[4], box[6] } do
						for _, py in { box[5], box[7] } do
							local dx, dy = (px - 0.5) * bow.size, (py - 0.5) * bow.size
							local x = bow.x + dx * cos - dy * sin
							local y = bow.y + dx * sin + dy * cos
							expect(x > 0.029 and x < 0.971 and y > 0.029 and y < 1).to.equal(true)
						end
					end
				end
			end
		end)
		it("leaves the portrait where it was when the bow already has room", function()
			local fit = BowWornRules.fit("Bathtile", "BowPink", 0.92) :: any
			expect(math.abs(fit.cat.x - 0.5) < 0.001).to.equal(true)
			expect(math.abs(fit.cat.size - 0.92) < 0.001).to.equal(true)
		end)
		it("fits nothing for the kitten, an unknown bow or junk", function()
			expect(BowWornRules.fit("Suds", "BowPink")).to.equal(nil)
			expect(BowWornRules.fit("Bean", "BowPurple")).to.equal(nil)
			expect(BowWornRules.fit(nil, nil)).to.equal(nil)
		end)
	end)

	describe("BowWornRules.worn", function()
		it("reads the bow id off the bow model in the cat, and nothing else", function()
			-- stand-ins for the cat and its bow model: the cloud tests have no instances
			local id: any = nil
			local bow = {
				GetAttribute = function(_self: any, name: string): any
					return if name == "BowId" then id else nil
				end,
			}
			local worn: any = nil
			local cat: any = {
				FindFirstChild = function(_self: any, name: string, deep: boolean?): any
					return if name == "WornBow" and deep == true then worn else nil
				end,
			}
			expect(BowWornRules.worn(nil)).to.equal(nil)
			expect(BowWornRules.worn(cat)).to.equal(nil)
			worn = bow
			expect(BowWornRules.worn(cat)).to.equal(nil)
			id = "BowMintDouble"
			expect(BowWornRules.worn(cat)).to.equal("BowMintDouble")
			id = 5
			expect(BowWornRules.worn(cat)).to.equal(nil)
			id = ""
			expect(BowWornRules.worn(cat)).to.equal(nil)
		end)
	end)
end
