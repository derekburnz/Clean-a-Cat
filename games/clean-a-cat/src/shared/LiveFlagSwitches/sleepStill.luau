--!strict
-- sleepStill: (issue 3279, Derek 2026-12-16) a sleeping cat's Z's show only over a cat that is seen and still: none
-- over a cat in a crate its customer is carrying or setting down, none over the hidden crate cat of a customer whose
-- cat sits on the counter (those Z's hung in the air), and they come back about a second after the cat rests
-- (Effects/SleepZ, CatMotion); works with sleepSmooth on or off; client only; off by default
return { default = "off" }
