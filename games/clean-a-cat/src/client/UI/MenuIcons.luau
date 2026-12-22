--!strict
-- MenuIcons (switch menuIcons, issue 2601; Derek 2026-12-09: "build is not that clear its builds and upgrades and coin
-- items make it something that can reflect all of those and change the icons for ui buttons where needed since a lot
-- of menus got merged"). With the switch on, a menu's HUD button, its round tab and its window's title band share one
-- word and one picture that say what the menu holds now:
--   Build  -> "Upgrade" (button) / "Upgrades" (title), the green up arrow with a star (TabUpgrades): the window holds
--            buildings, the tub, decor, tools, bows and coin items, so "make your spa better" and not a hammer. Its
--            own Upgrades tab reads "Tools" then (BuildTabRules.label), so two words never say the same.
--   Checkin -> "Daily" and the calendar everywhere: the top bar's Daily pill showed the calendar while the window it
--            opens showed a present (the Claim button's picture).
-- Switch buildName (issue 3939; Derek 2026-12-22: "maybe change upgrade icon/menu to be "build" becaues it fits more of
-- what it is now"), with menuIcons on: Build's button, tab and title all read "Build", with a house and a hammer in
-- front of it (Icons' BuildHouse) in place of the green arrow.
-- Off: every word and picture as before. Pictures only from Icons (the one place an id is set).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))

local MenuIcons = {}

MenuIcons.FLAG = "menuIcons"
MenuIcons.NAME_FLAG = "buildName"

export type Swap = { icon: string, caption: string, title: string }

-- by window name (UI registers each window under it)
MenuIcons.SWAPS = table.freeze({
	Build = table.freeze({ icon = "TabUpgrades", caption = "Upgrade", title = "Upgrades" }),
	Checkin = table.freeze({ icon = "Calendar", caption = "Daily", title = "Daily" }),
}) :: { [string]: Swap }

-- (buildName) Build's swap while that switch is on too
MenuIcons.BUILD =
	table.freeze({ icon = "BuildHouse", caption = "Build", title = "Build" }) :: Swap

-- The swap for `window` while the switch is on, else nil.
function MenuIcons.of(window: string): Swap?
	if not LiveFlags.isOn(MenuIcons.FLAG) then
		return nil
	end
	if window == "Build" and LiveFlags.isOn(MenuIcons.NAME_FLAG) then
		return MenuIcons.BUILD
	end
	return MenuIcons.SWAPS[window]
end

-- The picture for `window` (its button or tab): the swap's, or `default`.
function MenuIcons.icon(window: string, default: string): string
	local swap = MenuIcons.of(window)
	return if swap then swap.icon else default
end

type Dressable = { title: TextLabel, badge: Frame }

-- Sets a window's title and badge picture for the switch now: `title` and `badge` are its own when off. Call it each
-- time the window opens; it draws the picture again only when it changed.
function MenuIcons.dress(w: Dressable, window: string, title: string, badge: string)
	local swap = MenuIcons.of(window)
	w.title.Text = if swap then swap.title else title
	local want = if swap then swap.icon else badge
	local box = w.badge:FindFirstChild("IconBox") :: Frame?
	if box and box:GetAttribute("Drawn") ~= want then
		box:SetAttribute("Drawn", want)
		Icons.draw(want, box)
	end
end

return MenuIcons
