--!strict
-- adventTwoDays: (issue 2965) each advent door stays open through the next UTC day too, so the Christmas Eve star door
-- is still there on Dec 24 evening in the US. Read by AdventRules (window, state, canOpen, today, doors) in
-- AdventService and AdventController.
return { default = "off" }
