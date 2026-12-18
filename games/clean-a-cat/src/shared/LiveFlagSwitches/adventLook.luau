--!strict
-- adventLook: (issue 3506, Derek 2026-12-17) the advent card's doors look varied and big: coin doors show a coin, a
-- coin stack or a chest by amount, two-prize doors show both, each shut door has its own festive colour, the prize
-- picture fills most of the door and the doors use the window's whole height on a phone. Read by UI/AdventCard
-- (AdventViewRules.look). Client only; no prize changes.
return { default = "off" }
