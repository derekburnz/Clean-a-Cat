--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))

return function()
	describe("tabs", function()
		it("shows only Today and This week with the switch off", function()
			local tabs = QuestTabsViewRules.tabs(false, true, true, true)
			expect(#tabs).to.equal(2)
			expect(tabs[1]).to.equal("today")
			expect(tabs[2]).to.equal("week")
		end)

		it("adds Awards and Pass in that order with the switch on", function()
			local tabs = QuestTabsViewRules.tabs(true, true, true, true)
			expect(#tabs).to.equal(4)
			expect(tabs[3]).to.equal("awards")
			expect(tabs[4]).to.equal("pass")
		end)

		it("leaves out Awards with no tracks and Pass between seasons", function()
			local tabs = QuestTabsViewRules.tabs(true, false, false, true)
			expect(#tabs).to.equal(2)
			expect(tabs[1]).to.equal("today")
			expect(tabs[2]).to.equal("pass")
			expect(#QuestTabsViewRules.tabs(true, true, false, false)).to.equal(2)
		end)

		it("(passButton) leaves out Pass while the pass has its own top bar button", function()
			local tabs = QuestTabsViewRules.tabs(true, true, true, true, true)
			expect(#tabs).to.equal(3)
			expect(tabs[3]).to.equal("awards")
			for _, key in tabs do
				expect(key).never.to.equal("pass")
			end
			expect(#QuestTabsViewRules.tabs(true, true, true, true, false)).to.equal(4)
			expect(QuestTabsViewRules.PASS_BUTTON).to.equal("passButton")
		end)

		it("falls back to the first tab when the one picked is gone", function()
			local tabs = QuestTabsViewRules.tabs(true, true, false, false)
			expect(QuestTabsViewRules.pick(tabs, "pass")).to.equal("today")
			expect(QuestTabsViewRules.pick(tabs, "week")).to.equal("week")
		end)
	end)

	describe("clean", function()
		it("keeps good tracks and titles and drops bad ones", function()
			local awards = QuestTabsViewRules.clean({
				tracks = {
					{
						id = "wash",
						name = "Cat Washer",
						icon = "Paw",
						count = 12,
						target = 50,
						stars = 1,
						tiers = 4,
						reward = "200 coins",
						title = "Rookie Washer",
					},
					{ id = "bad", name = "No tiers", count = 1, target = 2, stars = 0, tiers = 0 },
					{ name = "No id", tiers = 3 },
					"not a table",
					{
						id = "huge",
						name = "Huge",
						count = -5,
						target = 0,
						stars = 99,
						tiers = 40,
						ready = true,
					},
				},
				titles = {
					{
						id = "rookie",
						name = "Rookie Washer",
						owned = true,
						worn = true,
						bonus = "+5% tips",
					},
					{
						id = "pro",
						name = "Pro Washer",
						owned = false,
						worn = true,
						from = "Cat Washer",
					},
					{ id = 7, name = "Bad" },
				},
			})
			expect(#awards.tracks).to.equal(2)
			local wash = awards.tracks[1]
			expect(wash.icon).to.equal("Paw")
			expect(wash.ready).to.equal(false)
			local huge = awards.tracks[2]
			expect(huge.tiers).to.equal(QuestTabsViewRules.MAX_STARS)
			expect(huge.stars).to.equal(QuestTabsViewRules.MAX_STARS)
			expect(huge.count).to.equal(0)
			expect(huge.target).to.equal(1)
			expect(huge.icon).to.equal("Star")
			expect(#awards.titles).to.equal(2)
			expect(awards.titles[1].worn).to.equal(true)
			-- a title not owned is never worn
			expect(awards.titles[2].worn).to.equal(false)
			expect(awards.titles[2].icon).to.equal("Crown")
		end)

		it("reads the achievements remote's rows and titles (issue 2184)", function()
			local awards = QuestTabsViewRules.clean({
				rows = {
					{
						key = "wash",
						icon = "Paw",
						text = "Wash cats",
						tier = 7,
						count = 130,
						target = 200,
						from = 100,
						ready = false,
						done = false,
						coins = 500,
						crate = true,
					},
					{
						key = "stars",
						icon = "Star",
						text = "Five star washes",
						tier = 2,
						count = 50,
						target = 50,
						from = 10,
						ready = true,
						done = false,
						coins = 120,
					},
					{
						key = "max",
						icon = "Coins",
						text = "Earn coins",
						tier = 20,
						count = 9,
						target = 9,
						from = 9,
						done = true,
					},
					{ text = "No key" },
				},
				titleEntries = {
					{
						key = "t1",
						name = "Rookie",
						icon = "Bolt",
						trackIcon = "Paw",
						tier = 1,
						owned = true,
						worn = false,
						owns = 2,
						wears = 5,
					},
					{ key = "t2", name = "Pro", trackIcon = "Paw", tier = 2, owned = false },
				},
			})
			expect(#awards.tracks).to.equal(3)
			local wash = awards.tracks[1]
			expect(wash.id).to.equal("wash")
			expect(wash.name).to.equal("Wash cats")
			expect(wash.stars).to.equal(2) -- 7 claimed: a full round of five and two
			expect(wash.tiers).to.equal(QuestTabsViewRules.ROUND)
			expect(QuestTabsViewRules.fill(wash)).to.be.near(0.3)
			expect(QuestTabsViewRules.nextLine(wash)).to.equal("Next star: 500 coins + crate")
			expect(awards.tracks[2].ready).to.equal(true)
			expect(QuestTabsViewRules.full(awards.tracks[3])).to.equal(true)
			expect(awards.tracks[3].stars).to.equal(QuestTabsViewRules.ROUND)
			expect(#awards.titles).to.equal(2)
			expect(awards.titles[1].icon).to.equal("Bolt")
			expect(QuestTabsViewRules.titleLine(awards.titles[1])).to.equal("+2% owned, +5% worn")
			expect(awards.titles[2].icon).to.equal("Paw")
			expect(QuestTabsViewRules.titleLine(awards.titles[2])).to.equal("Win more stars")
		end)

		it("reads nil or junk as no awards", function()
			expect(#QuestTabsViewRules.clean(nil).tracks).to.equal(0)
			expect(#QuestTabsViewRules.clean({ tracks = 5 }).tracks).to.equal(0)
		end)
	end)

	describe("track words", function()
		local function track(overrides: { [string]: any }): QuestTabsViewRules.Track
			local t: { [string]: any } = {
				id = "wash",
				name = "Cat Washer",
				icon = "Paw",
				count = 12,
				target = 50,
				stars = 1,
				tiers = 4,
				reward = "200 coins",
				title = "Rookie Washer",
				ready = false,
				start = 0,
				done = false,
			}
			for key, value in overrides do
				t[key] = value
			end
			return t :: any
		end

		it("says the next star's reward and title", function()
			local t = track({})
			expect(QuestTabsViewRules.nextLine(t)).to.equal(
				'Next star: 200 coins + title "Rookie Washer"'
			)
			expect(QuestTabsViewRules.countText(t)).to.equal("12 / 50")
			expect(QuestTabsViewRules.fill(t)).to.be.near(12 / 50)
		end)

		it("leaves out what the next star does not give", function()
			expect(QuestTabsViewRules.nextLine(track({ title = false }))).to.equal(
				"Next star: 200 coins"
			)
		end)

		it("fills the bar while a star waits and when every star is won", function()
			expect(QuestTabsViewRules.fill(track({ ready = true, count = 60 }))).to.equal(1)
			local full = track({ stars = 4, count = 900, target = 1000 })
			expect(QuestTabsViewRules.full(full)).to.equal(true)
			expect(QuestTabsViewRules.fill(full)).to.equal(1)
			expect(QuestTabsViewRules.countText(full)).to.equal("1000 / 1000")
			expect(QuestTabsViewRules.nextLine(full)).to.equal("Every star won!")
		end)

		it("counts the stars waiting", function()
			local awards = {
				tracks = { track({ ready = true }), track({}), track({ ready = true }) },
				titles = {},
			}
			expect(QuestTabsViewRules.waiting(awards)).to.equal(2)
		end)
	end)

	describe("titles", function()
		it("says the bonus when owned and the track when not", function()
			local owned: QuestTabsViewRules.Title = {
				id = "a",
				name = "A",
				icon = "Paw",
				owned = true,
				worn = false,
				bonus = "+5% tips",
			}
			local shut: QuestTabsViewRules.Title = {
				id = "b",
				name = "B",
				icon = "Paw",
				owned = false,
				worn = false,
				from = "Cat Washer",
			}
			expect(QuestTabsViewRules.titleLine(owned)).to.equal("+5% tips")
			expect(QuestTabsViewRules.titleLine(shut)).to.equal("From Cat Washer")
			shut.from = nil
			expect(QuestTabsViewRules.titleLine(shut)).to.equal("Win more stars")
		end)
	end)

	describe("pass card", function()
		it("shows the level, bar, days and the next level", function()
			local season = CatPassRules.SEASONS[1]
			local now = season.startsAt + 3600
			local pass = CatPassRules.clean(nil)
			CatPassRules.roll(pass, now)
			pass.points = CatPassRules.LEVEL_POINTS * 2 + 40
			local state = CatPassRules.state(pass, season, now, true)
			local card = QuestTabsViewRules.passCard(state)
			expect(card.level).to.equal("Level 2")
			expect(card.points).to.equal("40 / 100")
			expect(card.next).to.equal(state.level + 1)
			expect(card.free).to.be.ok()
			expect(card.paid).to.be.ok()
			expect(card.waiting).to.equal(2) -- the two free rewards reached and not claimed; the paid row is not bought
		end)

		it("caps the dot at 9+", function()
			expect(QuestTabsViewRules.dotText(3)).to.equal("3")
			expect(QuestTabsViewRules.dotText(12)).to.equal("9+")
		end)
	end)
	describe("readyFirst (issue 2735)", function()
		it("puts tracks with a star to claim first and keeps each group's order", function()
			local function track(id: string, ready: boolean): any
				return {
					id = id,
					name = id,
					icon = "Star",
					stars = 1,
					tiers = 3,
					ready = ready,
					done = false,
				}
			end
			local out = QuestTabsViewRules.readyFirst({
				track("a", false),
				track("b", true),
				track("c", false),
				track("d", true),
			})
			local ids = {}
			for _, t in out do
				table.insert(ids, t.id)
			end
			expect(table.concat(ids, ",")).to.equal("b,d,a,c")
			expect(#QuestTabsViewRules.readyFirst({})).to.equal(0)
		end)
	end)
	describe("titlesTab (issue 5220)", function()
		local TitleRules = require(Shared.TitleRules)
		local isOn = function()
			return true
		end
		local function awards(washStars: number, worn: string?)
			local entries = {}
			for _, t in TitleRules.TITLES do
				table.insert(entries, {
					key = t.key,
					name = t.name,
					owned = t.track == "wash" and washStars >= t.tier,
					worn = t.key == worn,
				})
			end
			return QuestTabsViewRules.clean({
				rows = {
					{
						key = "wash",
						text = "Wash cats",
						icon = "Sponge",
						tier = washStars,
						target = 9,
					},
					{ key = "crates", text = "Open crates", icon = "Crate", tier = 1, target = 9 },
				},
				titleEntries = entries,
			})
		end

		it("puts Titles after the achievements, only when they have their own tab", function()
			local tabs = QuestTabsViewRules.tabs(true, true, true, true, true, true)
			expect(#tabs).to.equal(4)
			expect(tabs[3]).to.equal("awards")
			expect(tabs[4]).to.equal("titles")
			expect(#QuestTabsViewRules.tabs(true, true, true, true, true)).to.equal(3)
			expect(#QuestTabsViewRules.tabs(false, true, true, true, true, true)).to.equal(2)
		end)

		it("lists the owned titles first, then only the next one of each achievement", function()
			local list = QuestTabsViewRules.titleList(awards(6, "wash3"))
			expect(#list.owned).to.equal(2)
			expect(list.owned[1].name).to.equal("Suds Helper")
			expect(list.owned[1].line).to.equal("+3% faster wash")
			expect(list.owned[1].worn).to.equal(true)
			expect(list.owned[2].worn).to.equal(false)
			expect(#list.next).to.equal(2)
			expect(list.next[1].name).to.equal("Suds Legend")
			expect(list.next[1].stars).to.equal("6/7") -- past a round of five
			expect(list.next[1].icon).to.equal("Sponge") -- the achievement that gives it
			expect(list.next[2].stars).to.equal("1/3")
			expect(list.total).to.equal(6)
		end)

		it("has no next title for an achievement with all three", function()
			local list = QuestTabsViewRules.titleList(awards(7))
			expect(#list.owned).to.equal(3)
			expect(#list.next).to.equal(1)
		end)

		it("says what is worn, or how to get or wear one", function()
			local function say(stars: number, worn: string?): (string, string)
				return QuestTabsViewRules.wornWords(
					QuestTabsViewRules.titleList(awards(stars, worn))
				)
			end
			local name, line = say(6, "wash3")
			expect(name).to.equal("Suds Helper")
			expect(line).to.equal("+3% faster wash, on your spa sign")
			local _, off = say(6)
			expect(off).to.equal("Tap a title to wear it")
			local _, none = say(0)
			expect(none).never.to.equal(off)
		end)

		it("knows every title", function()
			local AchievementRules = require(Shared.AchievementRules)
			local rows = {}
			for _, t in AchievementRules.TRACKS do
				table.insert(rows, { key = t.key, text = t.key, tier = 0, target = 9 })
			end
			local entries = TitleRules.entries(AchievementRules.clean(nil), nil, isOn)
			local list = QuestTabsViewRules.titleList(
				QuestTabsViewRules.clean({ rows = rows, titleEntries = entries })
			)
			expect(list.total).to.equal(#TitleRules.TITLES)
			expect(#list.next).to.equal(#AchievementRules.TRACKS)
		end)
	end)
	describe("achieveLook (issue 5174)", function()
		it("keeps the prize's coins and crate for their pictures", function()
			local awards = QuestTabsViewRules.clean({
				rows = {
					{
						key = "coins",
						text = "Earn coins",
						tier = 4,
						count = 80197,
						target = 250000,
						from = 75000,
						coins = 500,
						crate = true,
						crateKind = "goldBubble",
					},
					{
						key = "wash",
						text = "Wash cats",
						target = 10,
						coins = 100,
						crateKind = "normal",
					},
				},
			})
			local first, second = awards.tracks[1], awards.tracks[2]
			expect(first.coins).to.equal(500)
			expect(first.crate).to.equal("goldBubble")
			expect(second.crate).to.equal(nil) -- no crate in this star
			expect(QuestTabsViewRules.countShort(first)).to.equal("80,197 / 250,000")
		end)

		it("gives every track a card colour that is not a state", function()
			local AchievementRules = require(Shared.AchievementRules)
			for _, t in AchievementRules.TRACKS do
				local face = QuestTabsViewRules.face(t.key)
				expect(face ~= "done" and face ~= "locked").to.equal(true)
			end
		end)
	end)
end
