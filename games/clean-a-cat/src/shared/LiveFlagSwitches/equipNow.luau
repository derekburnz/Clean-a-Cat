--!strict
-- equipNow: an "Equip now" button on the pop up that shows a new look (issue 4186; Derek 2026-12-23: "when getting
-- decor/cosmetics for first time give an equip now button that equips it and closes the pop up"). A cat outfit or
-- accessory or a spa look got for the first time that is not on yet: the prize pop up (UI/RewardPop) and the Snow
-- Globe's reveal (UI/GlobeOpen) show a green button with the look's picture; a tap puts it on through the wear path
-- there is (PassWearRules.REMOTE) and closes the pop up. The plain close stays. EquipNowRules, UI/EquipNow, fed by
-- Controllers/CosmeticsController. Client only; needs passWear and cosmeticsMenu.
return { default = "off" }
