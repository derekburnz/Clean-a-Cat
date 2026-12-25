--!strict
-- (issue 4394, switch soundTidy) other spas' helpers, the music on a join, the footsteps and Claim!'s one click.
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local AudioFolder = Client:WaitForChild("Audio")
	local SoundTidy = require(AudioFolder:WaitForChild("SoundTidy")) :: any
	local CueRules = require(AudioFolder:WaitForChild("CueRules")) :: any
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	local StarterRules = require(Shared:WaitForChild("StarterRules")) :: any

	describe("SoundTidy.musicReady", function()
		it("holds the music while a save with settings may still come", function()
			expect(SoundTidy.musicReady(true, false, nil, 0)).to.equal(false)
			expect(SoundTidy.musicReady(true, false, nil, SoundTidy.GIVE_UP - 1)).to.equal(false)
			expect(SoundTidy.musicReady(true, false, 0, 3)).to.equal(false)
		end)
		it("starts it once the saved settings are in or the player moved a slider", function()
			expect(SoundTidy.musicReady(true, true, nil, 0)).to.equal(true)
		end)
		it("starts it for a save that holds no settings", function()
			expect(SoundTidy.musicReady(true, false, SoundTidy.SAVE_GRACE, 3)).to.equal(true)
		end)
		it("never leaves the game silent", function()
			expect(SoundTidy.musicReady(true, false, nil, SoundTidy.GIVE_UP)).to.equal(true)
			expect(SoundTidy.musicReady(false, false, nil, 0)).to.equal(true)
		end)
		it("reads the attribute the server sets once the save is in", function()
			expect(StarterRules.VISITS_ATTRIBUTE).to.equal("Visits")
		end)
	end)

	describe("SoundTidy.hearsHelper", function()
		it("drops only other players' helpers, and only with the switch on", function()
			expect(SoundTidy.hearsHelper(true, false)).to.equal(false)
			expect(SoundTidy.hearsHelper(true, true)).to.equal(true)
			expect(SoundTidy.hearsHelper(false, false)).to.equal(true)
		end)
	end)

	describe("SoundTidy.claimClick", function()
		it("leaves one click on Claim!", function()
			expect(SoundTidy.claimClick(true, true)).to.equal(false)
			expect(SoundTidy.claimClick(true, false)).to.equal(true)
			expect(SoundTidy.claimClick(false, true)).to.equal(true)
		end)
	end)

	describe("SoundTidy.isCharacterSound", function()
		it("knows Roblox's own sounds in a character and nothing of ours", function()
			expect(SoundTidy.isCharacterSound("Running", "HumanoidRootPart")).to.equal(true)
			expect(SoundTidy.isCharacterSound("Landing", "HumanoidRootPart")).to.equal(true)
			expect(SoundTidy.isCharacterSound("Running", "SoundService")).to.equal(false)
			expect(SoundTidy.isCharacterSound("purr_1", "HumanoidRootPart")).to.equal(false)
			expect(SoundTidy.isCharacterSound("Running", nil)).to.equal(false)
		end)
		it("joins a group the Sounds slider moves", function()
			expect(CueRules.GROUP_VOLUME[SoundTidy.GROUP]).to.be.ok()
		end)
	end)

	describe("the switch", function()
		it("exists and is off by default", function()
			expect(table.find(LiveFlags.KEYS, SoundTidy.FLAG)).to.be.ok()
			expect(LiveFlags.isOn(SoundTidy.FLAG)).to.equal(false)
		end)
	end)
end
