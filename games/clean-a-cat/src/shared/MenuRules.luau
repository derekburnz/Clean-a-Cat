--!strict
-- MenuRules: the switch menuOnly (issues 1028 and 1033, Derek's playtest of 2026-11-27: "too many options that can be
-- done in person that should be through menu" and "hiring sam pad shouldn't even exist"). With it on, a choice that
-- has a menu is made only in that menu, and the room keeps the prompts that are a physical act (picking up a cat, the
-- tub, the crate, the tip jar, the gift stand). Each part goes only while the window that takes over is on, so a
-- player is never left with no way to do it:
--
--   helpers   (helpersWindow) no hire pads, and no Hire or Takes prompt at a stand: hire and Takes in the Helpers
--             window; the server takes a hire from anywhere
--   build     (buildWindow) the Tools board and the builder board lose their Buy and Build prompts; a running
--             build keeps its own prompt (its countdown and Finish now) and the bell stays
--   queue     (counterLine) no Wash next prompts over the waiting customers: Take at the counter picks
--
-- A guide card whose "Show me" walked to one of those (BubbleRules) opens its window instead (windowFor).
-- With no pads, the HUD's Helpers button can't wait for the first hire: under `helpers` the server sets the Player
-- attribute HelpersOpen (OPEN_ATTRIBUTE) once the player has the coins for the cheapest helper not hired, for the
-- rest of the visit, and the button shows from then (helpersOpen).
-- Pure, so tests/specs/MenuRules.spec.luau covers it.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))

local MenuRules = {}

MenuRules.FLAG = "menuOnly"
MenuRules.HELPERS_FLAG = "helpersWindow" -- HelperViewRules.FLAG
MenuRules.BUILD_FLAG = "buildWindow" -- BuildViewRules.FLAG
MenuRules.QUEUE_FLAG = "counterLine" -- CounterRules.FLAG
MenuRules.FLAGS = table.freeze({
	MenuRules.FLAG,
	MenuRules.HELPERS_FLAG,
	MenuRules.BUILD_FLAG,
	MenuRules.QUEUE_FLAG,
})

MenuRules.OPEN_ATTRIBUTE = "HelpersOpen"

type IsOn = (flag: string) -> boolean

-- Helpers are hired and their Takes set in the Helpers window only.
function MenuRules.helpers(isOn: IsOn): boolean
	return isOn(MenuRules.FLAG) and isOn(MenuRules.HELPERS_FLAG)
end

-- Builds, tools and bows are bought in the Build window only.
function MenuRules.build(isOn: IsOn): boolean
	return isOn(MenuRules.FLAG) and isOn(MenuRules.BUILD_FLAG)
end

-- The next customer is picked with Take at the counter only.
function MenuRules.queue(isOn: IsOn): boolean
	return isOn(MenuRules.FLAG) and isOn(MenuRules.QUEUE_FLAG)
end

-- Whether the Helpers button opens now under `helpers`: the coins for `cheapest` (the lowest price of a helper not
-- hired, nil when none is left) are there. Once true the server keeps it for the visit, so it never flickers.
function MenuRules.helpersOpen(isOn: IsOn, coins: number, cheapest: number?): boolean
	return MenuRules.helpers(isOn) and cheapest ~= nil and coins >= cheapest
end

-- The guide cards (BubbleRules ids) whose "Show me" opens a window under menuOnly, and the window each opens.
MenuRules.CARD_WINDOWS = table.freeze({
	hireJo = "Helpers",
	newSoap = "Build",
	wetCat = "Build",
	build = "Build",
	longBuild = "Build",
	longBuildTub = "Build",
}) :: { [string]: string }

-- (switch showLit, issue 1811: "Show me points at nothing") The Build window's row each of those cards is about, as
-- { kind, id } (BuildViewRules rows). With the switch on, "Show me" opens the Build window on that row's tab with the
-- row lit in gold and scrolled into view, so the card points at one thing. The player still taps Buy or Build.
MenuRules.LIT_FLAG = "showLit"
MenuRules.CARD_ROWS = table.freeze({
	newSoap = table.freeze({ "tool", "BubbleSoap" }),
	wetCat = table.freeze({ "build", "Dryer" }),
	build = table.freeze({ "build", "BrushTable" }),
	longBuild = table.freeze({ "build", "VipRoom" }),
	longBuildTub = table.freeze({ "build", "ThirdTub" }),
}) :: { [string]: { string } }

-- The window guide card `id` opens instead of its floor trail, or nil when it keeps the trail.
function MenuRules.windowFor(id: string, isOn: IsOn): string?
	local window = MenuRules.CARD_WINDOWS[id]
	if window == "Helpers" and MenuRules.helpers(isOn) then
		return window
	elseif window == "Build" and MenuRules.build(isOn) then
		return window
	end
	return nil
end

-- (switch litShown, issue 1845: "Let's build" lit no row on dev) CARD_ROWS names the old stations, and with the tubs
-- in (tubBuilds and dirtLevels) BuildRules.shown takes the Brush Table and the Dryer out, so the window has no such
-- row. With the switch on, a card lights only a row the window has.
MenuRules.SHOWN_FLAG = "litShown"
local FIRST_CARD = "build" -- "Let's build": the card for the first build

-- The first build, the one "Let's build" is about: the Second Tub while the tubs are in, else the Brush Table.
-- BubbleController asks canBuild about this id to show the card, so the card and its lit row never differ.
function MenuRules.firstBuild(isOn: IsOn): string
	return if BuildRules.shown("SecondTub", isOn) then "SecondTub" else "BrushTable"
end

-- The row "Show me" lights for guide card `id`, or nil: only with showLit on and while the card opens Build.
-- With litShown on too, "Let's build" lights the first build as the switches make it, and a build the switches
-- have taken out gives no row, so "Show me" just opens the window.
function MenuRules.rowFor(id: string, isOn: IsOn): (string?, string?)
	local row = MenuRules.CARD_ROWS[id]
	if row == nil or not isOn(MenuRules.LIT_FLAG) or MenuRules.windowFor(id, isOn) ~= "Build" then
		return nil, nil
	end
	local kind, item = row[1], row[2]
	if kind == "build" and isOn(MenuRules.SHOWN_FLAG) then
		if id == FIRST_CARD then
			item = MenuRules.firstBuild(isOn)
		end
		if not BuildRules.shown(item, isOn) then
			return nil, nil
		end
	end
	return kind, item
end

return MenuRules
