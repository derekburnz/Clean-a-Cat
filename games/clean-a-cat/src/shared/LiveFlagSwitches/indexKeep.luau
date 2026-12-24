--!strict
-- indexKeep (issue 4285): a new stamp while the Index is open, and every tap on one of its tabs, destroyed and built
-- the whole list, the legend and the tabs again (about 1,400 and 900 pieces). With it on, each tab's cards are kept
-- when another tab shows, and a draw builds again only the cards, headers and buttons that changed (IndexKeepRules).
-- Needs indexOneList and indexQuick. Read by UI/IndexTabs. Never changes what is shown.
return { default = "off" }
