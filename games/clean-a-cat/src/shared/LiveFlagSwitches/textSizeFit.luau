--!strict
-- textSizeFit (issues 2980, 2982): words are measured as Roblox draws them. UI/Comfort.textScale() reads the player's
-- own Roblox text size (GuiService.PreferredTextSize), TextInk gives an outline of 0.2 of the words' drawn size (their
-- text size grown by it and held by their UITextSizeConstraint, so TV and laptop HUD captions close their letter
-- holes), and pills sized to their words leave room for the bigger words. Off: everything as before.
return { default = "off" }
