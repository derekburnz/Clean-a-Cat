--!strict
-- giveUpPhoto: (issue 5400) the Give up button stays away for the first 10 seconds the photo camera waits, so on a
-- phone it no longer covers the camera's legs and takes the tap meant for the photo; then it is back for a player who
-- is stuck (Shared.GiveUpRules). Client only, nothing sent or saved
return { default = "off" }
