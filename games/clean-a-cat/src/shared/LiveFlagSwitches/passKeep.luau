--!strict
-- passKeep (issue 3601; Derek 2026-12-19: "battlepass is a little laggy and loads in slowly when opened", after
-- passOpenFast and passOpenSmooth): every CatPass open and every claim still destroyed and built the whole reward track
-- again. With it on, the track's columns are built while the window is shut (a few a frame), kept between opens, and
-- a draw builds again only the columns whose rewards changed (CatPassKeepRules). Read by UI/CatPassWindow. Never
-- changes what is shown.
return { default = "off" }
