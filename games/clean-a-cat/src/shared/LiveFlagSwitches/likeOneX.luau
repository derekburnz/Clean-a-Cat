--!strict
-- likeOneX: (issue 3706, live bug hunt 2026-12-20 with a controller: the like card "What a special visitor!" showed two
-- close X buttons and covered the goal card) on a gamepad the X key's letter stands inside Suds's mint button, left of
-- its word, not on the corner where it read as a second close X (UI/SudsBubble); and a calm card at the top right sits
-- under the goal card too (UI/init's calm top, HUD/QuestTracker.box); client only; off by default
return { default = "off" }
