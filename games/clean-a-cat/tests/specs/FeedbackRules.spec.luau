--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

return function()
	describe("FeedbackRules", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(table.find(LiveFlags.KEYS, FeedbackRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, FeedbackRules.REMOTE)).to.be.ok()
		end)

		it("keys each day in UTC", function()
			expect(FeedbackRules.dayKey(0)).to.equal("1970-01-01")
			expect(FeedbackRules.dayKey(86400 * 365)).to.equal("1971-01-01")
		end)

		it("takes a short note, trimmed, and drops anything else", function()
			expect(FeedbackRules.cleanNote("  more cats please ")).to.equal("more cats please")
			expect(FeedbackRules.cleanNote("   ")).to.equal(nil)
			expect(FeedbackRules.cleanNote(nil)).to.equal(nil)
			expect(FeedbackRules.cleanNote(42)).to.equal(nil)
			expect(FeedbackRules.cleanNote(string.rep("a", FeedbackRules.NOTE_MAX))).to.be.ok()
			expect(FeedbackRules.cleanNote(string.rep("a", FeedbackRules.NOTE_MAX + 1))).to.equal(
				nil
			)
			expect(FeedbackRules.cleanNote("\255\254")).to.equal(nil)
		end)

		it("takes a longer text with feedbackText (issue 5033)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.TEXT_FLAG]).to.equal(true)
			local function on(key: string): boolean
				return key == FeedbackRules.TEXT_FLAG
			end
			local function off(_key: string): boolean
				return false
			end
			expect(FeedbackRules.noteMax(off)).to.equal(FeedbackRules.NOTE_MAX)
			expect(FeedbackRules.noteMax(on)).to.equal(FeedbackRules.TEXT_MAX)
			local long = string.rep("a", FeedbackRules.TEXT_MAX)
			expect(FeedbackRules.cleanNote(long, FeedbackRules.TEXT_MAX)).to.equal(long)
			expect(FeedbackRules.cleanNote(long .. "a", FeedbackRules.TEXT_MAX)).to.equal(nil)
			expect(FeedbackRules.cleanNote(long)).to.equal(nil)
			expect(table.find(FeedbackRules.CHOICES, FeedbackRules.NO_CHOICE)).to.equal(nil)
			expect(string.match(FeedbackRules.NO_CHOICE, "^[a-z_]+$")).to.be.ok()
		end)

		it("keeps the line being typed above a phone's keyboard (issue 5033)", function()
			local seen = FeedbackRules.seenAbove
			expect(seen(100, 90, nil, 30)).to.equal(90) -- no keyboard
			expect(seen(100, 90, 300, 30)).to.equal(90) -- a keyboard below the box
			expect(seen(100, 90, 160, 30)).to.equal(60) -- a third behind it
			expect(seen(100, 90, 90, 30)).to.equal(30) -- all behind it: one line's room is kept
			expect(seen(100, 20, 90, 30)).to.equal(20)
		end)

		it("keeps a filtered note only when something is left", function()
			expect(FeedbackRules.kept("I love Suds")).to.equal("I love Suds")
			expect(FeedbackRules.kept("#### ##")).to.equal(nil)
			expect(FeedbackRules.kept(nil)).to.equal(nil)
		end)

		it("says why a typed text was not kept (issue 4710, feedbackNoteKept)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.KEPT_FLAG]).to.equal(true)
			local function check(filtered: string?, note: string?, lost: string?)
				local gotNote, gotLost = FeedbackRules.read(filtered)
				expect(gotNote).to.equal(note)
				expect(gotLost).to.equal(lost)
			end
			check("I love Suds", "I love Suds", nil)
			check("I love ####", "I love ####", nil)
			check("", nil, "empty")
			check("  ", nil, "empty")
			check("#### ##", nil, "hidden")
			check(nil, nil, "error")
			local entry = FeedbackRules.entry("idea", nil, 5, 7, nil, "empty")
			expect(entry.noteLost).to.equal("empty")
			expect(entry.note).to.equal(nil)
			expect(FeedbackRules.entry("idea", nil, 5, 7, nil).noteLost).to.equal(nil)
		end)

		it("adds to the day up to its cap and starts a broken day again", function()
			local entry: FeedbackRules.Entry =
				{ choice = "love", note = nil, at = 1, placeVersion = 7 }
			local list, added = FeedbackRules.append(nil, entry)
			expect(added).to.equal(true)
			expect(#list).to.equal(1)
			local again = FeedbackRules.append("broken", entry)
			expect(#again).to.equal(1)
			local full = {}
			for i = 1, FeedbackRules.DAY_CAP do
				full[i] = entry
			end
			local same, more = FeedbackRules.append(full, entry)
			expect(more).to.equal(false)
			expect(#same).to.equal(FeedbackRules.DAY_CAP)
		end)

		it("keeps who sent it only when given the sender (feedbackSender)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.SENDER_FLAG]).to.equal(true)
			local plain = FeedbackRules.entry("bug", "stuck", 5, 7, nil)
			expect(plain.choice).to.equal("bug")
			expect(plain.note).to.equal("stuck")
			expect(plain.at).to.equal(5)
			expect(plain.placeVersion).to.equal(7)
			expect(plain.name).to.equal(nil)
			expect(plain.userId).to.equal(nil)
			local named =
				FeedbackRules.entry("idea", nil, 5, 7, { Name = "TestPlayer", UserId = 1 })
			expect(named.name).to.equal("TestPlayer")
			expect(named.userId).to.equal(1)
			expect(named.note).to.equal(nil)
			-- an entry with no sender beside it stays as it was
			local list = FeedbackRules.append({ plain }, named)
			expect(#list).to.equal(2)
			expect(list[1].userId).to.equal(nil)
			expect(list[2].name).to.equal("TestPlayer")
		end)

		it("has the four choices, each a valid analytics field", function()
			expect(#FeedbackRules.CHOICES).to.equal(4)
			for _, choice in FeedbackRules.CHOICES do
				expect(string.match(choice, "^[a-z_]+$")).to.be.ok()
			end
		end)
	end)

	describe("the feedback mailbox (issue 2185, switch feedbackMailbox)", function()
		local function flags(...: string): (string) -> boolean
			local set: { [string]: boolean } = {}
			for _, key in { ... } do
				set[key] = true
			end
			return function(key: string): boolean
				return set[key] == true
			end
		end

		it("is off by default and names its station and prop", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.MAILBOX_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FeedbackRules.MAILBOX_FLAG) ~= nil).to.equal(true)
			expect(FeedbackRules.MAILBOX_NAME).to.equal("Town" .. FeedbackRules.MAILBOX_STATION)
		end)

		it("takes the spa stands and Settings' button away once it is on", function()
			local old = flags("feedback", "feedbackStand")
			expect(FeedbackRules.standOn(old)).to.equal(true)
			expect(FeedbackRules.settingsOn(old)).to.equal(true)
			expect(FeedbackRules.mailboxOn(old)).to.equal(false)
			local new = flags("feedback", "feedbackStand", "feedbackMailbox")
			expect(FeedbackRules.standOn(new)).to.equal(false)
			expect(FeedbackRules.settingsOn(new)).to.equal(false)
			expect(FeedbackRules.mailboxOn(new)).to.equal(true)
			-- no feedback, no mailbox
			expect(FeedbackRules.mailboxOn(flags("feedbackMailbox"))).to.equal(false)
		end)
	end)

	describe("the feedback stand (issue 1766, switch feedbackStand)", function()
		it("is off by default and names its model, spot and pad", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.STAND_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FeedbackRules.STAND_FLAG) ~= nil).to.equal(true)
			expect(FeedbackRules.STAND_ASSET).to.equal("CleanACat_Prop_FeedbackStand")
			expect(FeedbackRules.STAND_SPOT).to.equal("SpotFeedback")
			expect(FeedbackRules.STAND_PAD).to.equal("Pad")
		end)

		it(
			"opens the mailbox on walking up only with feedbackWalkUp on too (issue 2418)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[FeedbackRules.WALK_UP_FLAG]).to.equal(true)
				local function without(off: string): (string) -> boolean
					return function(key: string): boolean
						return key ~= off
					end
				end
				expect(FeedbackRules.walkUpOn(without("nothing"))).to.equal(true)
				expect(FeedbackRules.walkUpOn(without(FeedbackRules.WALK_UP_FLAG))).to.equal(false)
				expect(FeedbackRules.walkUpOn(without(FeedbackRules.MAILBOX_FLAG))).to.equal(false)
				expect(FeedbackRules.walkUpOn(without(FeedbackRules.FLAG))).to.equal(false)
			end
		)

		it("gives the cursor only to a keyboard player who stood still, once", function()
			local still = FeedbackRules.STILL_SECONDS
			expect(FeedbackRules.focusReady("KeyboardAndMouse", still, false)).to.equal(true)
			expect(FeedbackRules.focusReady("KeyboardAndMouse", still - 0.05, false)).to.equal(
				false
			) -- a held W
			expect(FeedbackRules.focusReady("KeyboardAndMouse", still, true)).to.equal(false)
			expect(FeedbackRules.focusReady("Touch", 10, false)).to.equal(false) -- no keyboard until a tap
			expect(FeedbackRules.focusReady("Gamepad", 10, false)).to.equal(false)
			expect(FeedbackRules.focusReady("KeyboardAndMouse", 0 / 0, false)).to.equal(false)
		end)
	end)
end
