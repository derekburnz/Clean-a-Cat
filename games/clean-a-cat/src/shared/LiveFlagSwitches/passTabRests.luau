--!strict
-- passTabRests (issue 4804): the Shop shows its CatPass tab and card only while a CatPass season runs. Between seasons
-- both are left out, and they come back by themselves when the next season starts (CatPassRules.SEASONS). Read by
-- StoreTabRules.passShown for ShopController, UI/ShopWindow and the server's ShopVisits. No save, remote or price.
return { default = "off" }
