--!strict
-- accessoryPacks (issue 2995): the Shop's Packs tab sells the Adventure Pack (399) and the Dreamy Pack (599), three pet
-- accessories each, looks only, nothing random, never on the sale (LooksPackRules.selling, LooksPackService,
-- ShopController). Needs looksPacks and petAccessories, and each pack's developer product (Products) and card picture.
return { default = "off" }
