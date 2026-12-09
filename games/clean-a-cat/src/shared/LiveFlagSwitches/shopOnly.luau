--!strict
-- shopOnly: (issue 2314, Derek 2026-12-08: "Shop should just be the paid store by itself. Don't know why spa supplies
-- is lumped in with shop" and "a lot of the passes are fuzzy and loading when I go to open shop for the first time")
-- with hudQuick the Supplies window leaves the Shop's picture tabs and becomes a tab of Build (bought with coins, used
-- in a wash), and with firstPreload the Shop's pass, pack, crate and tab pictures load first and stay warm from the
-- join, so the first Shop open is sharp (UI/WindowTabs, UI/init, PreloadRules.SHOP_ICONS, UI/Preload); client only;
-- off by default
return { default = "off" }
