--!strict
-- spaDecorTab (issues 3724, 3768): the spa looks leave the Looks window for a Spa decor window, a tab of Upgrades, with
-- a tab per group (walls, counter, lights, roof, holiday, sign) and no line of worn looks and counts under the tabs.
-- Client only: UI/CosmeticsWindow, UI/init (the Upgrades tab), UI/WindowTabs, CosmeticsViewRules (tabsIn, tilesOf).
return { default = "off" }
