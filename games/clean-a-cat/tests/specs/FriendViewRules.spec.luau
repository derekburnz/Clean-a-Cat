--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FriendViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FriendViewRules"))

return function()
	describe("FriendViewRules.chipText", function()
		it("shows nothing with no friends or no count", function()
			expect(FriendViewRules.chipText(nil)).to.equal(nil)
			expect(FriendViewRules.chipText(0)).to.equal(nil)
			expect(FriendViewRules.chipText(0 / 0)).to.equal(nil)
			expect(FriendViewRules.chipText("2")).to.equal(nil)
		end)

		it("says the friends and the bonus, held at 30%", function()
			expect(FriendViewRules.chipText(1)).to.equal("1 friend · +10%")
			expect(FriendViewRules.chipText(2)).to.equal("2 friends · +20%")
			expect(FriendViewRules.chipText(5)).to.equal("5 friends · +30%")
		end)
	end)

	-- Switch hudPolish (issue 2310): the chip is a picture and the bonus alone.
	describe("FriendViewRules.shortText", function()
		it("is the bonus alone, or what one friend gives while inviting", function()
			expect(FriendViewRules.shortText(2, false)).to.equal("+20%")
			expect(FriendViewRules.shortText(9, true)).to.equal("+30%")
			expect(FriendViewRules.shortText(0, true)).to.equal("+10%")
		end)

		it("shows nothing where the long words show nothing", function()
			expect(FriendViewRules.shortText(0, false)).to.equal(nil)
			expect(FriendViewRules.shortText(nil, true)).to.equal(nil)
			expect(FriendViewRules.shortText("2", true)).to.equal(nil)
		end)
	end)

	-- Switch inviteTop (issue 3290): the invite is a round icon in the top bar's row.
	describe("FriendViewRules top row invite", function()
		it("is a switch that is off by default", function()
			local LiveFlags =
				require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
			expect(LiveFlags.OFF_BY_DEFAULT[FriendViewRules.TOP_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FriendViewRules.TOP_FLAG) ~= nil).to.equal(true)
		end)

		it("hints the ask with what one friend gives, then the friends here", function()
			expect(FriendViewRules.topSays(0)).to.equal("Invite a friend · +10%")
			expect(FriendViewRules.topSays(2)).to.equal("Invite friends · 2 friends · +20%")
		end)

		it("always has a hint, even with no count", function()
			expect(FriendViewRules.topSays(nil)).to.equal("Invite friends")
			expect(FriendViewRules.topSays("2")).to.equal("Invite friends")
		end)
	end)

	-- Switch inviteChip (issue 1776): the chip is the invite button.
	describe("FriendViewRules invite chip", function()
		local Shared = ReplicatedStorage:WaitForChild("Shared")
		local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
		local function on(flag: string): boolean
			return flag == FriendViewRules.INVITE_FLAG
		end
		local function off(_flag: string): boolean
			return false
		end

		it("is a switch that is off by default, with a report remote", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FriendViewRules.INVITE_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FriendViewRules.INVITE_FLAG) ~= nil).to.equal(true)
			local Remotes = require(Shared:WaitForChild("Remotes"))
			expect(table.find(Remotes.ClientToServer, FriendViewRules.INVITE_REMOTE) ~= nil).to.equal(
				true
			)
		end)

		it("reads the count: none is 0, and no count while the bonus is off", function()
			expect(FriendViewRules.count(0)).to.equal(0)
			expect(FriendViewRules.count(2.9)).to.equal(2)
			expect(FriendViewRules.count(nil)).to.equal(nil)
			expect(FriendViewRules.count(-1)).to.equal(nil)
			expect(FriendViewRules.count(0 / 0)).to.equal(nil)
			expect(FriendViewRules.count(math.huge)).to.equal(nil)
			expect(FriendViewRules.count("2")).to.equal(nil)
		end)

		it("is the invite button only when all four hold", function()
			expect(FriendViewRules.invites(0, true, true, on)).to.equal(true)
			expect(FriendViewRules.invites(2, true, true, on)).to.equal(true)
			expect(FriendViewRules.invites(0, true, true, off)).to.equal(false) -- the switch
			expect(FriendViewRules.invites(0, false, true, on)).to.equal(false) -- Roblox would not let them invite
			expect(FriendViewRules.invites(0, true, false, on)).to.equal(false) -- still the first session's tutorial
			expect(FriendViewRules.invites(nil, true, true, on)).to.equal(false) -- no friend bonus to promise
		end)

		it("asks with what one friend gives, and shows the friends once they are here", function()
			expect(FriendViewRules.inviteText(0)).to.equal("Invite a friend · +10%")
			expect(FriendViewRules.inviteText(1)).to.equal("1 friend · +10%")
			expect(FriendViewRules.inviteText(3)).to.equal("3 friends · +30%")
			expect(FriendViewRules.inviteText(nil)).to.equal(nil)
		end)

		it("pops only when the count goes up", function()
			expect(FriendViewRules.joined(0, 1)).to.equal(true)
			expect(FriendViewRules.joined(1, 3)).to.equal(true)
			expect(FriendViewRules.joined(2, 2)).to.equal(false)
			expect(FriendViewRules.joined(2, 1)).to.equal(false)
			expect(FriendViewRules.joined(nil, 2)).to.equal(false) -- the first read on join is not a friend joining
			expect(FriendViewRules.joined(1, nil)).to.equal(false)
		end)
	end)
end
