--!strict
-- settingsDropdowns (issue 2716, Derek 2026-12-09): the Settings card's HUD size and Songs rows each become one
-- dropdown (UI/Dropdown, rules in DropdownRules) with the options in words and a small picture, in place of their rows
-- of picture boxes. Read by UI/Settings. Client only, no remote or save field. Derek's message OKs it on live after a
-- dev check.
return { default = "off" }
