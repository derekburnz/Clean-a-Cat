--!strict
-- themeFloor (issue 2613). A spa theme (CatPass themes, the Winter Bells looks, the gingerbread counter fronts) is
-- built in the plot's own frame, heights from the plot's pivot, but PassWearService stood it at SpotWallpaper, which
-- is on the floor, FloorHeight (half a stud) over the pivot: the lit tree hung over the floor and a theme's rail was
-- in the ceiling. On: the theme stands that much lower, where its model was built. Read by PassWearService each time
-- a theme is drawn. Server only, nothing saved. Go-live line: docs/growth/go-live/themeFloor.md.
return { default = "off" }
