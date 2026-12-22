--!strict
-- indexDoneGone (issue 3931): the Cat Index drops a goal box beside the tabs once every step of that goal is claimed
-- ("Rare 24/24 all done", "Index 96/96 all done"): the rarity legend and the Cats tab already show those counts
-- (Derek, 2026-12-22). Goals still going stay as they were. Needs indexTabs, indexOneList and indexLegend. Read by
-- UI/IndexTabs. Client only.
return { default = "off" }
