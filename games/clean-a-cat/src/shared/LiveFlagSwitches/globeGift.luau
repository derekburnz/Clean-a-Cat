--!strict
-- globeGift: (issue 3752) one free Snow Globe roll per player, given once the first time the snow globe is open for
-- them (EventGachaService: the same free token the Christmas Pass gives, marked in the top-level save field
-- bellsGlobeGift, which old servers never rewrite, so it never comes twice), and a red "!" on the Event Booth's Snow
-- Globe Open button while a free roll waits (UI/EventBoothWindow). Needs eventGacha and christmasEvent.
return { default = "off" }
