--!strict
-- shopOneBar: (issue 4493) the Shop's tabs stand in one column down the left side on every screen, never two. Each
-- stays a 44 px tap; where they cannot all fit the bar scrolls with half a tab and an arrow at its foot. Read by
-- UI/ShopLook (shopLook), sizes from shared/StoreTabRules.oneBar. Client only.
return { default = "off" }
