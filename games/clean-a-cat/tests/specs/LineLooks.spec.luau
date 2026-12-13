--!strict
return function()
	local LineLooks = require(game:GetService("ServerScriptService").Server.Util.LineLooks)

	local function looksOf(line: LineLooks.Line?): string
		return if line then table.concat(line.looks, ",") else "nil"
	end

	describe("LineLooks", function()
		it("gives a new line the first look numbers", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			expect(looksOf(line)).to.equal("0,1,2")
			expect(line.nextLook).to.equal(3)
		end)

		it("keeps every look on a resend", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			expect(looksOf(LineLooks.show(line, { "Tux", "Smudge", "Marble" }))).to.equal("0,1,2")
		end)

		it("moves the looks up on a serve and adds one at the back", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			local served = LineLooks.served(line, "Tux")
			expect(looksOf(served)).to.equal("1,2")
			expect(looksOf(LineLooks.show(served, { "Smudge", "Marble", "Ginger" }))).to.equal(
				"1,2,3"
			)
		end)

		it("takes the picked look to the front with its cat", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			local picked = LineLooks.picked(line, 3)
			expect(looksOf(picked)).to.equal("2,0,1")
			expect(looksOf(LineLooks.show(picked, { "Marble", "Tux", "Smudge" }))).to.equal("2,0,1")
		end)

		it("keeps the picked look when every waiting cat is the same kind", function()
			-- Sync-Agent's Studio case: three Tux. The resend after a pick looks like nothing moved.
			local line = LineLooks.show(nil, { "Tux", "Tux", "Tux" })
			local picked = LineLooks.picked(line, 3)
			local shown = LineLooks.show(picked, { "Tux", "Tux", "Tux" })
			expect(looksOf(shown)).to.equal("2,0,1")
			expect(shown.nextLook).to.equal(3)
		end)

		it("still shifts on a serve when every waiting cat is the same kind", function()
			local line = LineLooks.show(nil, { "Tux", "Tux", "Tux" })
			local shown = LineLooks.show(LineLooks.served(line, "Tux"), { "Tux", "Tux", "Tux" })
			expect(looksOf(shown)).to.equal("1,2,3")
		end)

		it("refuses a pick of the front or past the line, and a serve of another cat", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			expect(LineLooks.picked(line, 1)).to.equal(nil)
			expect(LineLooks.picked(line, 4)).to.equal(nil)
			expect(LineLooks.picked(line, 2.5)).to.equal(nil)
			expect(LineLooks.served(line, "Marble")).to.equal(nil)
			expect(LineLooks.served(nil, "Tux")).to.equal(nil)
		end)

		it("tells where each customer stood before, 0 for a walk-in", function()
			expect(table.concat(LineLooks.cameFrom(nil, { 0, 1, 2 }), ",")).to.equal("0,0,0")
			-- a serve: 1 and 2 move up a place, 3 is new
			expect(table.concat(LineLooks.cameFrom({ 0, 1, 2 }, { 1, 2, 3 }), ",")).to.equal(
				"2,3,0"
			)
			-- a pick: 2 goes to the front, the others step back
			expect(table.concat(LineLooks.cameFrom({ 0, 1, 2 }, { 2, 0, 1 }), ",")).to.equal(
				"3,1,2"
			)
			-- a resend: nobody moves
			expect(table.concat(LineLooks.cameFrom({ 0, 1, 2 }, { 0, 1, 2 }), ",")).to.equal(
				"1,2,3"
			)
		end)

		it("drops a customer who left, keeping the rest in order", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			local after = LineLooks.left(line, 2) :: LineLooks.Line
			expect(table.concat(after.kinds, ",")).to.equal("Tux,Marble")
			expect(looksOf(after)).to.equal("0,2")
			expect(after.nextLook).to.equal(3)
			expect(LineLooks.left(line, 4)).to.equal(nil)
			expect(LineLooks.left(nil, 1)).to.equal(nil)
		end)

		it("brings a served customer back with their own look (switch catBack)", function()
			local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" })
			-- the front one is served and comes back to the front
			local served = LineLooks.served(line, "Tux") :: LineLooks.Line
			local front = LineLooks.back(served, "Tux", 0, 1) :: LineLooks.Line
			expect(table.concat(front.kinds, ",")).to.equal("Tux,Smudge,Marble")
			expect(looksOf(front)).to.equal("0,1,2")
			expect(front.nextLook).to.equal(3)
			-- the same line sent again keeps every look
			expect(looksOf(LineLooks.show(front, { "Tux", "Smudge", "Marble" }))).to.equal("0,1,2")
			-- the second one was picked and served, and comes back to the second place
			local picked = LineLooks.picked(line, 2) :: LineLooks.Line
			local gone = LineLooks.served(picked, "Smudge") :: LineLooks.Line
			local second = LineLooks.back(gone, "Smudge", 1, 2) :: LineLooks.Line
			expect(table.concat(second.kinds, ",")).to.equal("Tux,Smudge,Marble")
			expect(looksOf(second)).to.equal("0,1,2")
			-- past the end is the end; no line or no number is nothing
			local last = LineLooks.back(gone, "Smudge", 1, 9) :: LineLooks.Line
			expect(table.concat(last.kinds, ",")).to.equal("Tux,Marble,Smudge")
			expect(looksOf(last)).to.equal("0,2,1")
			expect(LineLooks.back(nil, "Tux", 0, 1)).to.equal(nil)
			expect(LineLooks.back(line, "Tux", 0, 0 / 0)).to.equal(nil)
		end)

		describe("lineVariety (issue 3036)", function()
			-- the townsfolk each look number wears, with 8 townsfolk as FigureService has
			local function folkOf(line: LineLooks.Line): string
				local out = {}
				for _, look in line.looks do
					table.insert(out, tostring(look % 8))
				end
				return table.concat(out, ",")
			end

			it("gives a new line the first looks in turn, as before", function()
				local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" }, 8)
				expect(looksOf(line)).to.equal("0,1,2")
				expect(line.nextLook).to.equal(3)
			end)

			it("never repeats a townsfolk in a full line over many serves", function()
				local kinds = { "Tux", "Smudge", "Marble", "Inky", "Cotton", "Muffin" }
				local line = LineLooks.show(nil, kinds, 8)
				for round = 1, 40 do
					local front = line.kinds[1]
					line = LineLooks.served(line, front) :: LineLooks.Line
					local waiting = table.clone(line.kinds)
					table.insert(waiting, kinds[round % #kinds + 1])
					line = LineLooks.show(line, waiting, 8)
					local seen: { [number]: boolean } = {}
					for _, look in line.looks do
						expect(seen[look % 8]).to.equal(nil)
						seen[look % 8] = true
					end
				end
			end)

			it("keeps a served customer's townsfolk off the newcomers while they wait", function()
				-- six waiting wear 0 to 5; the front is served (0 waits aside), then a newcomer comes
				local kinds = { "Tux", "Smudge", "Marble", "Inky", "Cotton", "Muffin" }
				local line = LineLooks.show(nil, kinds, 8)
				line = LineLooks.served(line, "Tux") :: LineLooks.Line
				line = LineLooks.show(
					line,
					{ "Smudge", "Marble", "Inky", "Cotton", "Muffin", "Tux" },
					8
				)
				expect(folkOf(line)).to.equal("1,2,3,4,5,6")
				-- two more served (1 and 2 wait aside with 0): the newcomers take 7, then the oldest waiting is let go
				line = LineLooks.served(line, "Smudge") :: LineLooks.Line
				line = LineLooks.show(
					line,
					{ "Marble", "Inky", "Cotton", "Muffin", "Tux", "Smudge" },
					8
				)
				expect(folkOf(line)).to.equal("2,3,4,5,6,7")
				line = LineLooks.served(line, "Marble") :: LineLooks.Line
				line = LineLooks.show(
					line,
					{ "Inky", "Cotton", "Muffin", "Tux", "Smudge", "Marble" },
					8
				)
				local last = line.looks[6] % 8
				expect(last == 0 or last == 1).to.equal(true)
				expect(#(line.recent :: { number }) <= LineLooks.RECENT).to.equal(true)
			end)

			it("counts a customer taken from the line as waiting", function()
				local line = LineLooks.show(nil, { "Tux", "Smudge", "Marble" }, 8)
				line = LineLooks.left(line, 2) :: LineLooks.Line
				expect(table.concat(line.recent :: { number }, ",")).to.equal("1")
				line = LineLooks.show(line, { "Tux", "Marble", "Inky" }, 8)
				expect(looksOf(line)).to.equal("0,2,3")
			end)

			it(
				"settles for a look nobody in the line wears when every townsfolk is in the spa",
				function()
					expect(LineLooks.pick(8, 8, { 9, 10, 11, 12 }, { 8, 13, 14, 15 })).to.equal(8)
					expect(LineLooks.pick(9, 8, { 9, 10, 11, 12 }, { 8, 13, 14, 15 })).to.equal(13)
					expect(LineLooks.pick(5, 0, {}, nil)).to.equal(5)
				end
			)
		end)
	end)
end
