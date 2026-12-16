--!strict
-- settingsEdges: (issue 3278, Derek's phone picture of 2026-12-16: "some of the ui is cut off on the sides and the
-- buttons for thing like shuffle are out of their bounds at least on mobile") on a phone the Settings window's rows
-- sit in a scrolling list (switch shortMenuFit) that cut the left column's card outlines and let the right column's
-- cards run under the scroll bar. With the switch every row card shows its whole outline with a gap before the bar,
-- a row is tall enough for its card to hold the Songs dropdown and Skip (and the HUD size and Time of day
-- dropdowns), and the Odds on boards row, whose second line the switch shortText drops, centres its name and puts
-- its tick under the middle of the switches. Tablets, desktops and consoles change only in the Odds row. Client
-- only: UI/Settings. Needs settingsGrid, shortMenuFit and menuContrast3. Off: nothing changes.
return { default = "off" }
