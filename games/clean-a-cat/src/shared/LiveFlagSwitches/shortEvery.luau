--!strict
-- shortEvery (issue 4017, Derek 2026-12-22 on the green wallpaper prices: "i dont have enough money swhould show
-- red"): the coin wallpapers in Build > Spa decor > Shop and the packs in Build > Supplies show the clear red of
-- shortRed while the player has too few coins, and turn back as soon as there are enough. Spa decor shows the coins
-- beside its X as Build and Supplies do, and a price on the red is white with an ink edge. In the looks windows a two
-- line name also keeps clear of the button under it, and a card under the mouse turns soft pink, not gray. A
-- refusal ("700 more coins for the Diamond wallpaper") shows in front of the open window, not behind it. Read by
-- UI/ShortLook, UI/ToastCard, UI/Window, UI/CosmeticsWindow, UI/SupplyWindow, UI/BuildWindow and
-- CosmeticsController. Client only. Needs shortRed.
return { default = "off" }
