--!strict
-- questCount: (issue 4465) the goal card's "Main Quest 5 / 27" counts only the quests that can come up, so a build the big plots do
-- not offer (the Garden) is not counted and the last quest reads 26 / 26. Read by GuideViewRules.line
-- (COUNT_FLAG). Client only.
return { default = "off" }
