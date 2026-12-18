--!strict
-- inkEvery: every Window.button draws its white words with ButtonInk's outlined label wherever it sits, not only on a
-- window card (issue 3517, Derek 2026-12-17: "I said change the nice button to not be green on green"). A UIGradient
-- tints its parent's own text, so a button off a watched card (the pet reveal's "Nice!", popup cards) showed its words
-- in its own green. Read by UI/ButtonInk (ButtonInk.own, called from Window.button). Client only.
return { default = "off" }
