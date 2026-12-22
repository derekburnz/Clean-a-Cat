--!strict
-- boothKeep (issue 3897; Derek 2026-12-22: "little bit of lag on winter bells first menu open"): every open of the
-- Winter Bells window built all its cards on the tap, and their pictures came down after. With it on (and eventClear),
-- the cards are built while the window is shut and the event runs, kept between opens, and a change builds again only
-- the card it shows on; the pictures stay ready to draw. Read by UI/EventBoothWindow. Never changes what is shown.
return { default = "off" }
