--!strict
-- photoInView: (issue 2412) the photo camera's spot is picked from the wash view each time it shows
-- (Shared/PhotoSpotRules, read by Controllers/ScrubController.showCamera): the old spot beside the tub when its whole
-- tap box is on the screen, else the nearest spot beside the tub where it is, so a small cat on a 4:3 or 16:10 tablet
-- (and a phone) no longer leaves the camera past the screen's side or under its bottom. Client only; with photoCamera.
return { default = "off" }
