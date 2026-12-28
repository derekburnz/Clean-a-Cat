--!strict
-- LoadWholeRules (switch loadWhole, issue 4555): the loading screen leaves by itself only once the menus are in.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LiveFlags = require(ReplicatedStorage.Shared.LiveFlags)
	local LoadWholeRules = require(ReplicatedStorage.Shared.LoadWholeRules)
	local LoadingScreenRules = require(ReplicatedStorage.Shared.LoadingScreenRules)
	local Remotes = require(ReplicatedStorage.Shared.Remotes)

	local function look(change: { [string]: boolean }?): any
		local all: { [string]: boolean } = {
			first = false,
			saved = true,
			started = true,
			sent = true,
			loaded = true,
			pictures = true,
			menu = true,
		}
		for key, value in change or {} :: { [string]: boolean } do
			all[key] = value
		end
		return all
	end

	describe("LoadWholeRules (loadWhole, issue 4555)", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(LiveFlags.OFF_BY_DEFAULT[LoadWholeRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ServerToClient, LoadWholeRules.REMOTE)).to.be.ok()
		end)

		it("waits for each thing a returning player needs", function()
			expect(LoadWholeRules.missing(look())).to.equal(nil)
			for _, key in { "saved", "started", "sent", "loaded", "pictures", "menu" } do
				expect(LoadWholeRules.missing(look({ [key] = false }))).to.be.ok()
			end
		end)

		it(
			"holds a first join only for the save, the controllers and the server's sends",
			function()
				local rest = { first = true, loaded = false, pictures = false, menu = false }
				expect(LoadWholeRules.missing(look(rest))).to.equal(nil)
				for _, key in { "saved", "started", "sent" } do
					expect(LoadWholeRules.missing(look({ first = true, [key] = false }))).to.be.ok()
				end
			end
		)

		it(
			"(introWait, issue 5062) holds a first join for the game too, and not for ever",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[LoadWholeRules.FIRST_FLAG]).to.equal(true)
				local rest = { first = true, loaded = false, pictures = false, menu = false }
				expect(LoadWholeRules.missing(look(rest), true)).to.equal("game")
				rest.loaded = true
				expect(LoadWholeRules.missing(look(rest), true)).to.equal(nil)
				expect(LoadWholeRules.firstOver(nil)).to.equal(false)
				expect(LoadWholeRules.firstOver(LoadWholeRules.FIRST_MOST - 0.1)).to.equal(false)
				expect(LoadWholeRules.firstOver(LoadWholeRules.FIRST_MOST)).to.equal(true)
				expect(LoadWholeRules.FIRST_MOST < LoadWholeRules.MOST_SECONDS).to.equal(true)
			end
		)

		it("does not wait for menu buttons a player does not have yet", function()
			expect(LoadWholeRules.menuIn(false, false)).to.equal(true)
			expect(LoadWholeRules.menuIn(nil, false)).to.equal(true)
			expect(LoadWholeRules.menuIn(true, false)).to.equal(false)
			expect(LoadWholeRules.menuIn(true, true)).to.equal(true)
		end)

		it("ends the wait in time, and a frozen frame does not use it up", function()
			expect(LoadWholeRules.waited(0, 20)).to.equal(LoadWholeRules.FRAME_MOST)
			expect(LoadWholeRules.waited(1, 0 / 0)).to.equal(1)
			expect(LoadWholeRules.over(LoadWholeRules.MOST_SECONDS - 0.1)).to.equal(false)
			expect(LoadWholeRules.over(LoadWholeRules.MOST_SECONDS)).to.equal(true)
		end)

		it("stays under 100 until everything has been in for SETTLE", function()
			local percent = LoadingScreenRules.wholePercent
			expect(percent(0, nil, false)).to.equal(0)
			expect(percent(60, nil, false) < 100).to.equal(true) -- a save that took a minute ends nothing
			expect(percent(5, nil, false) >= 90).to.equal(true)
			expect(percent(60, 0, false) < 100).to.equal(true)
			expect(percent(60, LoadWholeRules.SETTLE, false)).to.equal(100)
			expect(percent(0.5, 5, false) <= 50).to.equal(true)
			expect(percent(3, nil, true)).to.equal(100)
		end)
	end)
end
