--!strict
-- crateNow (issue 4617): the old purple crate picture is gone. A crate with no kind named draws the Bubble Crate's
-- picture (CrateRules.drawn, read by UI/HUD/Icons.draw), and the playtime gift, the group tile and the Hotel's roll
-- draw the crate they really give. Client look only; needs cratePics and crateTypes.
return { default = "off" }
