--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Audio = Client:WaitForChild("Audio")
	local Playlist = require(Audio:WaitForChild("Playlist")) :: any
	local Cues = require(Audio:WaitForChild("Cues")) :: any

	local function all(_id: string): boolean
		return true
	end
	local function spaOnly(id: string): boolean
		return id == "spaMusicA" or id == "spaMusicB"
	end

	describe("Playlist tables", function()
		it("has a cue for every song and every list entry", function()
			for _, track in Playlist.TRACKS do
				expect(Cues[track.id] ~= nil).to.equal(true)
				expect(Cues[track.id].group).to.equal("Music")
			end
			for _, list in Playlist.LISTS do
				for _, id in list do
					expect(Playlist.isTrack(id)).to.equal(true)
				end
			end
		end)
	end)

	describe("Playlist.washPlays", function()
		it("plays the wash song only during a wash and only once it is uploaded", function()
			expect(Cues[Playlist.WASH_TRACK].group).to.equal("Music")
			expect(Playlist.isTrack(Playlist.WASH_TRACK)).to.equal(false)
			expect(Playlist.washPlays(true, true, nil, all)).to.equal(true)
			expect(Playlist.washPlays(false, true, nil, all)).to.equal(false)
			expect(Playlist.washPlays(true, true, nil, spaOnly)).to.equal(false)
		end)
		it("keeps a song the player picked", function()
			expect(Playlist.washPlays(true, false, "xmasBells", all)).to.equal(false)
			expect(Playlist.washPlays(true, false, nil, all)).to.equal(true)
		end)
	end)

	describe("Playlist.listFor", function()
		it(
			"plays the Christmas songs outside only with the switch on and songs uploaded",
			function()
				expect(Playlist.listFor("outdoor", true, all)).to.equal(Playlist.LISTS.outdoor)
				expect(Playlist.listFor("outdoor", false, all)).to.equal(Playlist.LISTS.spa)
				expect(Playlist.listFor("outdoor", true, spaOnly)).to.equal(Playlist.LISTS.spa)
				expect(Playlist.listFor("spa", true, all)).to.equal(Playlist.LISTS.spa)
			end
		)
		it("mixes two soft carols into the spa list in the holiday season", function()
			expect(Playlist.spaList(false)).to.equal(Playlist.LISTS.spa)
			expect(Playlist.spaList(nil)).to.equal(Playlist.LISTS.spa)
			expect(Playlist.spaList(true)).to.equal(Playlist.LISTS.spaXmas)
			expect(Playlist.listFor("spa", true, all, true)).to.equal(Playlist.LISTS.spaXmas)
			expect(Playlist.listFor("outdoor", false, all, true)).to.equal(Playlist.LISTS.spaXmas)
			expect(Playlist.listFor("outdoor", true, all, true)).to.equal(Playlist.LISTS.outdoor)
			local list = Playlist.LISTS.spaXmas
			expect(table.find(list, "spaMusicA") ~= nil).to.equal(true)
			expect(table.find(list, "spaMusicB") ~= nil).to.equal(true)
			expect(table.find(list, "xmasNight") ~= nil).to.equal(true)
			expect(table.find(list, "xmasWish") ~= nil).to.equal(true)
		end)
	end)

	describe("Playlist.shuffleNext", function()
		it("never repeats the song that just played while another can play", function()
			local list = Playlist.LISTS.outdoor
			for k = 0, 10 do
				local roll = k / 10
				expect(Playlist.shuffleNext(list, "xmasBells", roll, all) ~= "xmasBells").to.equal(
					true
				)
			end
		end)

		it("reaches every other song across the rolls", function()
			local seen = {}
			for k = 0, 99 do
				local id = Playlist.shuffleNext(Playlist.LISTS.outdoor, "xmasWish", k / 100, all)
				seen[id] = true
			end
			expect(seen.xmasBells and seen.xmasHalls and seen.xmasNight).to.equal(true)
			expect(seen.xmasWish).to.equal(nil)
		end)

		it("plays the only song again, and nothing when none is uploaded", function()
			local only = function(id: string): boolean
				return id == "spaMusicA"
			end
			expect(Playlist.shuffleNext(Playlist.LISTS.spa, "spaMusicA", 0.9, only)).to.equal(
				"spaMusicA"
			)
			expect(Playlist.shuffleNext(Playlist.LISTS.outdoor, nil, 0.5, spaOnly)).to.equal(nil)
		end)
	end)

	describe("Playlist.stepNext", function()
		it("steps through the list in order, skipping songs not uploaded, and wraps", function()
			expect(Playlist.stepNext(nil, all)).to.equal("spaMusicA")
			expect(Playlist.stepNext("spaMusicA", all)).to.equal("spaMusicB")
			expect(Playlist.stepNext("spaMusicB", all)).to.equal("xmasBells")
			expect(Playlist.stepNext("xmasNight", all)).to.equal("spaMusicA")
			expect(Playlist.stepNext("spaMusicB", spaOnly)).to.equal("spaMusicA")
		end)
	end)

	describe("Playlist.isTrack", function()
		it("accepts only known song ids", function()
			expect(Playlist.isTrack("xmasNight")).to.equal(true)
			expect(Playlist.isTrack("bubblePop")).to.equal(false)
			expect(Playlist.isTrack(5)).to.equal(false)
		end)
	end)

	describe("Playlist.settle", function()
		it("follows a new place only once it has held long enough", function()
			local zone, since = Playlist.settle("spa", "outdoor", nil, 10, 1.5)
			expect(zone).to.equal("spa")
			expect(since).to.equal(10)
			zone, since = Playlist.settle(zone, "outdoor", since, 11, 1.5)
			expect(zone).to.equal("spa")
			zone, since = Playlist.settle(zone, "outdoor", since, 11.5, 1.5)
			expect(zone).to.equal("outdoor")
			expect(since).to.equal(nil)
		end)

		it("forgets a short trip under an awning", function()
			local zone, since = Playlist.settle("outdoor", "spa", nil, 0, 1.5)
			zone, since = Playlist.settle(zone, "outdoor", since, 1, 1.5)
			expect(zone).to.equal("outdoor")
			expect(since).to.equal(nil)
		end)
	end)
end
