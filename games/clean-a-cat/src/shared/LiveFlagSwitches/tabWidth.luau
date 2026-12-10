--!strict
-- tabWidth (issue 2836, UI QA pass 2714 round 3): the Upgrade window's tabs (UI/BuildWindow) get the width their
-- picture and word were measured at instead of growing by AutomaticSize. On dev in Studio the chosen tab grew around
-- its full-size ink words until it filled the row and pushed Tub, Decor and Tools off the card at every size. Off by
-- default.
return { default = "off" }
