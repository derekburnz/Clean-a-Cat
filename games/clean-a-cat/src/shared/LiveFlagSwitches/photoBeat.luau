--!strict
-- photoBeat: (issue 3736) the photo is seen and nothing lingers: a longer print (PhotoBeatRules.PRINT_SECONDS) before
-- the recap card, the show-how hint on the camera gone with the tap, the stand-in camera without the tap outline, and
-- the server pays a tutorial customer's or Suds's photo after PhotoBeatRules.TUTORIAL_VISIT_SECONDS, not 15 s, so a
-- quick first wash does not sit on an empty tub. Read by Effects/PhotoFx, Controllers/ScrubController (snap),
-- Services/SpaService and Shared.SpaRules. Touches the first session.
return { default = "off" }
