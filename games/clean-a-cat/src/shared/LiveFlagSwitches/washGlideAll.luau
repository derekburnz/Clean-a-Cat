--!strict
-- washGlideAll: every wash glides into and out of the wash view, the first of a session too. A turn over
-- WashGlide.MAX_TURN (the first wash's was 153 degrees) swings round the cat at the glide's turning speed instead of
-- cutting under the veil, and a new Cat Index stamp no longer redraws the shut Index windows in the photo's frame
-- (the 230 to 254 ms photo hitch). Issue 3167; read by Spa/WashView and Controllers/IndexWindowController
-- (Effects/WashGlide, Effects/WashCamera). Needs washGlide. Client only; off by default.
return { default = "off" }
