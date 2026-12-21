--!strict
-- sudsFill: (issue 3706, live bug hunt 2026-12-20) the "Meet Suds!" card is as tall as what it holds: his card has no
-- rows, so it no longer keeps the four row card's height and its lower half is not a big empty space (UI/Recap);
-- client only; off by default
return { default = "off" }
