--!strict
-- shopScroll: (issue 5176) the Shop's page scrolls smoothly from the first drag: the pictures below its first view stay
-- ready to draw from the join on, and no card changes size while the page moves. No look, price or save changes. Read by
-- UI/Preload (as a player joins) and UI/ShopMotion. Needs shopPage and firstPreload.
return { default = "off" }
