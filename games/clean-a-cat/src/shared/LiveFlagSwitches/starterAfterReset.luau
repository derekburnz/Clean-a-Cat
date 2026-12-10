--!strict
-- starterAfterReset: after "Reset my game" the Starter Pack shows again with a fresh 72 hours (issue 2780). A player
-- who owns the pack or a part of it is never sold it again: the server refuses the buy. On dev or in Studio only, a
-- reset save that owns it still sees the offer to check it; Get pack there says "You have this pack already." Read by
-- StarterService and ResetService.
return { default = "off" }
