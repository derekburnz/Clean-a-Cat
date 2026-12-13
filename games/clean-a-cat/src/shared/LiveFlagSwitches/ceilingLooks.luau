--!strict
-- ceilingLooks (issue 3032; Derek 2026-12-13: "make the cosmetic wallpaper colors also change the white roof color
-- from inside not just walls ... with the themed roof accessory colors changing also"): a worn wall look also paints
-- the room's ceiling a soft shade of its walls and the ceiling beams and their wall brackets its trim colour
-- (ThemeInsideRules.CEILINGS, server Util/SpaInside via PassWearService); they get their own colours back when the
-- look comes off. Needs insideLooks, passWear and catPass. Server, nothing saved.
return { default = "off" }
