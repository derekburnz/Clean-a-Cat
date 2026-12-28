--!strict
-- inkSteady: a button's outlined words (UI/ButtonInk, issues 4783 and 4685) are drawn again once for a change, however
-- many of the button's properties it wrote, and their outline is written only when its own colour or thickness is a
-- new one. Before, each redraw put the button's colour back over the warm theme's and the two took turns.
return { default = "off" }
