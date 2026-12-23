--!strict
-- roofSplit (issue 3924; Derek 2026-12-22: "some wallpaper adds roof decorations that conflict with the roof
-- decorations spots so make it 2 seperate things like diamond roof and diamond wallpaper for example"). What a spa look
-- hangs from the ceiling is a roof look of its own in the roof slot, owned with its look, so only one set hangs at a
-- time. Read by PassWearService (RoofLookRules); the Spa decor window lists what the server sends. Needs wearSlots.
return { default = "off" }
