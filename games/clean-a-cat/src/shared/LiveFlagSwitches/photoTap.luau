--!strict
-- photoTap (issue 3330; Derek, 2026-12-16: "make them need to click the camera for the photo and just show an arrow
-- pointed at the button (make the area of click forgiving) also highlight the entire camera stand when it appears for
-- their first time doing it or if they take a certain time doing nothing"): the camera no longer snaps by itself
-- (washNoWait's self snap is off while this is on). A bobbing arrow points down at the camera, a tap or click within
-- PhotoTapRules.reach of it on the screen takes the photo, and the whole stand is outlined in yellow on the first
-- photo of a visit and after PhotoTapRules.IDLE seconds with no tap. First session. Client only: the same
-- RequestPhoto as before. Read by Controllers/ScrubController and Spa/PhotoTap (Shared.PhotoTapRules).
return { default = "off" }
