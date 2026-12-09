--!strict
-- lockDark (issue 2601): locked rows and cards look plainly locked, never buyable: a dark ink shade, a big lock on a
-- white round over the item's picture, what opens it bright above, the tier number on a white disc instead of the
-- gold one that read as a coin price. Read by UI/LockLook (BuildWindow, HelperTubTab, CosmeticsWindow). Off: the old
-- light grey. Go-live line: docs/growth/go-live/lockDark.md.
return { default = "off" }
