--!strict
-- recapDryWord (issue 3148, the wash loop timing run: the dev state hides the Blow Dryer, yet every recap said "Washed and
-- dried", and the name read "LilacCloud"): the recap's first row says "Washed" unless this wash ran the Blow Dryer's
-- sit (ScrubController notes it on the visit, client only), and the card shows the cat's name with its spaces
-- (RecapRules.nameOf, CatRules.displayName). Read by RecapRules, ScrubController and UI/Recap. First session.
return { default = "off" }
