--!nocheck
-- HiddenMarks (switch hiddenMarks, issue 3094): a cat's Index detail with its third stamp, the hidden mark not found
-- yet, and the chance row under it.
local h = ...

return {
	scenes = {
		{
			"HiddenMarksDetail",
			function()
				h.flag("catIndexWindow", true)
				h.flag("hiddenMarks", true)
				h.UI.setIndex(h.indexEntries(), { LilacCloud = true }, 2)
				h.UI.open("CatIndex")
				h.UI.showIndexDetail("LilacCloud")
			end,
		},
	},
}
