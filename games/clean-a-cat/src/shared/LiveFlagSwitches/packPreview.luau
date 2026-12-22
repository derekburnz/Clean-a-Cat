--!strict
-- packPreview (issue 3899, Derek 2026-12-22: "2 much blank space in packs maybe show a preview of some images below of
-- what it looks like since we only have 2 packs for now"): under each looks pack's card in the Shop's Packs tab, two
-- pictures of the pack in the game: a pet wearing its pieces, and the spa in its look (or the pet from behind). Read
-- by UI/ShopLook (cardGrid) through UI/PackPreview. Needs shopLook and looksPacks: no save, no remote, no price.
return { default = "off" }
