--!strict
-- toolsMaxed: (issue 4013, Derek 2026-12-22: "bow upgrade in tools dissapeared instead of showing") in the Upgrades
-- window a hand tool or the bow with nothing left to buy keeps its row in its place, with a grey Maxed button.
-- builtGone hides a finished row that is not marked maxed, and only toolRows marked the hand tools, so the Golden bow
-- took the bow row away; the Brush went at level 2 while washPace is off. Read by BuildViewRules.upgrades and
-- ToolRules.onShelf. Client only
return { default = "off" }
