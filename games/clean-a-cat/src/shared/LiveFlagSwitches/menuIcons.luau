--!strict
-- menuIcons (issue 2601): the merged menus' words and pictures. The Build button and window read "Upgrade" /
-- "Upgrades" with the green up arrow (its Upgrades tab reads "Tools"), and the Daily window shows the calendar and
-- "Daily" like its top bar pill. Read by UI/MenuIcons (SideButtons, WindowTabs, BuildWindow, CheckinCard). Off: as
-- before. Go-live line: docs/growth/go-live/menuIcons.md.
return { default = "off" }
