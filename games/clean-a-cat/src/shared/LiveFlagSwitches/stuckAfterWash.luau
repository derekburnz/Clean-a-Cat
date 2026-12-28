--!strict
-- stuckAfterWash: the idle hand (stuckPointer) comes for a player who stands still after a wash, and waits only while
-- one is under way (issue 4821). Without it an empty tub counts as a wash, so the hand never comes in a spa. It also
-- waits for the loading screen, a scene's camera, Suds's box and bubble and a cat in the arms, starts its time over after
-- each of them and a wash, and leaves a button alone that the yellow arrow is on. Needs stuckPointer; best with
-- stuckAfford. Read by Controllers/StuckPointerController. Client only.
return { default = "off" }
