--!strict
-- promptIcons (issue 3839): every world prompt pill shows a small picture in a white round badge before its word, so
-- it works from pictures alone: the opening's "Open!", "Pick up", "Wash him", the spa's "Take" and "Put in tub", and
-- the stands, boards and town pills ("Buy", "Build", "Hire", "Like", "Shop" and the rest). Read by
-- Controllers/PromptController (with shared/PromptIconRules for the pick). Needs smallPrompts on. First session.
return { default = "off" }
