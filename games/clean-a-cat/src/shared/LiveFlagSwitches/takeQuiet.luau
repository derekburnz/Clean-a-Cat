--!strict
-- takeQuiet: the "Take the cat" and "Put the cat in the tub" tips repeat on 2 s of standing still only while the guide
-- is on its first goal; after the tutorial's first cats only the first time ever (issue 3806). TakeQuietRules.repeats,
-- read by UI/HUD/ShowHow's step. First session change: live on Derek's word.
return { default = "off" }
