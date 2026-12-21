--!strict
-- questTight (issue 3780, Derek 2026-12-21: "too much space between today's quests"; "put it closer together not so
-- spaced"; "awards section of quest menu is a good example of what looks good"): the Quests window's Today and This
-- week rows stack from the top with the row gap, as the Awards tab does, in place of roomFill spreading them over the
-- list. Read by UI/QuestBook. Client only.
return { default = "off" }
