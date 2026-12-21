--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))

return function()
	local raw = {
		{
			id = "wash5",
			text = "Wash 5 customer cats",
			goal = 5,
			progress = 5,
			coins = 50,
			weekly = false,
			done = true,
		},
		{
			id = "bow3",
			text = "Put a bow on 3 cats",
			goal = 3,
			progress = 1,
			coins = 40,
			weekly = false,
			done = false,
		},
		{
			id = "wStars20",
			text = "Get 3 stars on 20 cats",
			goal = 20,
			progress = 99,
			coins = 300,
			weekly = true,
			done = true,
		},
		{
			id = "wSpecial2",
			text = "Wash 2 special visitors' cats",
			goal = 2,
			progress = 1,
			coins = 300,
			weekly = true,
			done = false,
		},
		{ id = "bad", text = "No goal", goal = 0, progress = 0, coins = 1 },
		"junk",
	}

	describe("QuestViewRules.clean", function()
		it("keeps whole entries, drops broken ones and holds progress to the goal", function()
			local entries = QuestViewRules.clean(raw)
			expect(#entries).to.equal(4)
			expect(entries[3].progress).to.equal(20)
			expect(#QuestViewRules.clean(nil)).to.equal(0)
		end)
	end)

	describe("QuestViewRules view", function()
		it("splits today from this week in order", function()
			local daily, weekly = QuestViewRules.split(QuestViewRules.clean(raw))
			expect(#daily).to.equal(2)
			expect(#weekly).to.equal(2)
			expect(daily[1].id).to.equal("wash5")
			expect(weekly[2].id).to.equal("wSpecial2")
			expect(QuestViewRules.doneCount(weekly)).to.equal(1)
			expect(QuestViewRules.weekNote(weekly)).to.equal("Finish all 2 for a crate")
		end)

		it("draws each quest's icon, count and bar", function()
			local entries = QuestViewRules.clean(raw)
			expect(QuestViewRules.icon("wash5")).to.equal("Paw")
			expect(QuestViewRules.icon("bow3")).to.equal("Bow")
			expect(QuestViewRules.icon("wSpecial2")).to.equal("Sparkle")
			expect(QuestViewRules.icon("unknown")).to.equal("Star")
			expect(QuestViewRules.progressText(entries[2])).to.equal("1 / 3")
			expect(math.abs(QuestViewRules.fill(entries[2]) - 1 / 3) < 0.001).to.equal(true)
			expect(QuestViewRules.fill(entries[1])).to.equal(1)
		end)

		-- questPictures (issue 1718): a quest's own picture, or the icon it always drew
		local function all(_name: string): boolean
			return true
		end
		local function none(_name: string): boolean
			return false
		end

		it("keeps the old icons with questPictures off", function()
			expect(QuestViewRules.picture("wash5", false, all)).to.equal("Paw")
			expect(QuestViewRules.picture("bow3", false, all)).to.equal("Bow")
			expect(QuestViewRules.picture("wSpecial2", false, all)).to.equal("Sparkle")
			expect(QuestViewRules.picture("unknown", false, all)).to.equal("Star")
		end)

		it("draws each quest's own picture with questPictures on", function()
			expect(QuestViewRules.picture("wash5", true, all)).to.equal("QuestWash")
			expect(QuestViewRules.picture("bow3", true, all)).to.equal("QuestBow")
			expect(QuestViewRules.picture("wStars20", true, all)).to.equal("QuestStars")
			expect(QuestViewRules.picture("wSpecial2", true, all)).to.equal("QuestSpecial")
			expect(QuestViewRules.picture("unknown", true, all)).to.equal("Star")
		end)

		it("falls back to the old icon for a picture that cannot be drawn", function()
			expect(QuestViewRules.picture("wash5", true, none)).to.equal("Paw")
			expect(QuestViewRules.picture("wSpecial2", true, none)).to.equal("Sparkle")
			local asked: { string } = {}
			local function onlyBow(name: string): boolean
				table.insert(asked, name)
				return name == "QuestBow"
			end
			expect(QuestViewRules.picture("bow3", true, onlyBow)).to.equal("QuestBow")
			expect(QuestViewRules.picture("wash5", true, onlyBow)).to.equal("Paw")
			expect(table.concat(asked, ",")).to.equal("QuestBow,QuestWash")
		end)

		it("has a picture for every quest in the book", function()
			local QuestRules = require(Shared:WaitForChild("QuestRules"))
			local missing: { string } = {}
			for _, list in { QuestRules.DAILY, QuestRules.DAILY_MORE, QuestRules.WEEKLY } do
				for _, q in list do
					if QuestViewRules.PICTURES[q.counts] == nil then
						table.insert(missing, q.id)
					end
				end
			end
			expect(table.concat(missing, ", ")).to.equal("")
		end)

		it("never hurries the player", function()
			for _, line in
				{
					QuestViewRules.TODAY_NOTE,
					QuestViewRules.crateLine(true),
					QuestViewRules.crateLine(false),
				}
			do
				local low = string.lower(line)
				expect(string.find(low, "hurry", 1, true)).to.equal(nil)
				expect(string.find(low, "lose", 1, true)).to.equal(nil)
			end
		end)
	end)
	describe("QuestViewRules.tracker", function()
		local function entry(id: string, weekly: boolean, done: boolean): QuestViewRules.Entry
			return {
				id = id,
				text = id,
				goal = 2,
				progress = if done then 2 else 0,
				coins = 5,
				weekly = weekly,
				done = done,
			}
		end

		it("shows nothing while the book has no quests", function()
			expect(QuestViewRules.tracker({}).mode).to.equal("none")
		end)

		it("lists today's quests, done ones included, while any is open", function()
			local view = QuestViewRules.tracker({
				entry("a", false, true),
				entry("b", false, false),
				entry("w", true, false),
			})
			expect(view.mode).to.equal("daily")
			expect(#view.lines).to.equal(2)
			expect(view.title).to.equal(QuestViewRules.TRACKER_TODAY)
		end)

		it("moves to this week's quests once every daily one is paid", function()
			local view = QuestViewRules.tracker({
				entry("a", false, true),
				entry("b", false, true),
				entry("w", true, false),
				entry("v", true, true),
			})
			expect(view.mode).to.equal("weekly")
			expect(#view.lines).to.equal(2)
			expect(view.title).to.equal(QuestViewRules.TRACKER_WEEK)
		end)

		it("reads Come back tomorrow when dailies and weeklies are all paid", function()
			local view = QuestViewRules.tracker({ entry("a", false, true), entry("w", true, true) })
			expect(view.mode).to.equal("rest")
			expect(view.title).to.equal("Come back tomorrow")
			expect(#view.lines).to.equal(0)
		end)
	end)
end
