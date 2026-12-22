--!strict
-- looksOwned (issue 3921; Derek 2026-12-22: "remove being able to see locked (not owned) styles from the looks area"):
-- the Looks window lists only the looks the player has, with no locked tiles and no All and Mine chips. A tab with none
-- owned shows the CatPass picture. Client only: CosmeticsViewRules (tilesOf), UI/CosmeticsWindow. decorOwned does the
-- same for Spa decor.
return { default = "off" }
