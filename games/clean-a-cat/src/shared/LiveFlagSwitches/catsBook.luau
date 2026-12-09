--!strict
-- catsBook (issue 2349; Derek 2026-12-08, from the phone HUD notes: the Cats button gets a symbol): with hudQuick, the
-- quick menu's Cats button shows the index book picture (Icons "Index", the Cat Index's own render) in place of the
-- cat face, so it reads as the cats' book from the picture alone. Read by UI/HUD/SideButtons (quickSwap). Client
-- only. Its go-live line is docs/growth/go-live/catsBook.md.
return { default = "off" }
