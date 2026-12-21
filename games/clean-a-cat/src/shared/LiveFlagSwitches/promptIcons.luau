--!strict
-- promptIcons (issue 3839): every opening world prompt pill ("Open!", "Pick up", "Wash him", "Take", "Put in tub")
-- shows a small picture in a white round badge before its word, so it works from pictures alone. Read by
-- Controllers/PromptController (with shared/PromptIconRules for the pick). Needs smallPrompts on. First session.
return { default = "off" }
